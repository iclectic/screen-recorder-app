-- Locked meeting notes. The phone and the computer encrypt the note
-- before this row is written. There is no column for the title, the
-- summary, the transcript, or the audio.
--
-- Google, Apple, and Microsoft sign-in are configured in the Supabase
-- dashboard. Their client secrets stay there. The app only ships the
-- public anon key.

create table if not exists public.sealed_notes (
  user_id uuid not null references auth.users (id) on delete cascade,
  meeting_id text not null,
  revision integer not null,
  kdf text not null,
  iterations integer not null,
  salt text not null,
  box text not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, meeting_id)
);

alter table public.sealed_notes enable row level security;

create policy "a person reads their own locked notes"
  on public.sealed_notes
  for select
  using (auth.uid() = user_id);

create policy "a person writes their own locked notes"
  on public.sealed_notes
  for insert
  with check (auth.uid() = user_id);

create policy "a person replaces their own locked notes"
  on public.sealed_notes
  for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
