-- Blaadje — drie trigger-functies niet via de API aanbieden
--
-- Het zijn trigger-functies; ze horen alleen door de database zelf te worden
-- aangeroepen. Supabase biedt elke functie in `public` standaard ook aan als
-- /rest/v1/rpc/<naam>, voor anon en ingelogde gebruikers. Met deze regels niet
-- meer. De triggers blijven gewoon afgaan: het recht om uit te voeren wordt
-- alleen gecontroleerd bij het aanmaken van de trigger, niet als hij afgaat.
--
-- Te herhalen. Draai daarna de controle onderaan: er mag niets terugkomen.

revoke execute on function public.eigenaar_wordt_lid()  from public, anon, authenticated;
revoke execute on function public.tel_proefwedstrijd()  from public, anon, authenticated;
revoke execute on function public.rls_auto_enable()     from public, anon, authenticated;

-- Controle: welke van de drie kan een gebruiker nog uitvoeren? Leeg is goed.
select p.proname, r
from pg_proc p
cross join unnest(array['anon', 'authenticated']) as r
where p.pronamespace = 'public'::regnamespace
  and p.proname in ('eigenaar_wordt_lid', 'tel_proefwedstrijd', 'rls_auto_enable')
  and has_function_privilege(r, p.oid, 'execute');
