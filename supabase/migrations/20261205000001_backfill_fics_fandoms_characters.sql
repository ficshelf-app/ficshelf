-- One-off: move fandoms and characters out of fics.tags, and drop site built-ins.
-- AO3 fandoms and characters come from curated lists, and an "A & B" tag between two
-- known characters is a relationship, so it moves to pairings. Anything unrecognised stays a tag.
-- FFN keeps genres as tags. Its old tags put the fandom first, so any tag that leads some FFN
-- fic and is not a genre or a character ("Harry P.") is a fandom; the rest are characters.
-- SIYE gets its implied fandom and pairing. AO3 ratings, warnings and categories and
-- Wattpad's Mature flag are dropped.
-- Rewritten rows get a fresh modified_at so clients pick them up on the next sync.

create function pg_temp.host(source text) returns text
language sql immutable as $$
  select substring(source from '^https?://(?:www\.|m\.)?([^/:?#]+)')
$$;

create function pg_temp.ao3_characters() returns text[]
language sql immutable as $$
  select array[
      'Aberforth Dumbledore', 'Adrian Pucey', 'Alastor "Mad-Eye" Moody', 'Albus Dumbledore',
      'Albus Severus Potter', 'Alecto Carrow', 'Alexandra Quick (character)', 'Alexandra Quick - Character',
      'Alexandra Quick (Inverarity)', 'Alice Longbottom', 'Alicia Spinnet', 'Amelia Bones',
      'Amos Diggory', 'Amycus Carrow', 'Andromeda Black', 'Andromeda Black Tonks',
      'Angelina Johnson', 'Anthony Goldstein', 'Antonin Dolohov', 'Apolline Delacour',
      'Argus Filch', 'Ariana Dumbledore', 'Arthur Weasley', 'Astoria Greengrass',
      'Augusta Longbottom', 'Augustus Rookwood', 'Aurora Sinistra', 'Auror Characters (Harry Potter)',
      'Avengers Team (MCU)', 'Avery Jr. | Severus Snape''s Schoolmate', 'Bartemius Crouch Jr.', 'Barty Crouch Jr.',
      'Basilisk (Harry Potter)', 'Bathsheda Babbling', 'Bellatrix Black Lestrange', 'Bill Weasley',
      'Blaise Zabini', 'Blaise Zabini''s Mother', 'Bruce Banner', 'Caradoc Dearborn',
      'Cassius Warrington', 'Cedric Diggory', 'Charlie Weasley', 'Charlus Potter',
      'Cho Chang', 'Claudius Warrington', 'Clint Barton', 'Colin Creevey',
      'Corban Yaxley', 'Cornelius Fudge', 'Crookshanks (Harry Potter)', 'Daphne Greengrass',
      'Dean Thomas', 'Death Eater Characters', 'Death (Harry Potter)', 'Dedalus Diggle',
      'Demelza Robins', 'Dirk Cresswell', 'Dobby (Harry Potter)', 'Dolores Umbridge',
      'Dorcas Meadowes', 'Dorea Black Potter', 'Draco Malfoy', 'Dudley Dursley',
      'Dudley Dursley''s Children', 'Dudley Dursley''s Wife', 'Dursley Family (Harry Potter)', 'Edward Cullen',
      'Eileen Prince', 'Eloise Midgen', 'Elphias Doge', 'Ernie Macmillan',
      'Euphemia Potter', 'Fabian Prewett', 'Fenrir Greyback', 'Filius Flitwick',
      'Firenze (Harry Potter)', 'Fleamont Potter', 'Fleur Delacour', 'Fleur Delacour''s Father',
      'Flora Carrow', 'Frank Longbottom', 'Fred Weasley', 'Fred Weasley II',
      'Gabrielle Delacour', 'Gawain Robards', 'Gellert Grindelwald', 'George Weasley',
      'Gideon Prewett', 'Gideon Prewett (Harry Potter)', 'Gilderoy Lockhart', 'Ginny Potter',
      'Ginny Weasley', 'Goblins (Harry Potter)', 'Gregory Goyle', 'Griphook the Goblin (Harry Potter)',
      'Guinevere Weasley (OC)', 'Gwenog Jones', 'Hades (Percy Jackson)', 'Hadrian Evans',
      'Hagrid', 'Hannah Abbott', 'Harry Potter', 'Harry Potter Characters',
      'Hecate (Percy Jackson)', 'Hedwig', 'Hedwig (Harry Potter)', 'Heidi Macavoy',
      'Helena Ravenclaw', 'Hermione Granger', 'Hermione Granger''s Father', 'Hermione Granger''s Mother',
      'Hermione Granger''s Parents', 'Hestia Carrow', 'Hogwarts Staff', 'Hogwarts Students',
      'Horace Slughorn', 'Ignatius Prewett', 'Jack Sloper', 'James Potter',
      'James Sirius Potter', 'John Dawlish', 'John Major', 'Justin Finch-Fletchley',
      'Kate Lethbridge-Stewart', 'Katie Bell', 'Kevin Entwhistle', 'Kingsley Shacklebolt',
      'Kreacher (Harry Potter)', 'Lavender Brown', 'Lee Jordan', 'Lily Evans Potter',
      'Lily Luna Potter', 'Loki (Marvel)', 'Lucian Bole', 'Lucius Malfoy',
      'Luna Lovegood', 'Madame Rosmerta', 'Mafalda Hopkirk', 'Marauders (Harry Potter)',
      'Marcus Flint', 'Marietta Edgecombe', 'Marlene McKinnon', 'Mary Macdonald',
      'Mary Macdonald (Harry Potter)', 'Mavis the House-Elf', 'Maxine O''Flaherty', 'Megan Jones',
      'Michael Corner', 'Miles Bletchley', 'Millicent Bulstrode', 'Minerva McGonagall',
      'Ministry of Magic Employees (Harry Potter)', 'Minor Characters', 'Molly Weasley', 'Mrs Zabini (Harry Potter)',
      'Mulciber Jr. | Severus Snape''s Schoolmate', 'Mundungus Fletcher', 'Nagini (Harry Potter)', 'Narcissa Black Malfoy',
      'Natasha Romanov', 'Neville Longbottom', 'Newt Scamander', 'Nick Fury',
      'Nymphadora Tonks', 'Oliver Rivers', 'Oliver Wood', 'Order of the Phoenix (Harry Potter)',
      'Original Character', 'Original Character(s)', 'Original Characters', 'Original Child Character(s)',
      'Original Female Character(s)', 'Original Longbottom Characters (Harry Potter)', 'Original Male Character(s)', 'Original Muggle Character(s)',
      'Original Potter Family Characters (Harry Potter)', 'Orion Black', 'Padma Patil', 'Pandora Lovegood',
      'Pansy Parkinson', 'Pansy Parkinson''s Father', 'Parvati Patil', 'Percy Weasley',
      'Peregrine Derrick', 'Persephone (Percy Jackson)', 'Peter Pettigrew', 'Petunia Dursley',
      'Petunia Evans Dursley', 'Pomona Sprout', 'Poppy Pomfrey', 'Proudfoot (Harry Potter)',
      'Quirinus Quirrell', 'Rabastan Lestrange', 'Ragnok (Harry Potter)', 'Regulus Black',
      'Remus Lupin', 'Rita Skeeter', 'Rodolphus Lestrange', 'Roger Davies',
      'Rolanda Hooch', 'Romilda Vane', 'Ronald Weasley', 'Ron Weasley',
      'Roxanne Weasley', 'Rubeus Hagrid', 'Rufus Scrimgeour', 'Sally-Anne Perks',
      'Saul Croaker', 'Savage (Harry Potter)', 'Scorpius Malfoy', 'Seamus Finnigan',
      'Septima Vector', 'Severus Snape', 'Sirius Black', 'Steve Rogers',
      'Susan Bones', 'Sybill Trelawney', 'Teddy Lupin', 'Ted Tonks',
      'Ted Tonks'' Father', 'Tegan Robins', 'Terence Higgs', 'Terrence Blake',
      'Thanos (Marvel)', 'The Contessa Zabini', 'The Dursleys', 'Theodore Nott',
      'Thor (Marvel)', 'Tom Riddle', 'Tom Riddle | Voldemort', 'Tony Blair',
      'Tony Stark', 'Tracey Davis', 'Tracey Davis (Harry Potter)', 'Tracy Davis',
      'Trent Bailey (OC)', 'Various Characters', 'Vernon Dursley', 'Vicky Frobisher',
      'Victoire Weasley', 'Viktor Krum', 'Vincent Crabbe', 'Voldemort',
      'Voldemort (Harry Potter)', 'Walburga Black', 'Weasley Family (Harry Potter)',
      'Background & Cameo Characters', 'Benjy Fenwick', 'Evan Rosier', 'Lily Evans',
      'Mulciber Sr. (Harry Potter)', 'Rose Weasley', 'Zacharias Smith',
      'Akaashi Keiji', 'Bokuto Koutarou', 'Hinata Shouyou', 'Iwaizumi Hajime', 'Kageyama Tobio',
      'Kuroo Tetsurou', 'Miya Atsumu', 'Miya Osamu', 'Oikawa Tooru', 'Suna Rintarou',
      'Hatake Kakashi', 'Uchiha Itachi', 'Uchiha Sasuke', 'Umino Iruka', 'Uzumaki Naruto',
      'Jeon Jungkook', 'Jung Hoseok | J-Hope', 'Kim Namjoon | RM', 'Kim Seokjin | Jin',
      'Kim Taehyung | V', 'Min Yoongi | Suga', 'Park Jimin (BTS)',
      'Hwang Hyunjin', 'Kim Mingyu (SEVENTEEN)', 'Ilya Rozanov', 'Shane Hollander',
      'Andrew Minyard', 'Neil Josten'
  ]
$$;

-- One tag can become several values; seq keeps them in their original order.
create function pg_temp.retag(host text, origin text, tag text, ffn_fandom boolean)
returns table (kind text, value text, seq int)
language plpgsql immutable as $$
declare
  part text;
begin
  kind := origin;
  value := tag;
  seq := 0;

  if origin in ('fandoms', 'characters') then
    return next;

  elsif host = 'archiveofourown.org' and origin = 'tags' then
    if tag = any (array[
      'General Audiences', 'Teen And Up Audiences', 'Mature', 'Explicit', 'Not Rated',
      'Creator Chose Not To Use Archive Warnings', 'No Archive Warnings Apply',
      'Graphic Depictions Of Violence', 'Major Character Death', 'Rape/Non-Con',
      'Underage Sex', 'Underage', 'F/F', 'F/M', 'Gen', 'M/M', 'Multi', 'Other'
    ]) then
      return;
    elsif tag = any (array[
      'Harry Potter - J. K. Rowling', 'Harry Potter - Fandom', 'Fairy Tales and Related Fandoms',
      'Percy Jackson and the Olympians & Related Fandoms - All Media Types',
      'Marvel Cinematic Universe', 'Fantastic Beasts and Where to Find Them (Movies)',
      'The Avengers (Marvel Movies)', 'Doctor Who', 'Haikyuu!!', 'Naruto (Anime & Manga)',
      'Men''s Football RPF', 'All the Young Dudes - Fandom', '방탄소년단 | Bangtan Boys | BTS',
      'Heated Rivalry (TV)', 'Arcane: League of Legends (Cartoon 2021)'
    ]) then
      kind := 'fandoms';
    elsif tag = any (pg_temp.ao3_characters()) then
      kind := 'characters';
    elsif tag like '% & %' and string_to_array(tag, ' & ') <@ pg_temp.ao3_characters() then
      kind := 'pairings';
    end if;
    return next;

  elsif host = 'fanfiction.net' and origin = 'tags' then
    if tag in ('Rated: Fiction T', 'English', 'Chapters: 25') then
      return;
    elsif tag in ('Hurt', 'Comfort', 'Hurt-Comfort') then
      value := 'Hurt/Comfort';
      return next;
    elsif tag = 'Humor/Adventure' then
      return query values ('tags', 'Humor', 0), ('tags', 'Adventure', 1);
    elsif tag = any (array[
      'General', 'Romance', 'Humor', 'Drama', 'Poetry', 'Adventure', 'Mystery', 'Horror',
      'Parody', 'Angst', 'Supernatural', 'Suspense', 'Sci-Fi', 'Fantasy', 'Spiritual',
      'Tragedy', 'Western', 'Crime', 'Family', 'Hurt/Comfort', 'Friendship'
    ]) or tag !~ '^[A-Z]' then
      return next;
    elsif ffn_fandom then
      kind := 'fandoms';
      return next;
    else
      kind := 'characters';
      foreach part in array case tag
        when 'N. Tonks Andromeda T.' then array['N. Tonks', 'Andromeda T.']
        when 'Ginny W. G. Marchbanks' then array['Ginny W.', 'G. Marchbanks']
        when 'Ginny W. George W.' then array['Ginny W.', 'George W.']
        when 'Daphne G. Astoria G.' then array['Daphne G.', 'Astoria G.']
        else array[tag]
      end loop
        value := part;
        return next;
        seq := seq + 1;
      end loop;
    end if;

  elsif host = 'siye.co.uk' then
    if tag in ('Harry/Ginny', 'Ginny/Harry') or (origin = 'tags' and tag = 'Harry Potter') then
      return;
    elsif tag ~ '(^|, )Harry/Ginny(,|$)' then
      foreach part in array string_to_array(tag, ', ') loop
        continue when part = 'Harry/Ginny';
        kind := case when part like '%/%' then 'pairings' else 'characters' end;
        value := part;
        return next;
        seq := seq + 1;
      end loop;
    else
      return next;
    end if;

  elsif not (host = 'wattpad.com' and origin = 'tags' and tag = 'Mature') then
    return next;
  end if;
end
$$;

with ffn_fandoms as (
  select distinct t.value
  from public.fics as f
  cross join lateral jsonb_array_elements_text(f.tags::jsonb) with ordinality as t(value, position)
  where pg_temp.host(f.source) = 'fanfiction.net'
    and t.position = 1
    and t.value !~ '(^| )[A-Z]\.( |$)'
    and t.value <> 'Luna Lovegood'
),
elements as (
  select
    f.id,
    pg_temp.host(f.source) as host,
    e.origin,
    e.value,
    e.position,
    e.value in (select value from ffn_fandoms) as ffn_fandom
  from public.fics as f
  cross join lateral (
    select 'fandoms', 'Harry Potter', 0::bigint where pg_temp.host(f.source) = 'siye.co.uk'
    union all
    select 'pairings', 'Harry Potter/Ginny Weasley', 0 where pg_temp.host(f.source) = 'siye.co.uk'
    union all
    select 'fandoms', t.value, 1000 + t.position
    from jsonb_array_elements_text(f.fandoms::jsonb) with ordinality as t(value, position)
    union all
    select 'characters', t.value, 2000 + t.position
    from jsonb_array_elements_text(f.characters::jsonb) with ordinality as t(value, position)
    union all
    select 'pairings', t.value, 3000 + t.position
    from jsonb_array_elements_text(f.pairings::jsonb) with ordinality as t(value, position)
    union all
    select 'tags', t.value, 4000 + t.position
    from jsonb_array_elements_text(f.tags::jsonb) with ordinality as t(value, position)
  ) as e(origin, value, position)
  where pg_temp.host(f.source) in ('archiveofourown.org', 'fanfiction.net', 'siye.co.uk', 'wattpad.com')
),
retagged as (
  select e.id, r.kind, r.value, min(e.position * 100 + r.seq) as position
  from elements as e
  cross join lateral pg_temp.retag(e.host, e.origin, e.value, e.ffn_fandom) as r
  group by e.id, r.kind, r.value
),
lists as (
  select id, kind, '[' || string_agg(to_json(value)::text, ',' order by position) || ']' as list
  from retagged
  group by id, kind
),
rewritten as (
  select
    e.id,
    coalesce(max(l.list) filter (where l.kind = 'tags'), '[]') as tags,
    coalesce(max(l.list) filter (where l.kind = 'pairings'), '[]') as pairings,
    coalesce(max(l.list) filter (where l.kind = 'fandoms'), '[]') as fandoms,
    coalesce(max(l.list) filter (where l.kind = 'characters'), '[]') as characters
  from (select distinct id from elements) as e
  left join lists as l on l.id = e.id
  group by e.id
)
update public.fics as target
set tags = rewritten.tags,
    pairings = rewritten.pairings,
    fandoms = rewritten.fandoms,
    characters = rewritten.characters,
    modified_at = now()
from rewritten
where target.id = rewritten.id
  and (target.tags::jsonb, target.pairings::jsonb, target.fandoms::jsonb, target.characters::jsonb)
    is distinct from
    (rewritten.tags::jsonb, rewritten.pairings::jsonb, rewritten.fandoms::jsonb, rewritten.characters::jsonb);
