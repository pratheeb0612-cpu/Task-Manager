-- ============================================================
-- TASK MANAGER APP — FULL DATABASE SCHEMA
-- Run this entire file in Supabase SQL Editor
-- ============================================================

-- STEP 1: PROFILES TABLE (Staff members)
create table if not exists profiles (
  id uuid references auth.users on delete cascade primary key,
  full_name text not null,
  designation text,
  role text check (role in ('manager', 'employee')) default 'employee',
  created_at timestamptz default now()
);

-- STEP 2: TASKS TABLE
create table if not exists tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  assigned_to uuid references profiles(id) on delete set null,
  created_by uuid references profiles(id) on delete set null,
  status text check (status in ('pending', 'completed')) default 'pending',
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- STEP 3: TASK COMMENTS (Conversations inside tasks)
create table if not exists task_comments (
  id uuid primary key default gen_random_uuid(),
  task_id uuid references tasks(id) on delete cascade,
  author_id uuid references profiles(id) on delete set null,
  content text not null,
  created_at timestamptz default now()
);

-- STEP 4: DIRECT MESSAGES
create table if not exists messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid references profiles(id) on delete set null,
  receiver_id uuid references profiles(id) on delete set null,
  content text not null,
  is_deleted boolean default false,
  created_at timestamptz default now()
);

-- STEP 5: NOTIFICATIONS
create table if not exists notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade,
  type text,
  title text,
  body text,
  payload jsonb,
  is_read boolean default false,
  created_at timestamptz default now()
);

-- ============================================================
-- ENABLE ROW LEVEL SECURITY
-- ============================================================

alter table profiles enable row level security;
alter table tasks enable row level security;
alter table task_comments enable row level security;
alter table messages enable row level security;
alter table notifications enable row level security;

-- ============================================================
-- PROFILES POLICIES
-- ============================================================

-- Anyone logged in can view all profiles (needed to list staff)
create policy "profiles_select" on profiles
  for select using (auth.uid() is not null);

-- Only the user themselves or a manager can insert/update profiles
create policy "profiles_insert" on profiles
  for insert with check (auth.uid() = id);

create policy "profiles_update" on profiles
  for update using (
    auth.uid() = id or
    exists (select 1 from profiles where id = auth.uid() and role = 'manager')
  );

-- Only managers can delete profiles
create policy "profiles_delete" on profiles
  for delete using (
    exists (select 1 from profiles where id = auth.uid() and role = 'manager')
  );

-- ============================================================
-- TASKS POLICIES
-- ============================================================

-- All logged in users can view tasks
create policy "tasks_select" on tasks
  for select using (auth.uid() is not null);

-- All logged in users can create tasks
create policy "tasks_insert" on tasks
  for insert with check (auth.uid() is not null);

-- Employees can update only their own tasks' status
-- Managers can update any task
create policy "tasks_update" on tasks
  for update using (
    assigned_to = auth.uid() or
    created_by = auth.uid() or
    exists (select 1 from profiles where id = auth.uid() and role = 'manager')
  );

-- ONLY managers can delete tasks
create policy "tasks_delete" on tasks
  for delete using (
    exists (select 1 from profiles where id = auth.uid() and role = 'manager')
  );

-- ============================================================
-- TASK COMMENTS POLICIES
-- ============================================================

create policy "task_comments_select" on task_comments
  for select using (auth.uid() is not null);

create policy "task_comments_insert" on task_comments
  for insert with check (auth.uid() is not null);

create policy "task_comments_delete" on task_comments
  for delete using (
    author_id = auth.uid() or
    exists (select 1 from profiles where id = auth.uid() and role = 'manager')
  );

-- ============================================================
-- MESSAGES POLICIES
-- ============================================================

-- Only sender and receiver can view messages
create policy "messages_select" on messages
  for select using (
    sender_id = auth.uid() or receiver_id = auth.uid()
  );

create policy "messages_insert" on messages
  for insert with check (sender_id = auth.uid());

-- Only sender can soft-delete their own messages
create policy "messages_update" on messages
  for update using (sender_id = auth.uid());

-- ============================================================
-- NOTIFICATIONS POLICIES
-- ============================================================

-- Users can only see their own notifications
create policy "notifications_select" on notifications
  for select using (user_id = auth.uid());

create policy "notifications_insert" on notifications
  for insert with check (auth.uid() is not null);

create policy "notifications_update" on notifications
  for update using (user_id = auth.uid());

-- ============================================================
-- ENABLE REALTIME
-- ============================================================

alter publication supabase_realtime add table tasks;
alter publication supabase_realtime add table messages;
alter publication supabase_realtime add table notifications;
alter publication supabase_realtime add table task_comments;

-- ============================================================
-- AUTO-DELETE RECORDS OLDER THAN 2 YEARS (pg_cron)
-- Enable pg_cron in Supabase Dashboard > Extensions first
-- ============================================================

-- select cron.schedule(
--   'delete-old-records',
--   '0 2 * * *',
--   $$
--     delete from tasks where created_at < now() - interval '2 years';
--     delete from messages where created_at < now() - interval '2 years';
--     delete from task_comments where created_at < now() - interval '2 years';
--     delete from notifications where created_at < now() - interval '2 years';
--   $$
-- );

-- ============================================================
-- HELPER FUNCTION: auto-update updated_at on tasks
-- ============================================================

create or replace function update_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger tasks_updated_at
  before update on tasks
  for each row execute function update_updated_at();

-- ============================================================
-- HELPER FUNCTION: auto-create profile after signup
-- ============================================================

create or replace function handle_new_user()
returns trigger as $$
begin
  insert into profiles (id, full_name, designation, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', 'New User'),
    coalesce(new.raw_user_meta_data->>'designation', ''),
    coalesce(new.raw_user_meta_data->>'role', 'employee')
  );
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();
