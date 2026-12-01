-- Blaadje — testaankopen van een team weghalen
--
-- Een aankoop via TestFlight is een Sandbox-aankoop: gratis, maar de server legt
-- hem vast en het team staat dan aan tot 31 juli. Zo haal je hem weg om daarna
-- met de echte app te testen. Alleen regels met omgeving Sandbox of Xcode;
-- echte aankopen (Production) blijven staan.
--
-- Eerst kijken wat erin staat:
select a.id, t.naam, a.omgeving, a.verloopt, a.ingetrokken
from public.team_abonnementen a
join public.teams t on t.id = a.team_id
order by a.bijgewerkt desc;

-- Dan weghalen (haal de streepjes weg bij de regels hieronder):
-- delete from public.team_abonnementen
-- where omgeving in ('Sandbox', 'Xcode', 'LocalTesting');
