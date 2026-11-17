-- Create purged_fics table: synced tombstones for permanently deleted fics
create table public.purged_fics (
  user_id uuid not null references auth.users(id) on delete cascade,
  fic_id text not null,
  purged_at timestamptz not null default now(),
  primary key (user_id, fic_id)
);

-- Enable Row Level Security
alter table public.purged_fics enable row level security;

-- RLS Policies for purged_fics
create policy "Users can view their own purged_fics"
on public.purged_fics for select to authenticated
using ((select auth.uid()) = user_id);

create policy "Users can insert their own purged_fics"
on public.purged_fics for insert to authenticated
with check ((select auth.uid()) = user_id);

create policy "Users can update their own purged_fics"
on public.purged_fics for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

create policy "Users can delete their own purged_fics"
on public.purged_fics for delete to authenticated
using ((select auth.uid()) = user_id);
