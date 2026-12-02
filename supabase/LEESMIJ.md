# Supabase voor Blaadje

Doel: op je laptop voorbereiden, langs de lijn op je telefoon gebruiken, en niets kwijtraken als een toestel sneuvelt.

## Wat er nu staat

`schema.sql` — vier tabellen en een handvol functies. Draai hem in de SQL editor
van je project; hij is te herhalen, dus bij een wijziging plak je hem er gewoon
opnieuw in.

- `teams` — naam en eigenaar. Meer niet.
- `team_toestand` — de hele app-toestand als één JSON-document, met een versienummer.
- `team_leden` — wie er bij een team kan, en met welke rol.
- `uitnodigingen` — wie er gevraagd is, op e-mailadres.
- `toestand_opslaan(team_id, data, verwachte_versie)` — opslaan met versiecontrole.
- `uitnodiging_aannemen()` — een uitnodiging op jouw adres omzetten in lidmaatschap.

Een team is van één iemand. Die eigenaar kan anderen uitnodigen op hun
e-mailadres; zij mogen daarna alles bijhouden, maar het team niet hernoemen,
verwijderen of er nog iemand bij zetten. Uitnodigen gaat bewust niet met een
deelbare code: een code die in een groepsapp rondslingert is een sleutel die je
niet meer terugkrijgt.

`is_lid()`, `is_eigenaar()` en `is_uitgenodigd()` zijn `security definer`. Dat
moet: een regel op `team_leden` die zelf `team_leden` bevraagt roept zichzelf aan,
en Postgres kapt dat af met een recursiefout.

## De regels bewijzen

```
./supabase/test/draai.sh
```

Draait de echte `schema.sql` op een verse Postgres en gaat na dat een trainer niet
bij het team van een ander kan — lezen niet, schrijven niet, en ook niet via een
uitnodiging die niet voor hem is. Dit draait in CI. De proef is met opzet zeven
keer gesloopt om te zien of hij bijt; alle zeven werden gevangen. Verander je iets
aan de regels, doe dat dan ook: maak de regel expres te ruim en kijk of de proef
omvalt.

Waarom één document en geen tabel per ding: de app bewaart nu al precies dit ene JSON-blok in de browser. Zo is synchroniseren letterlijk opsturen en terughalen. Zodra iemand anders dan de trainer moet meekijken (een assistent, of ouders die een verslag lezen), splitsen we het uit elkaar. Dat is dan een migratie van een uur, geen herbouw.

Het versienummer lost het enige echte probleem op: je zet zaterdagochtend een opstelling klaar op je laptop terwijl je telefoon nog de wedstrijd van vorige week heeft. Zonder versiecontrole wint wie het laatst opslaat en ben je stil je werk kwijt. Nu krijgt de app een foutmelding en kan hij vragen wat je wilt.

Uitrollen, terugrollen en gegevens terughalen staat in [UITROLLEN.md](../UITROLLEN.md).

## Instellen

1. Project aanmaken in de privé-org. Bij Security: **Data API aan**, **automatically expose new tables uit**, **automatic RLS aan**.
2. SQL editor → `schema.sql` erin → Run.
3. Authentication → Sign In / Providers → **Email** aanzetten.
4. Authentication → **Emails**: vervang de tekst van **Magic Link**, **Confirm signup** én **Invite user** door alleen een code. Alle drie, want Supabase kiest een ander sjabloon afhankelijk van wie er inlogt:

   - een adres dat Supabase al kent → **Magic Link**
   - een adres dat hij nog niet kent → **Confirm signup**
   - iemand die je via het dashboard uitnodigt → **Invite user**

   Alleen Magic Link aanpassen werkt prima zolang je in je eentje test, en gaat stuk op de eerste échte tweede trainer.

   **Geen link, alleen een code.** Een link opent de browser, en een app op je beginscherm staat daar los van: je logt dan in in Safari terwijl je zaterdag de app gebruikt. Een code typ je in de app zelf, en dan klopt het altijd. Daarom staat er in Blaadje ook nergens meer iets over een link.

   Plak in alle drie de sjablonen dit:

   ```html
   <h2>Inloggen bij Blaadje</h2>
   <p>Je code is:</p>
   <p style="font-size:28px;font-weight:700;letter-spacing:4px">{{ .Token }}</p>
   <p>Vul hem in op het scherm waar je hem hebt aangevraagd. De code is een uur geldig.</p>
   <p style="color:#667">Niet zelf aangevraagd? Dan kun je deze mail weggooien.</p>
   ```

   Let op: geen `{{ .ConfirmationURL }}` erin. Zolang die er staat is er een link, en dan gaat er vroeg of laat iemand op klikken.

   Hoe lang die code is stel je in bij Authentication → Sign In / Providers → Email → **Email OTP Length**. In Blaadje staat dat aantal nergens in een tekst: een zin die je moet naschrijven zodra je daar iets verandert, wordt vanzelf onwaar.

5. Project Settings → API Keys → tabje **Publishable and secret API keys** → de `sb_publishable_...` sleutel. Die staat samen met de project-URL boven in `app/index.html`. Allebei openbaar bedoeld; RLS doet het echte werk.

De inlogmail gaat via Resend (Authentication → SMTP Settings, afzender tjaco@blaadje.app). De gratis Resend heeft een daglimiet; zodra er veel trainers per dag nieuw inloggen, ga je naar een betaald plan. Supabase heeft daarnaast een eigen limiet per uur (Authentication → Rate Limits).

## Hoe de app het gebruikt

Instellen → Synchroniseren. Inloggen met e-mail en een code, één keer per toestel. Daarna twee knoppen: **Opsturen** en **Ophalen**.

Wat meegaat: selectie, formatie, standaardopstelling, trainingen, archief én de wedstrijd die nu loopt. Die laatste juist wel: hij bestaat nergens anders, en vier seconden na elke wissel staat hij op de server. Loopt een telefoon leeg, dan pakt een ander toestel hem op met alles erin.

Andersom gaat hij niet. Een wedstrijd die op dit toestel loopt wordt nooit overschreven door wat er op de server staat. De grens ligt bij de aftrap: daarvóór wint de server (je bent hooguit een klaargezette opstelling kwijt), daarná altijd dit toestel. Dat laatste omdat er tussen de tik op een wissel en het opsturen een gat zit — vier seconden, of twintig minuten zonder bereik — waarin die wissels hier staan en nergens anders.

Wie hem bijhoudt staat erbij; tikt er een tweede mee, dan waarschuwt het wedstrijdscherm en kun je hem met opzet overnemen.

In een back-up of een overzetcode zit de lopende wedstrijd níét. Die zijn om te bewaren en over te zetten, en een half gespeelde wedstrijd hoort daar niet bij.

Botst het, dan zegt de app dat er iets nieuwers op de server staat en doet hij niets. Je kiest dan zelf: ophalen, of met opzet dit toestel eroverheen sturen.

"Code maken / Code invoeren" blijft bestaan voor als je geen zin hebt in een account, of geen bereik hebt.


## Het model in tabellen

`model.sql` komt bovenop `schema.sql` en laat het blok met rust. Het is waar de
apps voor iOS en Android tegenaan gaan werken en waar de pagina voor ouders uit
leest. **Het staat nog niet op de echte database**: eerst de proef met het
synchroniseren, dan pas uitrollen.

| Tabel | Wat erin staat |
|---|---|
| `team_instellingen` | formatie, delen, minuten per deel, standaardopstelling |
| `spelers` | naam, linie, keept; wie weggaat krijgt `weg` en blijft staan |
| `wedstrijden` | datum, tegenstander, uitslag, status; klok, opstelling en wisselplan als JSON |
| `wedstrijd_spelers` | per speler per wedstrijd: was hij er, en hoe lang speelde hij |
| `gebeurtenissen` | aftrap, pauze, wissel, doelpunt; erbij en eraf, nooit wijzigen |
| `trainingen`, `training_spelers` | wie er was |
| `deellinks` | per kind een link voor de ouder, in te trekken |
| `bijdragen` | wat ouders betaalden, per kind of voor het team; alleen de server schrijft |

Vier afspraken, bovenin `model.sql` uitgelegd: één `id` per tabel die het
toestel zelf maakt, overal `team_id`, een verwijzing is altijd (id, team) samen,
en de app rekent de speeltijd uit terwijl de server alleen optelt.

Elk kind heeft een eigen link, die de trainer naar de ouder van dat kind
stuurt. Wie hem opent komt via één functie binnen, `ouderpagina(code)`, en ziet
alleen dat ene kind. Een ouder logt dus niet in, en we bewaren niets van hem.

- **Altijd:** de teamnaam, de voornaam van het kind, en hoe het met de bijdrage staat.
- **Met toegang:** de wedstrijden van dit seizoen (gespeeld en gepland) en de
  trainingen, met erbij of dit kind er was en hoe vaak het er een miste.
- **Nooit:** iets over een ander kind; speeltijd, ook niet van je eigen kind;
  notities, opstelling, wisselplan, wie er scoorde.

Toegang is er voor een kind waarvoor een euro betaald is, en voor iedereen
zodra het team rond is: tien euro bij elkaar dit seizoen, hoe dan ook. Wie voor
het team betaalt, betaalt wat er nog ontbreekt; er wordt nooit iets terugbetaald.
De prijzen staan op één plek, `prijs_kind_cent()` en `prijs_team_cent()`.

## Wat er nooit in mag

Namen van kinderen horen bij de trainer, niet in een openbare tabel. Alles hierboven staat achter RLS op `auth.uid()`. Zet dat nooit uit "om even te testen"; maak dan liever een tweede account aan.

## De meldingen: functie `meld`, in Supabase `swift-worker`

De code staat in `functions/meld/`. In Supabase draait hij onder de naam
**`swift-worker`** (weergavenaam `notify`): het dashboard gaf hem die naam bij het
aanmaken. Beide aanroepers wijzen daarom naar `/functions/v1/swift-worker`, en niet
naar `/meld`:

- de trigger `events` op `gebeurtenissen` (aftrap, doelpunt, rust, einde);
- de klok in `pg_cron` (taak 1, elke minuut, voor de herinneringen in `taken.sql`).

Allebei sturen ze het geheim mee in de header `x-meld-geheim`. Dat moet precies
gelijk zijn aan het secret `MELD_GEHEIM` van de functie. Het staat nu dus op drie
plekken (trigger, klok, secret). Wijzig je het, wijzig het dan overal; een
verkeerd geheim geeft 401 en meldingen blijven stil weg.

Zo controleer je het: Edge Functions → swift-worker → Logs. De klok moet elke
minuut 200 geven. Een 404 betekent een verkeerde naam in de URL, een 401 een
verkeerd geheim.

Bekende gaten, nog niet opgelost:
- Het geheim hoort op één plek te staan.
- Een aangemaakte functie via het dashboard heet willekeurig. Deploy je met de
  CLI (`supabase functions deploy meld`), dan krijg je een tweede functie `meld`
  naast `swift-worker`. Zet dan trigger en klok om en verwijder de oude.
