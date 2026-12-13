-- hatebook backend schema (Supabase / Postgres). Run in the SQL editor.
-- Mirrors the demo's moderation model so the front end can swap localStorage for these tables.

create table profiles (
  id uuid primary key references auth.users on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 40),
  is_moderator boolean not null default false,
  is_banned boolean not null default false,
  created_at timestamptz not null default now()
);

create table hates (            -- the things a user hates
  user_id uuid references profiles on delete cascade,
  label text not null check (char_length(label) between 1 and 40),
  primary key (user_id, label)
);

create table posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references profiles on delete cascade,
  topic text,
  body text not null check (char_length(body) between 1 and 500),
  status text not null default 'live' check (status in ('live','removed')),
  created_at timestamptz not null default now()
);

create table comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references posts on delete cascade,
  author_id uuid not null references profiles on delete cascade,
  body text not null check (char_length(body) between 1 and 200),
  status text not null default 'live' check (status in ('live','removed')),
  created_at timestamptz not null default now()
);

create table blocks (
  blocker_id uuid references profiles on delete cascade,
  blocked_id uuid references profiles on delete cascade,
  primary key (blocker_id, blocked_id)
);

create table reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references profiles,
  post_id uuid references posts on delete cascade,
  comment_id uuid references comments on delete cascade,
  reason text not null check (reason in ('target','threat','harass','spam','other')),
  note text check (char_length(note) <= 300),
  status text not null default 'open' check (status in ('open','dismissed','removed','banned')),
  resolved_by uuid references profiles,
  created_at timestamptz not null default now(),
  check ((post_id is not null) <> (comment_id is not null)),
  unique (reporter_id, post_id, comment_id)   -- one report per user per item
);

-- Shared hates between the current user and another user (matching).
create view shared_hates as
select a.user_id as me, b.user_id as them, array_agg(a.label) as labels, count(*) as n
from hates a join hates b on lower(a.label) = lower(b.label) and a.user_id <> b.user_id
group by a.user_id, b.user_id;

-- Auto-hide: a post with 3+ open reports is hidden from everyone until reviewed.
create view visible_posts as
select p.* from posts p
where p.status = 'live'
  and (select count(*) from reports r where r.post_id = p.id and r.status = 'open') < 3
  and not exists (select 1 from profiles u where u.id = p.author_id and u.is_banned);

-- Row level security -------------------------------------------------------
alter table profiles enable row level security;
alter table hates    enable row level security;
alter table posts    enable row level security;
alter table comments enable row level security;
alter table blocks   enable row level security;
alter table reports  enable row level security;

create function is_mod() returns boolean language sql stable security definer as
$$ select coalesce((select is_moderator from profiles where id = auth.uid()), false) $$;

create policy "read profiles"  on profiles for select using (true);
create policy "edit own profile" on profiles for update using (id = auth.uid())
  with check (id = auth.uid() and is_moderator = (select is_moderator from profiles where id = auth.uid())
              and is_banned = (select is_banned from profiles where id = auth.uid()));  -- can't self-promote / unban

create policy "read hates"   on hates for select using (true);
create policy "manage own hates" on hates for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "read live posts" on posts for select using (status = 'live' or author_id = auth.uid() or is_mod());
create policy "insert own post" on posts for insert with check (
  author_id = auth.uid() and not exists (select 1 from profiles where id = auth.uid() and is_banned));
create policy "mods moderate posts" on posts for update using (is_mod());

create policy "read live comments" on comments for select using (status = 'live' or author_id = auth.uid() or is_mod());
create policy "insert own comment" on comments for insert with check (
  author_id = auth.uid() and not exists (select 1 from profiles where id = auth.uid() and is_banned));
create policy "mods moderate comments" on comments for update using (is_mod());

create policy "manage own blocks" on blocks for all using (blocker_id = auth.uid()) with check (blocker_id = auth.uid());

create policy "file a report" on reports for insert with check (reporter_id = auth.uid());
create policy "see own reports" on reports for select using (reporter_id = auth.uid() or is_mod());
create policy "mods resolve reports" on reports for update using (is_mod());

-- Make yourself the first moderator after signing up:
-- update profiles set is_moderator = true where id = '<your auth user id>';

-- Server-side text checks (threats / people-targeting) should also run in an
-- Edge Function or trigger; the client-side filter in index.html is only a first pass.
