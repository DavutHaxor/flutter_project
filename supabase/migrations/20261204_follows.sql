-- ============================================================
-- Follows: YouTube-style "subscribe" to an author.
-- Run once in the Supabase SQL editor (after the votes migration).
-- Safe to re-run.
-- ============================================================
create table if not exists public.follows (
  follower_id uuid not null references auth.users(id) on delete cascade,
  author_id   uuid not null references auth.users(id) on delete cascade,
  -- Display name at follow time, so the list renders without a join.
  author_name text not null default 'Anonymous',
  created_at  timestamptz not null default now(),
  primary key (follower_id, author_id),
  check (follower_id <> author_id)
);
create index if not exists follows_author_id_idx on public.follows(author_id);

alter table public.follows enable row level security;

drop policy if exists "read own follows" on public.follows;
create policy "read own follows" on public.follows
  for select using (auth.uid() = follower_id);

drop policy if exists "follow as yourself" on public.follows;
create policy "follow as yourself" on public.follows
  for insert with check (auth.uid() = follower_id);

drop policy if exists "update own follows" on public.follows;
create policy "update own follows" on public.follows
  for update using (auth.uid() = follower_id)
  with check (auth.uid() = follower_id);

drop policy if exists "unfollow as yourself" on public.follows;
create policy "unfollow as yourself" on public.follows
  for delete using (auth.uid() = follower_id);
