-- Blaadje 1.2 — eigen doelpunt en invaller van een ander team
--
-- Draai dit in de Supabase SQL-editor vóór je 1.2 uitbrengt. Het kan geen kwaad
-- voor de huidige apps: het zijn alleen extra kolommen met een standaardwaarde,
-- en versie 1.0 en 1.1 negeren ze. Te herhalen.

-- Een doelpunt dat de tegenstander in zijn eigen doel maakte. Het telt voor jou,
-- zonder maker. Oudere apps zien er een doelpunt zonder maker in ("weet ik niet").
alter table public.gebeurtenissen
  add column if not exists eigen boolean not null default false;

-- Een speler die maar even meedoet, van een ander team. Na de wedstrijd gaat hij
-- uit je selectie; in die wedstrijd blijft hij staan.
alter table public.spelers
  add column if not exists gast boolean not null default false;
