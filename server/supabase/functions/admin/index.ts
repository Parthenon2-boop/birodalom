// ParthLauncher – ADMIN felület kiszolgálója (Supabase Edge Function: admin)
//
// A docs/admin.html (és a docs/fiok.html az Admin link miatt) hívja, a weboldal közös belépésével kapott
// tokennel. Minden kérés POST, JSON-törzzsel: { "action": "…", … }
//   whoami   {}                           – admin-e a fiók (200 = igen, 403 = nem)
//   me       {}                           – ki vagyok, a kiegészítők listája, összesítők (fiókok, most online, összes játékidő,
//                                           és stats.games: játékonként idő / játékosok / most online)
//   accounts { search?, page? }           – fióklista (50/oldal), keresés fióknévre / e-mailre; soronként
//                                           online / online_game / last_seen / play_seconds / play_games
//                                           (null, ha a schema_jelenlet.sql még nem futott le)
//   user     { id }                       – egy fiók részletei: jogosultság-sorok, érmetörténet, játékidő játékonként
//   dlc      { id, dlc, grant, note? }    – kiegészítő adása (grant=true) / visszavonása (false)
//   coins    { id, amount, note }         – érme jóváírása (+) / levonása (−); indoklás kötelező
//   suspend  { id, on, note }             – fiók felfüggesztése (on=true, indoklás kötelező) / feloldása
//   delete   { id, confirm:"TÖRLÉS", note } – fiók végleges törlése (kiegészítőkkel, érmékkel együtt)
//   jatek    { id, game, grant, note? }   – hozzáférés egy titkos (fejlesztés alatt álló) játékhoz: ad / elvesz
//                                           (schema_jatek_hozzaferes.sql; a jatek-access ebből dönt)
//   dev      {}                           – a fejlesztés alatt álló titkos játékok legújabb kiadása
//   log      { page? }                    – az admin-napló (50/oldal)
// Mindegyikhez a fiók tokenje kell (Authorization: Bearer <access_token>), és a fióknak benne kell
// lennie a public.admins táblában (lásd schema_admin.sql). Minden módosítás naplózódik (public.admin_log).
//
// Biztonság:
//   • A szerveroldali (service_role) kulcs csak itt, a függvényben van – a weboldalon SOHA.
//   • A jogosultságot minden kérésnél újra ellenőrizzük (token → fiók → admins tábla).
//   • CORS: csak a GitHub Pages oldalról (ALLOWED_ORIGINS; bővíthető az ADMIN_ORIGINS titokkal, vesszővel).
//
// Beállítás: telepítés `--no-verify-jwt` kapcsolóval – a függvény MAGA ellenőrzi a tokent minden kérésnél
// (mint a buy-cosmetic), így a böngésző CORS-előkérése (OPTIONS, token nélkül) sem akad el a kapun.

import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";

function serviceKey(): string {
	const legacy = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
	if (legacy) return legacy;
	try {
		const keys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}");
		return String(keys.default ?? Object.values(keys)[0] ?? "");
	} catch { return ""; }
}

// a kiegészítők, amelyeket a rendszer ismer (a launcher DLCS táblája és a dlc-access szerint)
const DLCS = [
	{ key: "skandinavia", name: "Skandinávia", game: "heptarchia" },
	{ key: "vikingek", name: "A vikingek kora", game: "heptarchia" },
	{ key: "vallas", name: "Hit és egyház", game: "heptarchia" },
	{ key: "varegok", name: "A varégok útja", game: "heptarchia" },
];
const DLC_KEYS = new Set(DLCS.map((d) => d.key));
// fejlesztés alatt álló, titkos játékok (admin mindig látja; más fiók csak akkor, ha az admin hozzáférést adott neki)
const DEV_GAMES = [
	{ key: "antiquitas", repo: "antiquitas", name: "Antiquitas", years: "i.e. 3000 – i.sz. 793", area: "Európa, Közel-Kelet, Észak-Afrika" },
	{ key: "saecula", repo: "saecula", name: "Saecula", years: "1066 – 1989", area: "az egész világ" },
	{ key: "templomos", repo: "templomos", name: "Templomos", years: "a 2030-as évek", area: "a Földközi-tenger vidéke" },
	{ key: "parthai", repo: "parthai", name: "ParthAI", years: "Ollama + Gemma 3", area: "helyi mesterséges intelligencia" },
];
const DEV_KEYS = new Set(DEV_GAMES.map((g) => g.key));
const PAGE = 50;

// fiókonként a megnyitott titkos játékok; null, ha a tábla még nincs meg
async function jatekHozzaferes(db: SupabaseClient, ids: string[]): Promise<Map<string, string[]> | null> {
	const out = new Map<string, string[]>();
	if (ids.length === 0) return out;
	const { data, error } = await db.from("jatek_hozzaferes").select("user_id, game").in("user_id", ids);
	if (error) {
		console.warn("jatek_hozzaferes:", error.message);
		return null;
	}
	for (const r of (data ?? []) as { user_id: string; game: string }[]) {
		out.set(r.user_id, [...(out.get(r.user_id) ?? []), r.game].sort());
	}
	return out;
}
// true: a fióklistában a teljes e-mail-cím látszik; false: csak kitakarva (pl. pa•••@gmail.com)
const SHOW_FULL_EMAIL = false;

const ALLOWED_ORIGINS = new Set([
	"https://parthlauncher.hu",
	"https://www.parthlauncher.hu",
	"https://parthenon2-boop.github.io",
	...(Deno.env.get("ADMIN_ORIGINS") ?? "").split(",").map((s) => s.trim()).filter(Boolean),
]);

function cors(req: Request): Record<string, string> {
	const origin = req.headers.get("Origin") ?? "";
	const h: Record<string, string> = {
		"Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
		"Access-Control-Allow-Methods": "POST, OPTIONS",
		"Access-Control-Max-Age": "600",
		"Vary": "Origin",
		"Cache-Control": "no-store",
	};
	if (ALLOWED_ORIGINS.has(origin)) h["Access-Control-Allow-Origin"] = origin;
	return h;
}

const maskEmail = (e: string) => {
	if (SHOW_FULL_EMAIL) return e;
	const [name, dom] = e.split("@");
	if (!dom) return "•••";
	return name.slice(0, 2) + "•••@" + dom;
};

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

type Body = Record<string, unknown>;
type Admin = { id: string; name: string };

// a bejelentkezett hívó, ha admin; különben null
async function whoIsAdmin(db: SupabaseClient, token: string): Promise<Admin | "no_login" | "no_admin"> {
	if (!token) return "no_login";
	const { data: auth } = await db.auth.getUser(token);
	const user = auth?.user;
	if (!user) return "no_login";
	const { data: adm } = await db.from("admins").select("user_id").eq("user_id", user.id).maybeSingle();
	if (!adm) return "no_admin";
	const { data: prof } = await db.from("profiles").select("username").eq("user_id", user.id).maybeSingle();
	return { id: user.id, name: String(prof?.username ?? user.email ?? user.id) };
}

async function accountsPage(db: SupabaseClient, search: string, page: number) {
	const { data, error } = await db.rpc("admin_accounts", {
		p_search: search, p_limit: PAGE, p_offset: page * PAGE,
	});
	if (error) throw new Error(error.message);
	const rows = (data ?? []) as Record<string, unknown>[];
	const [tiltva, ido, jatekok] = await Promise.all([
		felfuggesztettek(db),
		jatekido(db, rows.map((r) => String(r.user_id))),
		jatekHozzaferes(db, rows.map((r) => String(r.user_id))),
	]);
	return {
		total: rows.length ? Number(rows[0].total) : 0,
		rows: rows.map((r) => ({
			id: r.user_id, username: r.username ?? null, email: maskEmail(String(r.email ?? "")),
			created_at: r.created_at, last_sign_in_at: r.last_sign_in_at, confirmed: r.confirmed,
			coins: r.coins, dlcs: r.dlcs ?? [], suspended: tiltva.has(String(r.user_id)),
			games: jatekok ? (jatekok.get(String(r.user_id)) ?? []) : null,
			...jatekidoMezok(ido, String(r.user_id)),
		})),
	};
}

// ── játékidő és jelenlét (schema_jelenlet.sql, a launcher `jelenlet` függvénye tölti) ──
type Jatekido = { online: boolean; online_game: string | null; last_seen: string | null; seconds: number;
	games: Record<string, number> };

// fiókonként összesítve; null, ha a tábla még nincs meg (az admin oldal ilyenkor „–”-t mutat)
type JatekidoSor = { user_id: string; game: string; seconds: number; last_seen: string; online: boolean };

// a nyers sorok (fiók × játék); null, ha a tábla még nincs meg
async function jatekidoSorok(db: SupabaseClient, ids: string[] | null): Promise<JatekidoSor[] | null> {
	if (ids && ids.length === 0) return [];
	const { data, error } = await db.rpc("admin_jatekido", { p_users: ids });
	if (error) {
		console.warn("admin_jatekido:", error.message);
		return null;
	}
	return (data ?? []) as JatekidoSor[];
}

// játékonként, minden fiókra összesítve: összes idő, hány fiók játszott vele, hányan játszanak most
type JatekOsszesito = { seconds: number; players: number; online: number; last_seen: string | null };
function jatekonkent(sorok: JatekidoSor[]): Record<string, JatekOsszesito> {
	const out: Record<string, JatekOsszesito> = {};
	for (const r of sorok) {
		const g = out[r.game] ??= { seconds: 0, players: 0, online: 0, last_seen: null };
		g.seconds += Number(r.seconds) || 0;
		g.players++;
		if (r.online) g.online++;
		if (!g.last_seen || String(r.last_seen) > g.last_seen) g.last_seen = String(r.last_seen);
	}
	return out;
}

async function jatekido(db: SupabaseClient, ids: string[] | null): Promise<Map<string, Jatekido> | null> {
	const sorok = await jatekidoSorok(db, ids);
	return sorok == null ? null : fiokonkent(sorok);
}

function fiokonkent(sorok: JatekidoSor[]): Map<string, Jatekido> {
	const out = new Map<string, Jatekido>();
	for (const r of sorok) {
		const j = out.get(r.user_id) ?? { online: false, online_game: null, last_seen: null, seconds: 0, games: {} };
		const s = Number(r.seconds) || 0;
		j.seconds += s;
		j.games[r.game] = (j.games[r.game] ?? 0) + s;
		if (!j.last_seen || String(r.last_seen) > j.last_seen) j.last_seen = String(r.last_seen);
		if (r.online) { j.online = true; j.online_game = r.game; }
		out.set(r.user_id, j);
	}
	return out;
}

function jatekidoMezok(ido: Map<string, Jatekido> | null, id: string) {
	if (!ido) return { online: null, online_game: null, last_seen: null, play_seconds: null, play_games: null };
	const j = ido.get(id);
	return {
		online: j?.online ?? false, online_game: j?.online_game ?? null, last_seen: j?.last_seen ?? null,
		play_seconds: j?.seconds ?? 0, play_games: j?.games ?? {},
	};
}

// felfüggesztés = a Supabase „ban” (nem tud belépni, a munkamenete sem frissül); ~100 év, feloldás: "none"
const FELFUGG_IDO = "876000h";
const felfuggesztve = (u: { banned_until?: string | null }) =>
	!!u.banned_until && new Date(u.banned_until).getTime() > Date.now();

// a felfüggesztett fiókok azonosítói (a fióklistához; kevés fiók van, 1000-esével lapozunk)
async function felfuggesztettek(db: SupabaseClient): Promise<Set<string>> {
	const ki = new Set<string>();
	for (let page = 1; page <= 20; page++) {
		const { data, error } = await db.auth.admin.listUsers({ page, perPage: 1000 });
		if (error || !data) break;
		for (const u of data.users) if (felfuggesztve(u)) ki.add(u.id);
		if (data.users.length < 1000) break;
	}
	return ki;
}

async function naplo(db: SupabaseClient, admin: Admin, action: string, targetId: string | null, targetName: string,
	details: Record<string, unknown>) {
	await db.from("admin_log").insert({
		admin_id: admin.id, admin_name: admin.name, action, target_id: targetId, target_name: targetName, details,
	});
}

// a célfiók adatai + védelem: saját magát és másik admint nem lehet felfüggeszteni / törölni
async function celFiok(db: SupabaseClient, admin: Admin, id: string) {
	if (!UUID_RE.test(id)) return { hiba: "bad_request" as const };
	if (id === admin.id) return { hiba: "sajat_fiok" as const };
	const { data: adm } = await db.from("admins").select("user_id").eq("user_id", id).maybeSingle();
	if (adm) return { hiba: "admin_fiok" as const };
	const { data: u } = await db.auth.admin.getUserById(id);
	if (!u?.user) return { hiba: "nincs_fiok" as const };
	const { data: prof } = await db.from("profiles").select("username").eq("user_id", id).maybeSingle();
	const email = String(u.user.email ?? "").toLowerCase();
	return { user: u.user, email, name: String(prof?.username ?? maskEmail(email)) };
}

async function handle(db: SupabaseClient, admin: Admin, action: string, body: Body): Promise<[unknown, number]> {
	switch (action) {
		case "whoami":
			// a fiók oldal ezzel kérdezi meg, mutassa-e az „Admin” linket (nem adminnak 403 jön)
			return [{ admin: true, name: admin.name }, 200];
		case "me": {
			const [all, { count: named }, sorok] = await Promise.all([
				accountsPage(db, "", 0),
				db.from("profiles").select("user_id", { count: "exact", head: true }),
				jatekidoSorok(db, null),
			]);
			let online: number | null = null, playSeconds: number | null = null;
			if (sorok) {
				online = 0; playSeconds = 0;
				for (const j of fiokonkent(sorok).values()) { if (j.online) online++; playSeconds += j.seconds; }
			}
			return [{ admin, dlcs: DLCS, dev_games: DEV_GAMES.map((g) => ({ key: g.key, name: g.name })), stats: { accounts: all.total, with_username: named ?? 0,
				online_now: online, play_seconds: playSeconds, games: sorok ? jatekonkent(sorok) : null } }, 200];
		}
		case "accounts": {
			const search = String(body.search ?? "").trim().slice(0, 100);
			const page = Math.max(0, Math.floor(Number(body.page ?? 0)) || 0);
			return [{ ...(await accountsPage(db, search, page)), page, page_size: PAGE }, 200];
		}
		case "user": {
			const id = String(body.id ?? "");
			if (!UUID_RE.test(id)) return [{ error: "bad_request" }, 400];
			const { data: u } = await db.auth.admin.getUserById(id);
			if (!u?.user) return [{ error: "nincs_fiok" }, 404];
			const email = String(u.user.email ?? "").toLowerCase();
			// a fiókhoz kötött sorok + a még csak e-mail-címmel jóváírtak (a vásárlások kisbetűs címmel kerülnek be)
			const q = (table: string, cols: string) => Promise.all([
				db.from(table).select(cols).eq("user_id", id).order("created_at", { ascending: false }).limit(100),
				email
					? db.from(table).select(cols).is("user_id", null).eq("email", email).order("created_at", { ascending: false }).limit(100)
					: Promise.resolve({ data: [] }),
			]).then(([a, b]) => [...((a.data ?? []) as unknown as Record<string, string>[]), ...((b.data ?? []) as unknown as Record<string, string>[])]
				.sort((x, y) => String(y.created_at).localeCompare(String(x.created_at))));
			const [ent, tx, ido] = await Promise.all([
				q("entitlements", "dlc_key, source, revoked, created_at"),
				q("coin_tx", "amount, reason, item_key, created_at"),
				jatekido(db, [id]),
			]);
			return [{ entitlements: ent, coin_tx: tx, suspended: felfuggesztve(u.user), ...jatekidoMezok(ido, id) }, 200];
		}
		case "dlc": {
			const id = String(body.id ?? "");
			const dlc = String(body.dlc ?? "");
			if (!UUID_RE.test(id) || !DLC_KEYS.has(dlc) || typeof body.grant !== "boolean") return [{ error: "bad_request" }, 400];
			const { data, error } = await db.rpc("admin_dlc", {
				p_admin: admin.id, p_admin_name: admin.name, p_target: id, p_dlc: dlc, p_grant: body.grant,
				p_note: String(body.note ?? "").slice(0, 300),
			});
			if (error) return [{ error: "db_error", message: error.message }, 500];
			const row = Array.isArray(data) ? data[0] : data;
			if (!row?.ok) return [{ error: row?.hiba || "hiba" }, 400];
			return [{ ok: true, changed: row.valtozott, info: row.hiba }, 200];
		}
		case "coins": {
			const id = String(body.id ?? "");
			const amount = Number(body.amount);
			const note = String(body.note ?? "").trim().slice(0, 300);
			if (!UUID_RE.test(id) || !Number.isInteger(amount) || amount === 0 || Math.abs(amount) > 1000000) {
				return [{ error: "bad_request" }, 400];
			}
			if (note.length < 3) return [{ error: "kell_indoklas" }, 400];
			const { data, error } = await db.rpc("admin_coins", {
				p_admin: admin.id, p_admin_name: admin.name, p_target: id, p_amount: amount, p_note: note,
			});
			if (error) return [{ error: "db_error", message: error.message }, 500];
			const row = Array.isArray(data) ? data[0] : data;
			if (!row?.ok) return [{ error: row?.hiba || "hiba", coins: row?.coins ?? null }, 400];
			return [{ ok: true, coins: row.coins }, 200];
		}
		case "suspend": {
			// { id, on: true = felfüggeszt, false = felold, note }
			if (typeof body.on !== "boolean") return [{ error: "bad_request" }, 400];
			const note = String(body.note ?? "").trim().slice(0, 300);
			if (body.on && note.length < 3) return [{ error: "kell_indoklas" }, 400];
			const c = await celFiok(db, admin, String(body.id ?? ""));
			if ("hiba" in c) return [{ error: c.hiba }, c.hiba === "nincs_fiok" ? 404 : 400];
			const { error } = await db.auth.admin.updateUserById(c.user.id, { ban_duration: body.on ? FELFUGG_IDO : "none" });
			if (error) return [{ error: "db_error", message: error.message }, 500];
			await naplo(db, admin, body.on ? "felfuggeszt" : "felold", c.user.id, c.name, { megjegyzes: note });
			return [{ ok: true, suspended: body.on }, 200];
		}
		case "delete": {
			// { id, confirm: "TÖRLÉS", note } – végleges: a fiók, a fióknév, az érmék,
			// a kozmetikumok és a kiegészítők (a vásárlások is) törlődnek; a naplóban megmarad egy összegzés
			const note = String(body.note ?? "").trim().slice(0, 300);
			if (note.length < 3) return [{ error: "kell_indoklas" }, 400];
			const c = await celFiok(db, admin, String(body.id ?? ""));
			if ("hiba" in c) return [{ error: c.hiba }, c.hiba === "nincs_fiok" ? 404 : 400];
			const megerosit = String(body.confirm ?? "").trim().toUpperCase();
			if (megerosit !== "TÖRLÉS" && megerosit !== "TORLES") return [{ error: "rossz_megerosites" }, 400];

			const [ent, tx] = await Promise.all([
				db.from("entitlements").select("dlc_key").eq("revoked", false).or(`user_id.eq.${c.user.id},email.eq."${c.email}"`),
				db.from("coin_tx").select("amount").or(`user_id.eq.${c.user.id},email.eq."${c.email}"`),
			]);
			const osszegzes = {
				megjegyzes: note,
				fiok_id: c.user.id,
				email: maskEmail(c.email),
				regisztralt: c.user.created_at,
				dlc: [...new Set(((ent.data ?? []) as { dlc_key: string }[]).map((e) => e.dlc_key))].sort(),
				erme: ((tx.data ?? []) as { amount: number }[]).reduce((s, t) => s + Number(t.amount), 0),
			};

			const { error } = await db.auth.admin.deleteUser(c.user.id);
			if (error) return [{ error: "db_error", message: error.message }, 500];
			// a fiókhoz kötött sorok (profil, érme, kozmetikum) a törléssel együtt mennek; az e-mail-címmel
			// jóváírt vásárlások külön, hogy ugyanazzal a címmel újraregisztrálva se jöjjenek vissza
			await Promise.all([
				db.from("entitlements").delete().eq("email", c.email),
				db.from("coin_tx").delete().is("user_id", null).eq("email", c.email),
			]);
			await naplo(db, admin, "torles", null, c.name, osszegzes);
			return [{ ok: true }, 200];
		}
		case "jatek": {
			// { id, game, grant: true = hozzáférést ad, false = elveszi, note? }
			const id = String(body.id ?? "");
			const game = String(body.game ?? "");
			if (!UUID_RE.test(id) || !DEV_KEYS.has(game) || typeof body.grant !== "boolean") return [{ error: "bad_request" }, 400];
			const { data: u } = await db.auth.admin.getUserById(id);
			if (!u?.user) return [{ error: "nincs_fiok" }, 404];
			const { data: prof } = await db.from("profiles").select("username").eq("user_id", id).maybeSingle();
			const nev = String(prof?.username ?? maskEmail(String(u.user.email ?? "")));
			const note = String(body.note ?? "").trim().slice(0, 300);
			let changed = false;
			if (body.grant) {
				const { data, error } = await db.from("jatek_hozzaferes").upsert(
					{ user_id: id, game, admin_name: admin.name, megjegyzes: note || null },
					{ onConflict: "user_id,game", ignoreDuplicates: true }).select("game");
				if (error) return [{ error: "db_error", message: error.message }, 500];
				changed = (data ?? []).length > 0;
			} else {
				const { data, error } = await db.from("jatek_hozzaferes").delete().eq("user_id", id).eq("game", game).select("game");
				if (error) return [{ error: "db_error", message: error.message }, 500];
				changed = (data ?? []).length > 0;
			}
			if (changed) await naplo(db, admin, body.grant ? "jatek_ad" : "jatek_elvesz", id, nev, { jatek: game, megjegyzes: note });
			return [{ ok: true, changed }, 200];
		}
		case "dev": {
			// a fejlesztés alatt álló, titkos játékok (privát tárolók) legújabb kiadása – csak itt, az adminnak látszik
			const out = await Promise.all(DEV_GAMES.map(async (g) => {
				const res = await fetch(`https://api.github.com/repos/Parthenon2-boop/${g.repo}/releases?per_page=5`, {
					headers: { Authorization: `Bearer ${Deno.env.get("GITHUB_TOKEN") ?? ""}`, "User-Agent": "parthlauncher",
						"X-GitHub-Api-Version": "2022-11-28", Accept: "application/vnd.github+json" },
				});
				const rels = res.ok ? await res.json() : [];
				const r = Array.isArray(rels) ? rels.find((x: { draft: boolean }) => !x.draft) : null;
				return { ...g, github: res.status, tag: r ? String(r.tag_name) : "", date: r ? String(r.published_at ?? "") : "" };
			}));
			return [{ games: out }, 200];
		}
		case "online": {
			// a böngészős Heptarchia online (többjátékos) játékára meghívott fióknevek (schema_heptarchia_online.sql)
			const { data, error } = await db.from("heptarchia_online_engedely")
				.select("username, megjegyzes, created_at").order("username");
			if (error) return [{ error: "db_error", message: error.message }, 500];
			// van-e ilyen nevű fiók (a lista kisbetűs, NFC-alakú nevei a profilok nevéhez mérve)
			const { data: prof } = await db.from("profiles").select("username").limit(10000);
			const nevek = new Set(((prof ?? []) as { username: string }[]).map((p) => String(p.username).normalize("NFC").toLowerCase()));
			return [{ rows: ((data ?? []) as { username: string }[]).map((r) => ({ ...r, van_fiok: nevek.has(r.username) })) }, 200];
		}
		case "online_set": {
			// { username, add: true = meghív, false = elvesz, note }
			const username = String(body.username ?? "").trim().slice(0, 40);
			if (!username || typeof body.add !== "boolean") return [{ error: "bad_request" }, 400];
			const { data, error } = await db.rpc("admin_heptarchia_online", {
				p_admin: admin.id, p_admin_name: admin.name, p_username: username, p_add: body.add,
				p_note: String(body.note ?? "").slice(0, 300),
			});
			if (error) return [{ error: "db_error", message: error.message }, 500];
			const row = Array.isArray(data) ? data[0] : data;
			if (!row?.ok) return [{ error: row?.hiba || "hiba" }, 400];
			return [{ ok: true, changed: row.valtozott, info: row.hiba }, 200];
		}
		case "log": {
			const page = Math.max(0, Math.floor(Number(body.page ?? 0)) || 0);
			const { data, error, count } = await db.from("admin_log")
				.select("id, admin_name, action, target_id, target_name, details, created_at", { count: "exact" })
				.order("created_at", { ascending: false }).range(page * PAGE, page * PAGE + PAGE - 1);
			if (error) return [{ error: "db_error", message: error.message }, 500];
			return [{ rows: data ?? [], total: count ?? 0, page, page_size: PAGE }, 200];
		}
	}
	return [{ error: "unknown_action" }, 400];
}

Deno.serve(async (req: Request) => {
	const h = cors(req);
	const reply = (body: unknown, status = 200) =>
		new Response(JSON.stringify(body), { status, headers: { ...h, "Content-Type": "application/json" } });
	if (req.method === "OPTIONS") return new Response("ok", { headers: h });
	if (req.method !== "POST") return reply({ error: "bad_method" }, 405);
	// böngészőből csak az engedélyezett oldalról (más oldal a CORS miatt amúgy sem olvashatná a választ)
	const origin = req.headers.get("Origin");
	if (origin && !ALLOWED_ORIGINS.has(origin)) return reply({ error: "forbidden_origin" }, 403);

	let body: Body;
	try { body = await req.json(); } catch { return reply({ error: "bad_request" }, 400); }
	if (!body || typeof body !== "object") return reply({ error: "bad_request" }, 400);
	const action = String(body.action ?? "");

	const db = createClient(Deno.env.get("SUPABASE_URL")!, serviceKey(), {
		auth: { persistSession: false, autoRefreshToken: false },
	});
	try {
		const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
		const admin = await whoIsAdmin(db, token);
		if (admin === "no_login") return reply({ error: "not_logged_in" }, 401);
		if (admin === "no_admin") return reply({ error: "nincs_jog" }, 403);
		const [b, s] = await handle(db, admin, action, body);
		return reply(b, s);
	} catch (e) {
		console.error("admin hiba:", e);
		return reply({ error: "server_error" }, 500);
	}
});
