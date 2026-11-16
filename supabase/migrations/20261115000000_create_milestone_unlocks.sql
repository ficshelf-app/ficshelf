-- Create milestone_unlocks table
create table public.milestone_unlocks (
  user_id uuid not null references auth.users(id) on delete cascade,
  milestone_id text not null,
  unlocked_at timestamptz not null,
  seen_at timestamptz,
  modified_at timestamptz not null default now(),
  primary key (user_id, milestone_id)
);

-- Create indexes
create index idx_milestone_unlocks_user_id on public.milestone_unlocks(user_id);

-- Enable Row Level Security
alter table public.milestone_unlocks enable row level security;

-- RLS Policies for milestone_unlocks
create policy "Users can view their own milestone_unlocks"
on public.milestone_unlocks for select to authenticated
using ((select auth.uid()) = user_id);

create policy "Users can insert their own milestone_unlocks"
on public.milestone_unlocks for insert to authenticated
with check ((select auth.uid()) = user_id);

create policy "Users can update their own milestone_unlocks"
on public.milestone_unlocks for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

create policy "Users can delete their own milestone_unlocks"
on public.milestone_unlocks for delete to authenticated
using ((select auth.uid()) = user_id);
