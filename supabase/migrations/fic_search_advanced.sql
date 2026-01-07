create or replace function fic_search_advanced(
  title_queries text[] default '{}',
  author_queries text[] default '{}',
  description_queries text[] default '{}',
  review_queries text[] default '{}',
  tag_queries text[] default '{}',
  untagged_queries text[] default '{}',
  read_status text default null,
  rating_min int default null,
  rating_max int default null,
  added_at_from timestamp with time zone default null,
  added_at_to timestamp with time zone default null,
  sort_field text default 'added_at',
  sort_direction text default 'desc'
)
returns table (fics public.fics)
language plpgsql
security definer
set search_path = public
as $$
declare
  sort_col text;
  sort_dir text;
  where_clause text;
  result_query text;
  idx int;
begin
  sort_col := lower(sort_field);
  sort_dir := lower(sort_direction);

  if sort_col not in ('added_at', 'finished_at', 'words', 'title', 'author', 'rating') then
    sort_col := 'added_at';
  end if;

  if sort_dir not in ('asc', 'desc') then
    sort_dir := 'desc';
  end if;

  where_clause := '"user" = auth.uid()';
  
  if array_length(title_queries, 1) > 0 then
    where_clause := where_clause || ' and (';
    for idx in 1..array_length(title_queries, 1) loop
      if idx > 1 then
        where_clause := where_clause || ' or ';
      end if;
      where_clause := where_clause || 'title like ''' || title_queries[idx] || '''';
    end loop;
    where_clause := where_clause || ')';
  end if;
  
  if array_length(author_queries, 1) > 0 then
    where_clause := where_clause || ' and (';
    for idx in 1..array_length(author_queries, 1) loop
      if idx > 1 then
        where_clause := where_clause || ' or ';
      end if;
      where_clause := where_clause || 'author like ''' || author_queries[idx] || '''';
    end loop;
    where_clause := where_clause || ')';
  end if;
  
  if array_length(description_queries, 1) > 0 then
    where_clause := where_clause || ' and (';
    for idx in 1..array_length(description_queries, 1) loop
      if idx > 1 then
        where_clause := where_clause || ' or ';
      end if;
      where_clause := where_clause || 'description like ''' || description_queries[idx] || '''';
    end loop;
    where_clause := where_clause || ')';
  end if;
  
  if array_length(review_queries, 1) > 0 then
    where_clause := where_clause || ' and (';
    for idx in 1..array_length(review_queries, 1) loop
      if idx > 1 then
        where_clause := where_clause || ' or ';
      end if;
      where_clause := where_clause || 'review like ''' || review_queries[idx] || '''';
    end loop;
    where_clause := where_clause || ')';
  end if;
  
  if array_length(tag_queries, 1) > 0 then
    where_clause := where_clause || ' and (';
    for idx in 1..array_length(tag_queries, 1) loop
      if idx > 1 then
        where_clause := where_clause || ' or ';
      end if;
      where_clause := where_clause || 'array_to_string(tags, '','') like ''' || tag_queries[idx] || '''';
    end loop;
    where_clause := where_clause || ')';
  end if;
  
  if read_status is not null then
    where_clause := where_clause || ' and read_status = ''' || read_status || '''';
  end if;
  
  if rating_min is not null then
    where_clause := where_clause || ' and rating >= ' || rating_min;
  end if;
  
  if rating_max is not null then
    where_clause := where_clause || ' and rating <= ' || rating_max;
  end if;
  
  if added_at_from is not null then
    where_clause := where_clause || ' and added_at >= ''' || added_at_from || '''';
  end if;
  
  if added_at_to is not null then
    where_clause := where_clause || ' and added_at <= ''' || added_at_to || '''';
  end if;
  
  if array_length(untagged_queries, 1) > 0 then
    where_clause := where_clause || ' and (';
    for idx in 1..array_length(untagged_queries, 1) loop
      if idx > 1 then
        where_clause := where_clause || ' and ';
      end if;
      where_clause := where_clause || '(';
      where_clause := where_clause || 'title like ''' || untagged_queries[idx] || ''' or ';
      where_clause := where_clause || 'author like ''' || untagged_queries[idx] || ''' or ';
      where_clause := where_clause || 'description like ''' || untagged_queries[idx] || ''' or ';
      where_clause := where_clause || 'review like ''' || untagged_queries[idx] || ''' or ';
      where_clause := where_clause || 'array_to_string(tags, '','') like ''' || untagged_queries[idx] || '''';
      where_clause := where_clause || ')';
    end loop;
    where_clause := where_clause || ')';
  end if;
  
  result_query := 'select * from public.fics where ' || where_clause || ' order by "' || sort_col || '" ' || sort_dir;
  
  return query execute result_query;
end;
$$;

grant execute on function fic_search_advanced(
  text[], text[], text[], text[], text[], text[], text[], text, int, int, timestamp with time zone, timestamp with time zone, text, text
) to authenticated;
