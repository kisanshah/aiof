-- AIOF Supabase Postgres Schema + RLS + Server Sync Trigger
-- Mirrors Drift AppDatabase v13 (excluding local-only app_meta and bundled catalog rows).

create or replace function public.set_synced_at()
returns trigger
language plpgsql
as $$
begin
  new.synced_at = now();
  return new;
end;
$$;

-- 1. Custom Exercises (bundled catalog stays local to each device)
create table public.exercises (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  primary_muscle text not null,
  secondary_muscles jsonb not null default '[]'::jsonb,
  category text not null,
  equipment text not null,
  prep_instructions text not null default '',
  execution_steps jsonb not null default '[]'::jsonb,
  form_tips jsonb not null default '[]'::jsonb,
  is_custom boolean not null default true,
  created_at bigint not null,
  tracking text not null default 'weightReps',
  updated_at bigint not null,
  deleted_at bigint,
  synced_at timestamptz not null default now()
);

-- 2. Routine Templates
create table public.routine_templates (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title text not null,
  suggested_days jsonb not null default '[]'::jsonb,
  notes text,
  sort_order integer not null default 0,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  synced_at timestamptz not null default now()
);

-- 3. Template Exercises (no FK on exercise_id because bundled exercises live locally)
create table public.template_exercises (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  template_id text not null references public.routine_templates(id) on delete cascade,
  exercise_id text not null,
  order_index integer not null,
  notes text,
  tracking text not null default 'weightReps',
  updated_at bigint not null,
  deleted_at bigint,
  synced_at timestamptz not null default now()
);

-- 4. Template Sets
create table public.template_sets (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  template_exercise_id text not null references public.template_exercises(id) on delete cascade,
  order_index integer not null,
  set_type text not null,
  target_reps integer,
  target_weight double precision,
  target_seconds integer,
  updated_at bigint not null,
  deleted_at bigint,
  synced_at timestamptz not null default now()
);

-- 5. Workout Sessions
create table public.workout_sessions (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title text not null,
  template_id text,
  status text not null,
  started_at bigint not null,
  completed_at bigint,
  updated_at bigint not null,
  deleted_at bigint,
  synced_at timestamptz not null default now()
);

-- 6. Session Exercises
create table public.session_exercises (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  session_id text not null references public.workout_sessions(id) on delete cascade,
  source_exercise_id text,
  name text not null,
  primary_muscle text not null,
  secondary_muscles jsonb not null default '[]'::jsonb,
  equipment text not null,
  order_index integer not null,
  tracking text not null default 'weightReps',
  updated_at bigint not null,
  deleted_at bigint,
  synced_at timestamptz not null default now()
);

-- 7. Session Sets
create table public.session_sets (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  session_exercise_id text not null references public.session_exercises(id) on delete cascade,
  order_index integer not null,
  set_type text not null,
  target_reps integer,
  target_weight double precision,
  target_seconds integer,
  actual_reps integer,
  actual_weight double precision,
  actual_seconds integer,
  is_completed boolean not null default false,
  completed_at bigint,
  updated_at bigint not null,
  deleted_at bigint,
  synced_at timestamptz not null default now()
);

-- 8. User Settings (1 row per user)
create table public.user_settings (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  theme_mode text not null,
  unit_system text not null,
  rest_timer_seconds integer not null default 90,
  auto_start_rest_timer boolean not null default true,
  haptics_enabled boolean not null default true,
  weekly_workout_goal integer not null default 4,
  notifications_enabled boolean not null default true,
  rest_timer_alert_enabled boolean not null default true,
  display_name text,
  height_cm double precision,
  birth_year integer,
  gender text,
  updated_at bigint not null default 0,
  synced_at timestamptz not null default now()
);

-- 9. Body Measurements
create table public.body_measurements (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  type text not null,
  value double precision not null,
  note text,
  measured_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  synced_at timestamptz not null default now()
);

-- 10. Custom Foods (bundled catalog stays local to each device)
create table public.foods (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  brand text,
  category text not null,
  serving_label text not null,
  serving_grams double precision,
  calories double precision not null,
  protein double precision not null,
  carbs double precision not null,
  fat double precision not null,
  fiber double precision,
  portion_label text,
  portion_grams double precision,
  is_custom boolean not null default true,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  synced_at timestamptz not null default now()
);

-- 11. Diet Goals
create table public.diet_goals (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  direction text not null,
  maintenance_calories integer not null,
  target_calories integer not null,
  protein_grams integer not null,
  carbs_grams integer not null,
  fat_grams integer not null,
  activity_level text not null,
  weight_kg double precision not null,
  height_cm double precision not null,
  age integer not null,
  gender text not null,
  created_at bigint not null,
  updated_at bigint not null,
  is_active boolean not null default true,
  deleted_at bigint,
  synced_at timestamptz not null default now()
);

-- 12. Meal Logs
create table public.meal_logs (
  id text primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  date text not null,
  meal_type text not null,
  food_id text,
  food_name text not null,
  serving_label text not null,
  servings double precision not null,
  calories double precision not null,
  protein double precision not null,
  carbs double precision not null,
  fat double precision not null,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  synced_at timestamptz not null default now()
);

-- Indexes + RLS + synced_at triggers for all 12 tables
do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'exercises',
    'routine_templates',
    'template_exercises',
    'template_sets',
    'workout_sessions',
    'session_exercises',
    'session_sets',
    'user_settings',
    'body_measurements',
    'foods',
    'diet_goals',
    'meal_logs'
  ]
  loop
    execute format('create index if not exists idx_%I_user_synced on public.%I (user_id, synced_at);', tbl, tbl);
    execute format('alter table public.%I enable row level security;', tbl);
    execute format(
      'create policy "Users manage own %1$s" on public.%1$I for all using (auth.uid() = user_id) with check (auth.uid() = user_id);',
      tbl
    );
    execute format(
      'create trigger trg_%1$s_synced_at before insert or update on public.%1$I for each row execute function public.set_synced_at();',
      tbl
    );
  end loop;
end;
$$;
