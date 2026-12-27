-- ============================================================================
-- Python to AI Engineer Lab — Private Profile & Progress Setup (Strict RLS)
-- Paste into Supabase Dashboard -> SQL Editor -> Run
-- ============================================================================

-- Remove public leaderboard if previously created
drop function if exists public.get_leaderboard();

-- 1. Private User Profiles (only visible to the owner!)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'Learner',
  avatar_url text,
  goal text not null default 'Become an AI Engineer',
  updated_at timestamptz not null default now()
);

-- If upgrading from an older version, drop old leaderboard column if present
alter table public.profiles drop column if exists show_on_leaderboard;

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

-- 4. Grant API roles only what is needed
grant usage on schema public to authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update on public.user_progress to authenticated;

-- 5. RLS Policies — EVERY user can ONLY access their OWN row!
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
