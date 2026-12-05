-- Fandoms and characters are stored apart from tags, as JSON array strings like tags
alter table public.fics add column fandoms text not null default '[]';
alter table public.fics add column characters text not null default '[]';
