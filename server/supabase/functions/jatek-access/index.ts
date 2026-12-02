// ParthLauncher – fejlesztés alatt álló, TITKOS játékok (Supabase Edge Function: jatek-access)
//
// Az Antiquitas, a Saecula, a Templomos és a ParthAI még nem nyilvános: a kiadásaik PRIVÁT GitHub-tárolóban vannak. Az admin fiók
// mindegyiket látja; más fiók csak azt, amelyhez az admin a weboldalon hozzáférést adott (public.jatek_hozzaferes,
// schema_jatek_hozzaferes.sql). A launcher ezzel kérdezi meg, mely titkos játékok érhetők el,
// és ettől kap néhány percig érvényes letöltési linket.
//
// Kérés (POST, a fiók tokenjével):  { "game"?: "antiquitas", "platform"?: "windows" | "macos" }
//   (platform nélkül Windows – a régi, 55 előtti launcherek így kérik)
// Válasz:
//   games: { kulcs: címke } – a fiók számára elérhető titkos játékok legújabb kiadása ("" ha még nincs kiadás)
//   url, tag, size: ha "game" meg volt adva és van kiadás: a <Név>-windows.zip / <Név>-macos.zip letöltési linkje
// Akinek egyikhez sincs hozzáférése: { games: {} } (200) – a launcher ilyenkor egyszerűen nem mutatja őket.
//
// Titkok: GITHUB_TOKEN (ugyanaz, mint a dlc-access-nél; a tokennek olvasnia kell az antiquitas, a saecula,
// a templomos és a parthai tárolót is – Contents: Read-only). Verify JWT: BEKAPCSOLVA.

import { createClient } from "npm:@supabase/supabase-js@2";

const OWNER = "Parthenon2-boop";
// kulcs → tároló és a csomag nevének eleje (<nev>-windows.zip, <nev>-macos.zip)
const GAMES: Record<string, { repo: string; nev: string }> = {
	antiquitas: { repo: "antiquitas", nev: "Antiquitas" },
	saecula: { repo: "saecula", nev: "Saecula" },
	templomos: { repo: "templomos", nev: "Templomos" },
	parthai: { repo: "parthai", nev: "ParthAI" },
};
const PLATFORMOK = ["windows", "macos"];

const json = (body: unknown, status = 200) =>
	new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

function serviceKey(): string {
	const legacy = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
	if (legacy) return legacy;
	try {
		const keys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}");
		return String(keys.default ?? Object.values(keys)[0] ?? "");
	} catch { return ""; }
}

const gh = (repo: string, path: string, extra: Record<string, string> = {}) =>
	fetch(`https://api.github.com/repos/${OWNER}/${repo}${path}`, {
		headers: { Authorization: `Bearer ${Deno.env.get("GITHUB_TOKEN") ?? ""}`, "User-Agent": "parthlauncher",
			"X-GitHub-Api-Version": "2022-11-28", ...extra },
		redirect: "manual",
	});

// a legújabb (nem vázlat) kiadás, amelyben az adott rendszer csomagja benne van
async function legujabb(key: string, platform = "windows"): Promise<{ tag: string; asset: number; size: number } | null> {
	const g = GAMES[key];
	const nev = `${g.nev}-${platform}.zip`;
	// előbb a "legújabb kiadás" (ez azonnal frissül; a kiadási lista a GitHubon néha percekig/órákig késik)
	const lr = await gh(g.repo, "/releases/latest", { Accept: "application/vnd.github+json" });
	if (lr.ok) {
		const r = await lr.json();
		for (const a of r.assets ?? []) {
			if (String(a.name) === nev) return { tag: String(r.tag_name), asset: Number(a.id), size: Number(a.size) };
		}
	}
	const res = await gh(g.repo, "/releases?per_page=20", { Accept: "application/vnd.github+json" });
	if (!res.ok) return null;
	for (const r of await res.json()) {
		if (r.draft) continue;
		for (const a of r.assets ?? []) {
			if (String(a.name) === nev) return { tag: String(r.tag_name), asset: Number(a.id), size: Number(a.size) };
		}
	}
	return null;
}

Deno.serve(async (req: Request) => {
	const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
	const db = createClient(Deno.env.get("SUPABASE_URL")!, serviceKey(), {
		auth: { persistSession: false, autoRefreshToken: false },
	});
	const { data: u } = await db.auth.getUser(token);
	const user = u?.user;
	if (!user) return json({ error: "not_logged_in" }, 401);
	if (user.banned_until && new Date(user.banned_until).getTime() > Date.now()) return json({ error: "felfuggesztve" }, 403);

	// admin: minden titkos játék; más fiók: csak amelyhez az admin hozzáférést adott
	const { data: adm } = await db.from("admins").select("user_id").eq("user_id", user.id).maybeSingle();
	let engedett = Object.keys(GAMES);
	if (!adm) {
		const { data: hj } = await db.from("jatek_hozzaferes").select("game").eq("user_id", user.id);
		const sajat = new Set(((hj ?? []) as { game: string }[]).map((r) => String(r.game)));
		engedett = engedett.filter((k) => sajat.has(k));
		if (engedett.length === 0) return json({ games: {} });
	}

	let body: { game?: string; platform?: string } = {};
	try { body = await req.json(); } catch { /* üres kérés: csak a lista */ }

	const platform = String(body.platform ?? "windows");
	if (!PLATFORMOK.includes(platform)) return json({ error: "bad_request" }, 400);
	const keys = engedett;
	const rel = await Promise.all(keys.map((k) => legujabb(k, platform)));
	const games: Record<string, string> = {};
	keys.forEach((k, i) => games[k] = rel[i]?.tag ?? "");
	const resp: Record<string, unknown> = { games };

	const game = String(body.game ?? "");
	if (game !== "") {
		const i = keys.indexOf(game);
		if (i < 0) return json({ error: "bad_request" }, 400);
		const r = rel[i];
		if (!r) return json({ error: "no_release" }, 404);
		// a GitHub egy néhány percig érvényes, aláírt címre irányít át: azt adjuk tovább
		const a = await gh(GAMES[game].repo, `/releases/assets/${r.asset}`, { Accept: "application/octet-stream" });
		const loc = a.headers.get("location");
		if (!loc) return json({ error: "github_error", status: a.status }, 502);
		resp.url = loc;
		resp.tag = r.tag;
		resp.size = r.size;
	}
	return json(resp);
});
