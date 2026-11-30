-- Het team voor de beoordelaar van Apple: spelers, een wedstrijd in het
-- programma en een open taak, zodat er na het inloggen iets te zien is.
--
-- Maak eerst in Supabase de gebruiker review@blaadje.app aan (Authentication →
-- Users → Add user, met Auto Confirm User). Draai dit daarna. Te herhalen: de
-- wedstrijd schuift dan weer naar volgende week.

do $$
declare
  v_wie       uuid := (select id from auth.users where lower(email) = 'review@blaadje.app');
  v_team      uuid := 'a99e0000-0000-4000-8000-000000000001';
  v_wedstrijd uuid := 'a99e0000-0000-4000-8000-000000000002';
  v_speler    record;
begin
  if v_wie is null then
    raise exception 'Maak eerst de gebruiker review@blaadje.app aan (Authentication, Users, Add user).';
  end if;

  insert into public.teams (id, naam, eigenaar) values (v_team, 'JO14-1', v_wie)
  on conflict (id) do update set eigenaar = excluded.eigenaar;

  insert into public.team_instellingen (id, formatie, delen, minuten_per_deel) values (v_team, '4-3-3', 2, 35)
  on conflict (id) do nothing;

  -- Verzonnen namen.
  for v_speler in
    select * from (values
      (1, 'Sem', '', true), (2, 'Noah', 'V', false), (3, 'Luuk', 'V', false), (4, 'Finn', 'V', false),
      (5, 'Bram', 'V', false), (6, 'Daan', 'M', false), (7, 'Jesse', 'M', false), (8, 'Milan', 'M', false),
      (9, 'Ruben', 'A', false), (10, 'Thijs', 'A', false), (11, 'Lars', 'A', false), (12, 'Stijn', 'A', false),
      (13, 'Tim', 'M', false), (14, 'Joep', 'V', true)
    ) as s (nr, naam, linie, keept)
  loop
    insert into public.spelers (id, team_id, naam, linie, keept, gemaakt)
    values (('a99e0000-0000-4000-8000-0000000001' || lpad(v_speler.nr::text, 2, '0'))::uuid, v_team,
            v_speler.naam, v_speler.linie, v_speler.keept, now() + v_speler.nr * interval '1 millisecond')
    on conflict (id) do nothing;
  end loop;

  insert into public.wedstrijden (id, team_id, datum, aanvang, tegenstander, thuis, status, formatie, delen, minuten_per_deel)
  values (v_wedstrijd, v_team, current_date + 7, '10:30', 'Sparta', true, 'gepland', '4-3-3', 2, 35)
  on conflict (id) do update set datum = excluded.datum, status = 'gepland';

  insert into public.taken (id, team_id, wedstrijd_id, soort)
  values ('a99e0000-0000-4000-8000-000000000003', v_team, v_wedstrijd, 'limonade')
  on conflict (id) do nothing;
end $$;

select 'Klaar: ' || count(*) || ' spelers in het team voor de beoordelaar' as uitslag
  from public.spelers where team_id = 'a99e0000-0000-4000-8000-000000000001';
