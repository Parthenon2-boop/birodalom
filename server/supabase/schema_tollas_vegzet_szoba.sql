-- Tollas Végzet – online szobák (Supabase Realtime Broadcast, privát „tv-<szobakód>” csatornák)
-- Futtatás: Supabase → SQL Editor → New query → ezt a fájlt bemásolni → Run (többször is lefuttatható).
--
-- Csak bejelentkezett fiók léphet be és írhat (mint a Heptarchiában): a játék a fiók tokenjével csatlakozik –
-- a letöltött változat a ParthLauncher fiókjával (fiok.json), a böngészős a honlapi belépéssel.
drop policy if exists "tollas_szoba_olvas" on realtime.messages;
create policy "tollas_szoba_olvas" on realtime.messages for select to authenticated
	using (realtime.messages.extension = 'broadcast' and (select realtime.topic()) like 'tv-%');
drop policy if exists "tollas_szoba_ir" on realtime.messages;
create policy "tollas_szoba_ir" on realtime.messages for insert to authenticated
	with check (realtime.messages.extension = 'broadcast' and (select realtime.topic()) like 'tv-%');
