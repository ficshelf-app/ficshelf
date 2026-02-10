-- Create shelves table
create table public.shelves (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  color text,
  description text,
  icon text,
  created_at timestamptz,
  updated_at timestamptz,
  modified_at timestamptz not null default now(),
  is_deleted boolean not null default false
);

-- Create fic_shelves join table
create table public.fic_shelves (
  fic_id text not null references public.fics(id) on delete cascade,
  shelf_id text not null references public.shelves(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  modified_at timestamptz not null default now(),
  is_deleted boolean not null default false,
  primary key (fic_id, shelf_id)
);

-- Create indexes
create index idx_shelves_user_id on public.shelves(user_id);
create index idx_shelves_modified_at on public.shelves(modified_at);
create index idx_fic_shelves_user_id on public.fic_shelves(user_id);
create index idx_fic_shelves_modified_at on public.fic_shelves(modified_at);

-- Enable Row Level Security
alter table public.shelves enable row level security;
alter table public.fic_shelves enable row level security;

-- RLS Policies for shelves
create policy "Users can view their own shelves"
on public.shelves for select to authenticated
using ((select auth.uid()) = user_id);

create policy "Users can insert their own shelves"
on public.shelves for insert to authenticated
with check ((select auth.uid()) = user_id);

create policy "Users can update their own shelves"
on public.shelves for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

create policy "Users can delete their own shelves"
on public.shelves for delete to authenticated
using ((select auth.uid()) = user_id);

-- RLS Policies for fic_shelves
create policy "Users can view their own fic_shelves"
on public.fic_shelves for select to authenticated
using ((select auth.uid()) = user_id);

create policy "Users can insert their own fic_shelves"
on public.fic_shelves for insert to authenticated
with check ((select auth.uid()) = user_id);

create policy "Users can update their own fic_shelves"
on public.fic_shelves for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

create policy "Users can delete their own fic_shelves"
on public.fic_shelves for delete to authenticated
using ((select auth.uid()) = user_id);
