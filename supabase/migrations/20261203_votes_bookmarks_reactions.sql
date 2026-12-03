-- ============================================================
-- Votes (Reddit-style), bookmarks (X-style) and comment reactions.
-- Run once in the Supabase SQL editor. Safe to re-run.
-- The old `likes` table is left untouched; existing likes are copied
-- over as upvotes.
-- ============================================================

-- ---------- Post votes: +1 / -1 per user per post ----------
create table if not exists public.post_votes (
  user_id    uuid not null references auth.users(id) on delete cascade,
  post_id    uuid not null references public.posts(id) on delete cascade,
  value      smallint not null check (value in (-1, 1)),
  created_at timestamptz not null default now(),
  primary key (user_id, post_id)
);
create index if not exists post_votes_post_id_idx on public.post_votes(post_id);

alter table public.post_votes enable row level security;

drop policy if exists "votes are public" on public.post_votes;
create policy "votes are public" on public.post_votes
  for select using (true);

drop policy if exists "vote as yourself" on public.post_votes;
create policy "vote as yourself" on public.post_votes
  for insert with check (auth.uid() = user_id);

drop policy if exists "change own vote" on public.post_votes;
create policy "change own vote" on public.post_votes
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "remove own vote" on public.post_votes;
create policy "remove own vote" on public.post_votes
  for delete using (auth.uid() = user_id);

-- Score per post (upvotes minus downvotes).
create or replace view public.post_scores
with (security_invoker = true) as
  select post_id, coalesce(sum(value), 0)::int as score
  from public.post_votes
  group by post_id;

grant select on public.post_scores to anon, authenticated;

-- Carry existing likes over as upvotes.
insert into public.post_votes (user_id, post_id, value)
  select user_id, post_id, 1 from public.likes
  on conflict (user_id, post_id) do nothing;

-- ---------- Bookmarks: private to each user ----------
create table if not exists public.bookmarks (
  user_id    uuid not null references auth.users(id) on delete cascade,
  post_id    uuid not null references public.posts(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, post_id)
);

alter table public.bookmarks enable row level security;

drop policy if exists "read own bookmarks" on public.bookmarks;
create policy "read own bookmarks" on public.bookmarks
  for select using (auth.uid() = user_id);

drop policy if exists "add own bookmarks" on public.bookmarks;
create policy "add own bookmarks" on public.bookmarks
  for insert with check (auth.uid() = user_id);

drop policy if exists "remove own bookmarks" on public.bookmarks;
create policy "remove own bookmarks" on public.bookmarks
  for delete using (auth.uid() = user_id);

-- ---------- Comment reactions: one row per user/comment/emoji ----------
create table if not exists public.comment_reactions (
  user_id    uuid not null references auth.users(id) on delete cascade,
  comment_id uuid not null references public.comments(id) on delete cascade,
  post_id    uuid not null references public.posts(id) on delete cascade,
  emoji      text not null check (emoji in ('👍', '❤️', '😂', '😮', '😢', '🔥')),
  created_at timestamptz not null default now(),
  primary key (user_id, comment_id, emoji)
);
create index if not exists comment_reactions_post_id_idx
  on public.comment_reactions(post_id);

alter table public.comment_reactions enable row level security;

drop policy if exists "reactions are public" on public.comment_reactions;
create policy "reactions are public" on public.comment_reactions
  for select using (true);

-- post_id must match the comment's post, so counts can't be spoofed
-- onto another post.
drop policy if exists "react as yourself" on public.comment_reactions;
create policy "react as yourself" on public.comment_reactions
  for insert with check (
    auth.uid() = user_id
    and exists (
      select 1 from public.comments c
      where c.id = comment_id and c.post_id = comment_reactions.post_id
    )
  );

drop policy if exists "remove own reactions" on public.comment_reactions;
create policy "remove own reactions" on public.comment_reactions
  for delete using (auth.uid() = user_id);
