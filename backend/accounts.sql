-- Supabase Auth issues the user ID. No passwords or email addresses in game saves.
begin;
create table public.coach_trips (
  player uuid not null default auth.uid() references auth.users(id) on delete cascade,
  mode text not null check (mode in ('service','free')),
  revision integer not null default 1 check (revision > 0),
  trip jsonb not null check (jsonb_typeof(trip)='object' and octet_length(trip::text)<=4096),
  primary key (player,mode)
);
alter table public.coach_trips enable row level security;
revoke all on public.coach_trips from anon, authenticated, public;
grant select, insert(mode,trip), update(trip,revision) on public.coach_trips to authenticated;
create policy own_trips on public.coach_trips for all to authenticated
 using ((select auth.uid())=player) with check ((select auth.uid())=player);
commit;
