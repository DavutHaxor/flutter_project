-- ============================================================
-- Replies to comments (one level, YouTube-style).
-- Run once in the Supabase SQL editor. Safe to re-run.
-- A reply points at its top-level comment; deleting that comment
-- deletes its replies.
-- ============================================================
alter table public.comments
  add column if not exists parent_id uuid
  references public.comments(id) on delete cascade;

create index if not exists comments_parent_id_idx
  on public.comments(parent_id);

-- A reply must be on the same post as its parent, and replies can't nest.
create or replace function public.check_comment_parent()
returns trigger language plpgsql as $$
declare
  parent record;
begin
  if new.parent_id is null then
    return new;
  end if;
  select post_id, parent_id into parent
    from public.comments where id = new.parent_id;
  if not found or parent.post_id <> new.post_id then
    raise exception 'reply must be on the same post as its parent';
  end if;
  if parent.parent_id is not null then
    raise exception 'replies cannot be nested';
  end if;
  return new;
end $$;

drop trigger if exists comments_check_parent on public.comments;
create trigger comments_check_parent
  before insert or update of parent_id, post_id on public.comments
  for each row execute function public.check_comment_parent();
