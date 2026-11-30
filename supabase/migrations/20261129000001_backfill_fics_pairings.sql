-- One-off: move pairing tags out of fics.tags into fics.pairings.
-- Tags are only moved when they pass is_pairing_tag; anything unrecognised stays a tag.
-- Rewritten rows get a fresh modified_at so clients pick them up on the next sync.

create function pg_temp.is_pairing_tag(tag text) returns boolean
language sql immutable as $$
  select case
    when tag not like '%/%' then false
    when tag = any (array[
      '24/7 bdsm lifestyle', 'A/B/O', 'Age Regression/De-Aging', 'Alien/Human Relationships',
      'Ambiguous/Open Ending', 'Bathing/Washing', 'Boss/Employee Relationship',
      'Diary/Journal', 'Heat/rut', 'Humor/Adventure', 'Love Potion/Spell', 'Love/Hate',
      'Master/Slave', 'Mentor/Protégé', 'Mind/Mood Altering Substances',
      'Muteness/Selective Mutism', 'Predator/Prey', 'Separation/Reunion',
      'Wizard Healing/Healers', 'Threesome - F/F/M', 'Threesome - M/M/M',
      'Almost Everyone Ships Fleur/Harry', 'Harry/Ginny, Hermione Granger, Ron Weasley',
      'Harry/Hermione kind of invisible for the first few chapters',
      'Not Molly/Ron/Hermione friendly', 'She/Her Pronouns for Harry Styles',
      'Writer/Layabout Draco Malfoy',
      'Albus Dumbledore, Harry/Ginny, Hermione Granger, Minerva McG',
      'draco: sees the future / also draco: fine i''ll fix it myself',
      'Dubious Consent Due To Patient/Healer Dynamic', 'Mild D/S elements',
      'problematic therapist/patient stuff', 'Remus has undiagnosed BPD/Bipolar II Disorder',
      'slow burn severitus and in stepfather/stepson sense', 'Somebody Lives/Not Everyone Dies',
      'Older Man/Younger Man', 'Older Man/Younger Woman',
      'Sirius Black Finds Out About Regulus Black/James Potter',
      'Top/Bottom Versatile Bang Chan (Stray Kids)', 'Top/Bottom Versatile Yang Jeongin | I.N',
      'Choi Soobin/Choi Yeonjun Get Married', 'Sirius Black/Remus Lupin Angst',
      'Sirius Black/Remus Lupin In Love', 'Draco Malfoy/Harry Potter-centric',
      'Regulus Black/James Potter-centric', 'Harry Potter/Ginny Weasley Smut',
      'Harry Potter/Matilda parallel', 'Susan Bones/Ernie Macmillan mentioned'
    ])
      or lower(tag) ~ '^h/d |therapist/patient|^this is for all my |big bang|erised|wireless'
      then false
    when tag = any (array[
      'Harry Potter/Voldemort', 'Harry/Ginny', 'Harry/Draco', 'Ron/Hermione',
      'Harry Potter/Romilda Vane (non-con)', 'Background Harry/Ginny',
      'Background Silvermist/Rosetta', 'Deidara/Uchiha Itachi', 'Dudley Dursley/Undisclosed',
      'Fred Weasley/George Weasley/Blaise Zabini', 'Harry Potter/OMC',
      'Harry Potter/Tom Riddle/Ginny Weasley',
      'Harry Styles/Louis Tomlinson/Original Male Character(s)',
      'Hermione Granger/Harry Potter/Ron Weasley',
      'Minor Choi Beomgyu/Huening Kai/Kang Taehyun - Relationship',
      'Minor Implied Hermione Granger/Ron Weasley/Daphne Greengrass', 'OMC/OFC',
      'Past James Potter/Lilly Evens Potter/Severus Snape',
      'Regulus Black/Barty Crouch Jr./James Potter', 'Sirius Black/Remus Lupin/James Potter',
      'Torres/Grendel King', 'Voldemort/Molly Weasley', 'past Draco/Astoria',
      'past Harry/Others', 'Death/Harry Potter', 'Death/Severus Snape',
      'Hedwig/Draco Malfoy''s Owl', 'Slow Burn Draco/Harry'
    ]) then true
    when lower(tag) ~ ('^(m/m|f/m|f/f|m/other|f/other|action/adventure|grief/mourning|friendship/love)$'
      || '|hurt/comfort|implied/referenced|alternate universe|dom/sub|alpha|omega|non-con|abuse'
      || '|^(rape/|mating cycles/|plot what plot/|fake/pretend|muggle/wizard|emotional/psychological)')
      then false
    when tag like '% | %' or tag ~ ' [A-Z]\..*/|/[A-Z]\. ' then true
    when length(tag) - length(replace(tag, '/', '')) <> 1 then false
    when tag ~ '/.*\(.*\)$' then true
    else strpos(split_part(tag, '/', 1), ' ') > 0 and strpos(split_part(tag, '/', 2), ' ') > 0
  end
$$;

update public.fics as target
set tags = rewritten.tags,
    pairings = rewritten.pairings,
    modified_at = now()
from (
  select
    src.id,
    '[' || coalesce((
      select string_agg(to_json(t.value)::text, ',' order by t.position)
      from jsonb_array_elements_text(src.tags::jsonb) with ordinality as t(value, position)
      where not pg_temp.is_pairing_tag(t.value)
    ), '') || ']' as tags,
    '[' || coalesce((
      select string_agg(to_json(p.value)::text, ',' order by p.position)
      from (
        select u.value, min(u.position) as position
        from (
          select e.value, e.position
          from jsonb_array_elements_text(src.pairings::jsonb) with ordinality as e(value, position)
          union all
          select t.value, 1000 + t.position
          from jsonb_array_elements_text(src.tags::jsonb) with ordinality as t(value, position)
          where pg_temp.is_pairing_tag(t.value)
        ) as u
        group by u.value
      ) as p
    ), '') || ']' as pairings
  from public.fics as src
  where exists (
    select 1
    from jsonb_array_elements_text(src.tags::jsonb) as t(value)
    where pg_temp.is_pairing_tag(t.value)
  )
) as rewritten
where target.id = rewritten.id;
