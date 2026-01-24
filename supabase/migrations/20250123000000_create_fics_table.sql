-- Create fics table
create table public.fics (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  author text not null,
  words integer not null,
  source text unique,
  description text,
  chapters integer,
  status text not null,
  read_status text not null,
  read_chapter integer,
  rating integer,
  review text,
  tags text not null default '[]',
  created_at timestamptz,
  updated_at timestamptz,
  added_at timestamptz not null default now(),
  finished_at timestamptz,
  modified_at timestamptz not null default now(),
  is_deleted boolean not null default false
);

-- Create indexes for better query performance
create index idx_fics_user_id on public.fics(user_id);
create index idx_fics_id on public.fics(id);
create index idx_fics_modified_at on public.fics(modified_at);

-- Enable Row Level Security
alter table public.fics enable row level security;

-- RLS Policies
-- Users can only read their own fics
create policy "Users can view their own fics"
on public.fics for select
to authenticated
using ((select auth.uid()) = user_id);

-- Users can insert their own fics
create policy "Users can insert their own fics"
on public.fics for insert
to authenticated
with check ((select auth.uid()) = user_id);

-- Users can update their own fics
create policy "Users can update their own fics"
on public.fics for update
to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

-- Users can delete their own fics
create policy "Users can delete their own fics"
on public.fics for delete
to authenticated
using ((select auth.uid()) = user_id);
