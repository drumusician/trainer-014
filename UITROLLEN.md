# Uitrollen, terugrollen, terughalen

Wat je moet weten als er iets live moet, of als er live iets mis is. Zaterdag om
half tien op een parkeerplaats is geen moment om dit uit te zoeken.

## Wat er live komt, en hoe

**De website:** alles op `main` gaat naar Netlify. De build draait eerst opmaak,
lint, typen en tests, en pas daarna `vite build` (zie `netlify.toml`). Valt er
iets om, dan is er geen deploy. Lokaal draai je hetzelfde met `npm run controle`
in `web/`.

**De app:** `ios/Blaadje/test.sh`, daarna `ios/Blaadje/testflight.sh`.

**Volgorde:** verandert de database, draai dan eerst de SQL en rol daarna pas de
website en de app uit.

## Terugrollen

Website: in Netlify → Deploys → een oudere deploy → **Publish deploy**.
App: een versie die bij mensen staat, haal je niet terug. Herstel de fout en
stuur een nieuwe build.

## De database

De bestanden in `supabase/` (`schema.sql`, `model.sql`, `abonnement.sql`,
`volgen.sql`, `taken.sql`, `account.sql`, in die volgorde) zijn te herhalen.
`supabase/schema.sql` is de basis: alles staat
achter `if not exists` of `or replace`. Bij een wijziging plak je hem opnieuw in
de SQL editor van Supabase en draai je hem. Er is geen migratiegereedschap en dat
is voorlopig ook niet nodig.

Wat je wél moet weten:

- **Een `drop` of een `alter` die gegevens weggooit staat er niet in, en dat moet
  zo blijven.** Moet een kolom weg, doe dat met de hand en pas nadat je een
  export hebt.
- **De regels zijn het gevoeligste deel.** `supabase/test/draai.sh` draait de
  echte `schema.sql` op een verse Postgres en bewijst dat een trainer niet bij het
  team van een ander kan. Die proef draait in CI. Verander je iets aan de regels,
  dan hoort daar een controle bij die omvalt als je het weer weghaalt.
- Terugrollen van de database is opnieuw een oudere `schema.sql` draaien. Dat
  herstelt regels en functies, geen gegevens.

## Gegevens terughalen

Wat de app bewaart staat op de telefoon en, met een account, in de tabellen in
Supabase. In de app download je alles in één bestand bij **Meer → Je gegevens
downloaden**.

## Als het misgaat terwijl er gevoetbald wordt

De wedstrijddag werkt zonder bereik en zonder server. Rol niets terug tijdens de
wedstrijd; kijk er na afloop naar.
