-- ============================================================================
-- Python to AI Engineer Lab — Supabase Database Setup (Safe & RLS-Protected)
-- Paste this ENTIRE script into Supabase Dashboard -> SQL Editor -> Run
-- ============================================================================

-- 1. User Profiles (name, avatar, goal, leaderboard opt-in — NO email exposed!)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'Learner',
  avatar_url text,
  goal text not null default 'Become an AI Engineer',
  show_on_leaderboard boolean not null default true,
  updated_at timestamptz not null default now()
);

-- 2. Private User Progress (completed, read, quizzes, notes, bookmarks, setup)
create table if not exists public.user_progress (
  user_id uuid primary key references auth.users(id) on delete cascade,
  completed jsonb not null default '[]'::jsonb,
  read_lessons jsonb not null default '[]'::jsonb,
  quiz_checked jsonb not null default '[]'::jsonb,
  quiz_scores jsonb not null default '{}'::jsonb,
  bookmarks jsonb not null default '[]'::jsonb,
  notes jsonb not null default '{}'::jsonb,
  checklist jsonb not null default '{}'::jsonb,
  setup_done jsonb not null default '["sqlite"]'::jsonb,
  streak_days integer not null default 0,
  last_active_date text,
  updated_at timestamptz not null default now()
);

-- 3. Enable strict Row Level Security (RLS)
alter table public.profiles enable row level security;
alter table public.user_progress enable row level security;

-- 4. Grant API roles only what is needed (explicit, since auto-grant is off)
grant usage on schema public to anon, authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update on public.user_progress to authenticated;

-- 5. RLS Policies — users can ONLY read/write their OWN rows!
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own" on public.profiles
  for select to authenticated using (auth.uid() = id);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "progress_select_own" on public.user_progress;
create policy "progress_select_own" on public.user_progress
  for select to authenticated using (auth.uid() = user_id);

drop policy if exists "progress_insert_own" on public.user_progress;
create policy "progress_insert_own" on public.user_progress
  for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists "progress_update_own" on public.user_progress;
create policy "progress_update_own" on public.user_progress
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 6. Safe Public Friends Leaderboard Function (NO emails, NO private notes!)
create or replace function public.get_leaderboard()
returns table (
  display_name text,
  avatar_url text,
  goal text,
  completed_count integer,
  read_count integer,
  streak_days integer,
  updated_at timestamptz
)
language sql
security definer
set search_path = public
as $$
  select
    p.display_name,
    p.avatar_url,
    p.goal,
    coalesce(jsonb_array_length(u.completed), 0) as completed_count,
    coalesce(jsonb_array_length(u.read_lessons), 0) as read_count,
    coalesce(u.streak_days, 0) as streak_days,
    coalesce(u.updated_at, p.updated_at) as updated_at
  from public.profiles p
  left join public.user_progress u on u.user_id = p.id
  where p.show_on_leaderboard = true
  order by completed_count desc, read_count desc, updated_at desc
  limit 100;
$$;

grant execute on function public.get_leaderboard() to anon, authenticated;
