-- ParthLauncher – hozzáférés a fejlesztés alatt álló, titkos játékokhoz (Antiquitas, Saecula, Templomos …)
--
-- Az admin a weboldalon (docs/admin.html → admin függvény, "jatek" művelet) egy-egy fióknak megnyithat
-- egy titkos játékot. A jatek-access függvény ebből a táblából dönti el, hogy a nem admin fiók
-- a launcherben lássa-e és letölthesse-e a játékot. Az admin fiók mindig mindegyiket látja.
--
-- Futtatás: Supabase → SQL Editor → ezt a fájlt beilleszteni → Run (többször is futtatható).

create table if not exists public.jatek_hozzaferes (
	user_id    uuid        not null references auth.users (id) on delete cascade,
	game       text        not null,
	admin_name text,
	megjegyzes text,
	created_at timestamptz not null default now(),
	primary key (user_id, game)
);

-- csak a szerverfüggvények (service_role) érik el: a böngészőből és a launcherből közvetlenül nem
alter table public.jatek_hozzaferes enable row level security;
revoke all on public.jatek_hozzaferes from anon, authenticated;
