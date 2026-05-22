# TaskFlow — Team Task Manager

A real-time team task management app with internal messaging, built with React + Supabase.

---

## Features

- ✅ Manager & Employee roles
- ✅ Task creation, assignment, status tracking (pending/completed)
- ✅ Manager-only task deletion
- ✅ Real-time task updates
- ✅ Task comment threads
- ✅ Real-time direct messaging between staff
- ✅ Message delete (sender only)
- ✅ Real-time notifications (recipient only)
- ✅ Manager dashboard: all pending tasks snapshot
- ✅ Staff management (manager adds/removes staff)
- ✅ Data auto-deleted after 2 years

---

## Setup Instructions

### Step 1 — Supabase Setup

1. Go to [supabase.com](https://supabase.com) and create a new project
2. Go to **SQL Editor → New Query**
3. Paste the entire contents of `supabase_schema.sql` and click **Run**
4. Go to **Project Settings → API** and copy:
   - Project URL
   - anon/public key

### Step 2 — Environment Variables

1. In your GitHub repo, go to **Settings → Secrets and variables → Actions** (for Vercel deployment)
2. Or create a `.env` file locally (never commit this file):

```
REACT_APP_SUPABASE_URL=your_project_url
REACT_APP_SUPABASE_ANON_KEY=your_anon_key
```

### Step 3 — Deploy to Vercel

1. Go to [vercel.com](https://vercel.com)
2. Sign in with GitHub
3. Click **Add New Project** → select this repository
4. Under **Environment Variables**, add:
   - `REACT_APP_SUPABASE_URL` = your Supabase URL
   - `REACT_APP_SUPABASE_ANON_KEY` = your Supabase anon key
5. Click **Deploy**

### Step 4 — Create Your First Manager Account

1. In Supabase, go to **Authentication → Users → Add User**
2. Enter your email and password
3. Then go to **SQL Editor** and run:

```sql
UPDATE profiles 
SET role = 'manager', full_name = 'Your Name', designation = 'Manager'
WHERE id = 'paste-the-user-id-here';
```

4. Log in to the app with that email and password
5. Use the **Staff** page to add your team members

### Step 5 — Enable Auto-Delete (2 years)

1. In Supabase Dashboard, go to **Database → Extensions**
2. Enable **pg_cron**
3. Go to SQL Editor and run:

```sql
select cron.schedule(
  'delete-old-records',
  '0 2 * * *',
  $$
    delete from tasks where created_at < now() - interval '2 years';
    delete from messages where created_at < now() - interval '2 years';
    delete from task_comments where created_at < now() - interval '2 years';
    delete from notifications where created_at < now() - interval '2 years';
  $$
);
```

---

## How It Works

| Who | Can do |
|-----|--------|
| Manager | Add staff, assign tasks, delete tasks, view all pending tasks, message anyone |
| Employee | Add own tasks, update task status, message staff, view own tasks |
| Both | Comment inside tasks, receive real-time notifications |

---

## Tech Stack

- **React** — Frontend
- **Supabase** — Database, Auth, Realtime
- **Vercel** — Hosting
- **GitHub** — Code storage
