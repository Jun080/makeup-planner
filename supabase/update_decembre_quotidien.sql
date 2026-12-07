-- Décembre 2026, à partir du lundi 7 : un tuto par jour, les photos le lendemain.
--   J  : tuto de la case J
--   J+1: photos de la case J
-- À coller dans Supabase > SQL Editor > Run, APRÈS seed_decembre_glisten.sql.
--
-- Le relancer ne crée pas de doublon.
--
-- Ce que fait le script :
--   · cases 2, 3 et 4 : ajoute leur tuto, déjà publié le jour de la case
--   · tuto case 6 : daté du 6 (posté le 6)
--   · cases 7 à 24 : tuto le jour de la case, posté le jour même (créé s'il n'existait pas)
--   · cases 6 à 24 : un post photos le lendemain (photos case 24 le 25)
--   · supprime les looks express (11 et 18) et les carrousels (13 et 20) pas encore publiés
--   · garde le final du 27
-- Ce qui est déjà publié n'est pas modifié.

do $$
declare
  uid       uuid := (select id from auth.users order by created_at limit 1);
  serie     text := 'Calendrier wet liner Glisten';
  questions text[] := array[
    'Tu aurais fait quoi avec cette couleur ?',
    'Tu le porterais, toi ?',
    'Tu la gardes ou tu la donnes ?',
    'Note ce look sur 10'];
  m         record;
  n         int;
  day       date;
  wd        int;
  note      text;
  removed   int;
begin
  if uid is null then
    raise exception 'Aucun utilisateur trouvé';
  end if;
  if not exists (select 1 from public.makeups where user_id = uid and title = serie || ' · case 7') then
    raise exception 'Lance d''abord seed_decembre_glisten.sql (version « une case par jour »)';
  end if;

  -- Tutos des cases 2, 3 et 4 : déjà postés, le jour de leur case
  for n in 2..4 loop
    select * into m from public.makeups where user_id = uid and title = serie || ' · case ' || n;
    if not found then
      raise notice 'Case % introuvable : ignorée', n;
      continue;
    end if;
    if exists (select 1 from public.publications where makeup_id = m.id and kind = 'tuto') then
      update public.publications set date = date '2026-11-30' + n, status = 'publie'
      where makeup_id = m.id and kind = 'tuto';
    else
      insert into public.publications (user_id, makeup_id, kind, date, status)
      values (uid, m.id, 'tuto', date '2026-11-30' + n, 'publie');
    end if;
  end loop;

  -- Tuto de la case 6 : posté le 6
  update public.publications p set date = date '2026-12-06'
  from public.makeups mk
  where mk.id = p.makeup_id and mk.user_id = uid and mk.title = serie || ' · case 6'
    and p.kind = 'tuto' and p.status <> 'publie';

  for n in 6..24 loop
    select * into m from public.makeups where user_id = uid and title = serie || ' · case ' || n;
    if not found then
      raise notice 'Case % introuvable : ignorée', n;
      continue;
    end if;
    day := date '2026-11-30' + n;
    wd := extract(isodow from day); -- 1 = lundi

    -- Tuto le jour de la case (à partir de la case 7)
    if n >= 7 then
      if exists (select 1 from public.publications where makeup_id = m.id and kind = 'tuto') then
        update public.publications set date = day
        where makeup_id = m.id and kind = 'tuto' and status <> 'publie';
      else
        insert into public.publications (user_id, makeup_id, kind, date, status)
        values (uid, m.id, 'tuto', day, 'a_faire');
      end if;

      note := 'Le matin : ouvre la case, fais le look en le filmant pour le tuto, et prends les photos du résultat. '
           || 'Tuto posté aujourd’hui, photos demain. ';
      if wd in (1, 3, 5) then
        note := note || 'Sport ce soir : monte le tuto à midi ou programme-le avant de partir. ';
      end if;
      if n = 24 then
        note := note || 'Dernière case ! Les photos sortent le 25, le final le 27. ';
      end if;
      note := note || 'Garde un clip de 3-5 s du résultat pour le final du 27.';

      update public.makeups
      set notes = note,
          hook = coalesce(hook, 'Calendrier de l’avent wet liner · case ' || n || ' 🎁'),
          question = coalesce(question, questions[(n - 1) % 4 + 1])
      where id = m.id;
    end if;

    -- Photos le lendemain
    if not exists (select 1 from public.publications where makeup_id = m.id and kind = 'photo') then
      insert into public.publications (user_id, makeup_id, kind, date, status)
      values (uid, m.id, 'photo', day + 1, 'a_faire');
    end if;

    -- Date limite : les photos de la case 24 sortent le 25
    update public.makeups set deadline = date '2026-12-25' where id = m.id;
  end loop;

  -- Looks express et carrousels des semaines 2 et 3 : remplacés par les photos quotidiennes
  delete from public.publications
  where user_id = uid and kind = 'recap' and status <> 'publie'
    and title in (
      serie || ' · looks express (assemblage) · cases 7, 9, 10',
      serie || ' · carrousel cases 7 à 13 · tu préfères lequel ?',
      serie || ' · looks express (assemblage) · cases 14, 16, 17',
      serie || ' · carrousel cases 14 à 20 · tu préfères lequel ?');
  get diagnostics removed = row_count;

  raise notice 'Décembre mis à jour : tutos des cases 7 à 24, photos des cases 6 à 24, % post(s) groupé(s) supprimé(s), final du 27 gardé', removed;
end $$;
