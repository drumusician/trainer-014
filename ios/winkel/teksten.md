# App Store: wat er ingevuld moet worden

Versie 1.0. Kopieer de blokken in App Store Connect. De taal is Nederlands.

## Naam

```
Blaadje
```

## Ondertitel (hooguit 30 tekens)

```
Wissels en speeltijd
```

## Promotietekst (hooguit 170 tekens)

Deze tekst kun je later aanpassen zonder nieuwe versie.

```
Houd langs de lijn je wissels en de speeltijd bij. Probeer vier wedstrijden met je jeugdteam; ouders volgen mee met één link.
```

## Beschrijving (hooguit 4000 tekens)

```
Het blaadje in je hand, maar dan op je telefoon. Blaadje houdt je opstelling, je wissels en de speeltijd bij terwijl jij coacht.

LANGS DE LIJN
• Wisselen in twee tikken: wie eruit gaat en wie erin komt
• Speeltijd rekent zichzelf uit, keeperminuten apart
• Van 11 tegen 11 tot 4 tegen 4, in helften of kwarten
• Een wisselplan dat je vooraf maakt
• De klok en de stand op je vergrendelscherm
• Werkt ook zonder bereik

NA DE WEDSTRIJD
• Een kort verslag voor de groepsapp
• Per speler de minuten, wedstrijden en doelpunten van het seizoen
• Presentie op de training

MET DE OUDERS
• Het programma met wie de limonade doet, vlagt en rijdt
• Ouders openen jouw link, op elke telefoon, en pakken zelf een taak
• Met de iPhone-app krijgen ze een melding bij de aftrap, een doelpunt, de rust en het einde

SAMEN
• Nodig een tweede trainer uit; jullie zien hetzelfde team

PROBEREN EN KOPEN
Probeer vier wedstrijden. Daarna koop je het teamseizoen: één aankoop voor het hele team, tot en met 31 juli. Het verlengt niet automatisch. Ouders volgen gratis mee.

Blaadje is gemaakt in Nederland, door een ouder-trainer.

Privacy: https://blaadje.app/privacy
```

## Trefwoorden (hooguit 100 tekens)

```
voetbal,trainer,coach,jeugd,opstelling,wisselschema,elftal,pupillen,wedstrijd,teamleider,sport
```

## Adressen en overig

| Veld | Waarde |
|---|---|
| Support-URL | `https://blaadje.app` |
| Marketing-URL | `https://blaadje.app` |
| Privacybeleid | `https://blaadje.app/privacy` |
| Categorie | Sport |
| Copyright | `2026 SMART Code B.V.` |
| Leeftijd | overal "nee" of "geen" invullen geeft 4+ |
| Prijs van de app | gratis |

## De aankoop

In App Store Connect: **Monetization → Subscriptions**, onderaan
**Non-Renewing Subscriptions → Manage**. Dus niet onder *In-App Purchases*: daar
staan alleen Consumable en Non-Consumable.

| Veld | Waarde |
|---|---|
| Type | Non-Renewing Subscription |
| Product-ID | `app.blaadje.ios.teamseizoen` |
| Prijs | € 9,99, Nederland als basisland |
| Weergavenaam | `Teamseizoen` |
| Omschrijving | `Je hele team, tot en met 31 juli.` |
| Schermafdruk voor de beoordeling | `schermen/koopblad.png` |

De aankoop is bij versie 1.0 meegestuurd via **Add for Review** (de Draft
Submission). Een aparte sectie op de versiepagina is er niet.

## App Privacy

Gegevens worden niet gebruikt om te volgen (tracking: nee). Alles is voor
**App Functionality**.

| Soort gegeven | Aan de persoon gekoppeld |
|---|---|
| Contact Info → Email Address | ja |
| User Content → Other User Content (namen van spelers, wedstrijden, taken) | ja |
| Identifiers → Device ID (adres voor meldingen) | nee |
| Purchases → Purchase History | ja (de aankoop hangt aan een team met een account) |

## Gegevens voor de beoordelaar (App Review Information)

Aanmelden nodig: **ja**.

| Veld | Waarde |
|---|---|
| Gebruikersnaam | `review@blaadje.app` |
| Wachtwoord | het cijferwachtwoord uit Supabase |

Het account en zijn team maak je zo: voeg in Supabase de gebruiker toe
(Authentication → Users → Add user, **Auto Confirm User** aan), met een
wachtwoord van **alleen cijfers**, want de app toont een cijfertoetsenbord. Draai
daarna `supabase/review.sql`.

Notitie:

```
Blaadje is a match day app for volunteer youth football coaches (Dutch).

SIGNING IN
Tap "Ik ben trainer", enter review@blaadje.app and tap "Stuur mij een code". No e-mail is sent for this address: type the password above in the code field and tap "Log in".

WHY COACHES SIGN IN
The app is account based: a team is stored online, shared between phones and between co-coaches, and parents follow that team live through a link. Parents do not need an account: on the first screen they can tap "Ik volg een team" and paste the link.

THE PURCHASE
Coaches can try four matches. After that a new match requires the "Teamseizoen" (non-renewing subscription, valid until 31 July, for the whole team). You can find it at any time under the "Meer" tab, section "Teamseizoen". "Herstel een aankoop" restores purchases.

PARENT FEATURES
Tab "Team", section "Ouders erbij": share the link. Opening it shows the schedule and tasks.

ACCOUNT DELETION
Tab "Meer" > "Account" > "Verwijder je account".
```

## Schermafdrukken

Sleep ze in de volgorde van de nummers.

| Vak in App Store Connect | Map | Formaat |
|---|---|---|
| iPhone with Dynamic Island (medium display) | `schermen/iphone/` | 1206 × 2622 |
| iPad 13" display | `schermen/ipad/` | 2064 × 2752 |

## Versie 1.1: wat is er nieuw

Maak in App Store Connect een nieuwe versie 1.1, kies de nieuwste build en
plak dit bij **What's New in This Version**.

```
• Tijdens de wedstrijd van formatie wisselen, in het menu ⋯ onder Formatie. Niemand gaat eraf; de speeltijd blijft kloppen.
• Per ongeluk het einde van een helft aangetikt? Met de terugknop draai je het terug, en de klok telt door alsof je niet had gedrukt.
```
