-- Fluid Net: schema Supabase per mappe condivise.
-- Da eseguire una volta in Supabase → SQL Editor → New query → Run.
-- Si può rieseguire: crea solo ciò che manca e riscrive funzioni e regole.

-- ---------- tabelle ----------
create table if not exists public.maps (
  id          text primary key,
  owner       uuid not null default auth.uid() references auth.users on delete cascade,
  owner_email text not null default lower(coalesce(auth.jwt() ->> 'email', '')),
  name        text not null default '',
  doc         jsonb not null default '{"nodes":[],"edges":[]}',
  brief       jsonb,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- condivisione per email: vale anche per chi non si è ancora registrato
create table if not exists public.map_members (
  map_id   text not null references public.maps on delete cascade,
  email    text not null check (email = lower(email) and email like '%@%'),
  role     text not null check (role in ('editor', 'viewer')),
  added_at timestamptz not null default now(),
  primary key (map_id, email)
);
create index if not exists map_members_email on public.map_members (email);

-- ruolo dell'utente collegato su una mappa: owner | editor | viewer | null
-- (security definer: legge le tabelle senza ricadere nelle regole qui sotto)
create or replace function public.map_role(mid text) returns text
language sql stable security definer set search_path = public as $$
  select case
    when exists (select 1 from maps where id = mid and owner = auth.uid()) then 'owner'
    else (select role from map_members where map_id = mid and email = lower(auth.jwt() ->> 'email'))
  end
$$;
revoke all on function public.map_role(text) from public, anon;
grant execute on function public.map_role(text) to authenticated;

-- ---------- regole di accesso (RLS) ----------
alter table public.maps enable row level security;
alter table public.map_members enable row level security;

-- permessi espliciti: i progetti recenti non li concedono più in automatico.
-- Chi non ha fatto l'accesso (anon) non vede nulla; per gli altri decidono le regole qui sotto.
revoke all on public.maps, public.map_members from anon;
grant usage on schema public to authenticated;
grant select, delete on public.maps to authenticated;
grant select, insert, update, delete on public.map_members to authenticated;

-- proprietario ed email del proprietario li decide il server; id e proprietario restano fissi
revoke insert, update on public.maps from authenticated, anon;
grant insert (id, name, doc, brief) on public.maps to authenticated;
grant update (name, doc, brief, updated_at) on public.maps to authenticated;

drop policy if exists "maps: leggere" on public.maps;
-- il confronto diretto su owner serve a insert ... returning: dentro lo stesso comando
-- map_role non vede ancora la riga appena creata
create policy "maps: leggere" on public.maps for select to authenticated
  using (owner = auth.uid() or public.map_role(id) is not null);
drop policy if exists "maps: creare" on public.maps;
create policy "maps: creare" on public.maps for insert to authenticated
  with check (owner = auth.uid());
drop policy if exists "maps: modificare" on public.maps;
create policy "maps: modificare" on public.maps for update to authenticated
  using (public.map_role(id) in ('owner', 'editor'));
drop policy if exists "maps: eliminare" on public.maps;
create policy "maps: eliminare" on public.maps for delete to authenticated
  using (owner = auth.uid());

drop policy if exists "membri: leggere" on public.map_members;
create policy "membri: leggere" on public.map_members for select to authenticated
  using (public.map_role(map_id) is not null);
drop policy if exists "membri: aggiungere" on public.map_members;
create policy "membri: aggiungere" on public.map_members for insert to authenticated
  with check (public.map_role(map_id) = 'owner');
drop policy if exists "membri: cambiare ruolo" on public.map_members;
create policy "membri: cambiare ruolo" on public.map_members for update to authenticated
  using (public.map_role(map_id) = 'owner');
drop policy if exists "membri: togliere o uscire" on public.map_members;
create policy "membri: togliere o uscire" on public.map_members for delete to authenticated
  using (public.map_role(map_id) = 'owner' or email = lower(auth.jwt() ->> 'email'));

-- ---------- immagini (Storage) ----------
-- percorso dei file: <id mappa>/<id immagine>
insert into storage.buckets (id, name, public)
  values ('assets', 'assets', false)
  on conflict (id) do nothing;

drop policy if exists "immagini: leggere" on storage.objects;
create policy "immagini: leggere" on storage.objects for select to authenticated
  using (bucket_id = 'assets' and public.map_role((storage.foldername(name))[1]) is not null);
drop policy if exists "immagini: caricare" on storage.objects;
create policy "immagini: caricare" on storage.objects for insert to authenticated
  with check (bucket_id = 'assets' and public.map_role((storage.foldername(name))[1]) in ('owner', 'editor'));
drop policy if exists "immagini: eliminare" on storage.objects;
create policy "immagini: eliminare" on storage.objects for delete to authenticated
  using (bucket_id = 'assets' and public.map_role((storage.foldername(name))[1]) in ('owner', 'editor'));

-- ---------- tempo reale (canali privati "map:<id>") ----------
-- tutti i membri ricevono; scrivono solo proprietario ed editor (i lettori annunciano solo la presenza)
drop policy if exists "realtime: ricevere" on realtime.messages;
create policy "realtime: ricevere" on realtime.messages for select to authenticated
  using (realtime.topic() like 'map:%' and public.map_role(substr(realtime.topic(), 5)) is not null);
drop policy if exists "realtime: inviare" on realtime.messages;
create policy "realtime: inviare" on realtime.messages for insert to authenticated
  with check (
    realtime.topic() like 'map:%' and (
      public.map_role(substr(realtime.topic(), 5)) in ('owner', 'editor')
      or (realtime.messages.extension = 'presence' and public.map_role(substr(realtime.topic(), 5)) is not null)
    )
  );
