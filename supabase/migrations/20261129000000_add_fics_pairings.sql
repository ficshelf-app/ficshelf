-- Pairings are stored apart from tags, as a JSON array string like tags
alter table public.fics add column pairings text not null default '[]';
