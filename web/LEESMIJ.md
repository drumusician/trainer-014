# De website van Blaadje

Drie pagina's op blaadje.app: de voorpagina, de privacyverklaring (`/privacy`)
en de pagina voor ouders (`/volg/?c=CODE`). De app zelf is de iPhone-app in
`ios/`. De trainers-webapp is in november 2026 weggehaald; hij staat in de
geschiedenis van git, tot en met commit `885558d`.

## Draaien

```
npm run dev        # http://localhost:5173
npm run controle   # opmaak, lint, typen, tests en de dekkingsdrempel
npm run build      # naar build/
```

## Waar wat staat

- `src/routes/+page.svelte` — de voorpagina
- `src/routes/privacy/` — de privacyverklaring; moet kloppen met
  `ios/Blaadje/Bron/PrivacyInfo.xcprivacy`
- `src/routes/volg/` — de pagina voor ouders
- `src/lib/volgen.ts` — wat die pagina aan de server vraagt
- `src/lib/text/nl.ts` — de teksten

Staat de app in de App Store, vul dan `appStoreUrl` in `src/lib/text/nl.ts` in.
De knop verschijnt dan op de voorpagina en op de pagina voor ouders.

## De pagina voor ouders

Zonder account: de code uit de link is de sleutel. De pagina gebruikt dezelfde
functies als de app (`supabase/volgen.sql` en `supabase/taken.sql`). Kiest een
ouder zijn kind, dan komt er in `volgers` een regel met een willekeurig nummer
uit die browser en `omgeving = 'web'`. Daar gaan geen meldingen heen.

## De service worker

`static/service-worker.js` ruimt de bestanden op die de oude webapp in de
browser bewaarde, en meldt zichzelf af. Laat hem staan: wie de webapp lang niet
opende, heeft hem later nog nodig.
