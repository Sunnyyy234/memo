-- MEMO community schema for Supabase.
-- Run once in Supabase: SQL Editor → New query → paste → Run.
-- Also turn on: Authentication → Sign In / Providers → "Allow anonymous sign-ins".

create extension if not exists pgcrypto;

create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  alias text not null check (char_length(alias) between 1 and 24),
  topic text not null check (topic in ('ทั่วไป','ความเครียด','ความรัก','งาน/การเรียน','ครอบครัว','ชื่นชมตัวเอง')),
  text text not null check (char_length(text) between 3 and 1000),
  created_at timestamptz not null default now()
);

create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  author_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  alias text not null check (char_length(alias) between 1 and 24),
  text text not null check (char_length(text) between 1 and 500),
  created_at timestamptz not null default now()
);

create table if not exists public.hugs (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table if not exists public.reports (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create index if not exists posts_created_idx on public.posts (created_at desc);
create index if not exists comments_post_idx on public.comments (post_id, created_at);

-- Row level security: everyone signed in (anonymous sessions included) reads;
-- each person writes and deletes only their own rows.
alter table public.posts    enable row level security;
alter table public.comments enable row level security;
alter table public.hugs     enable row level security;
alter table public.reports  enable row level security;

create policy "posts read"        on public.posts    for select to authenticated using (true);
create policy "posts insert own"  on public.posts    for insert to authenticated with check (author_id = auth.uid());
create policy "posts delete own"  on public.posts    for delete to authenticated using (author_id = auth.uid());

create policy "comments read"       on public.comments for select to authenticated using (true);
create policy "comments insert own" on public.comments for insert to authenticated with check (author_id = auth.uid());
create policy "comments delete own" on public.comments for delete to authenticated using (author_id = auth.uid());

create policy "hugs read"       on public.hugs for select to authenticated using (true);
create policy "hugs insert own" on public.hugs for insert to authenticated with check (user_id = auth.uid());
create policy "hugs delete own" on public.hugs for delete to authenticated using (user_id = auth.uid());

create policy "reports read"       on public.reports for select to authenticated using (true);
create policy "reports insert own" on public.reports for insert to authenticated with check (user_id = auth.uid());

-- Anti-spam: at most 5 posts and 20 comments per person per 10 minutes.
create or replace function public.memo_rate_limit() returns trigger
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if tg_table_name = 'posts' then
    select count(*) into n from public.posts where author_id = new.author_id and created_at > now() - interval '10 minutes';
    if n >= 5 then raise exception 'rate_limited'; end if;
  else
    select count(*) into n from public.comments where author_id = new.author_id and created_at > now() - interval '10 minutes';
    if n >= 20 then raise exception 'rate_limited'; end if;
  end if;
  return new;
end $$;

drop trigger if exists posts_rate on public.posts;
create trigger posts_rate before insert on public.posts for each row execute function public.memo_rate_limit();
drop trigger if exists comments_rate on public.comments;
create trigger comments_rate before insert on public.comments for each row execute function public.memo_rate_limit();

-- Live updates in the feed.
alter publication supabase_realtime add table public.posts, public.comments, public.hugs, public.reports;

-- Moderation: delete any row from the Supabase Table Editor (the dashboard bypasses RLS).
-- Posts with 3+ reports are hidden in the app automatically. To review them:
--   select p.*, count(r.*) as reports from posts p join reports r on r.post_id = p.id group by p.id order by reports desc;
