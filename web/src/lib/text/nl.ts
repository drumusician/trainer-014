/**
 * Alle tekst van de website, op één plek: de voorpagina, de pagina voor ouders
 * en de pagina die niet bestaat. De privacyverklaring staat in zijn eigen pagina.
 *
 * De sleutels zijn Engels omdat de code dat is. De waarden zijn Nederlands
 * omdat het product dat is. Zinnen met iets variabels erin zijn functies, zodat
 * de hele zin bij elkaar blijft staan.
 */

/** De voorpagina. */
const landing = {
	/* Ook in app.html, want een link die je in een groepsapp plakt moet meteen een
	   titel hebben. Twee plekken, dus bij een wijziging allebei aanpassen. */
	pageTitle: 'Blaadje — wedstrijdapp voor jeugdtrainers',
	pageDescription:
		'Je opstelling, je wissels en de speeltijd, bijgehouden terwijl je coacht. Werkt zonder bereik en zonder account, gewoon op je iPhone.',

	heroLine1: 'Het blaadje in je hand,',
	heroLine2: 'maar dan op je telefoon',
	heroLead:
		'Blaadje houdt je opstelling, je wissels en de speeltijd bij terwijl jij coacht. Een wissel kost twee tikken, en na afloop weet je precies wie hoe lang heeft gespeeld.',
	heroSmall: 'Voor iPhone · geen account nodig · werkt zonder bereik',

	shotMatchAlt:
		'Het wedstrijdscherm tijdens de eerste helft: de opstelling op het veld met de minuten onder elke naam, en de bank ernaast',
	shotPlayersAlt: 'Het seizoensoverzicht met per speler de minuten, de wedstrijden en de doelpunten',
	shotPlayersCaption:
		'Na een paar weken staat het in één lijst: per speler de minuten, de wedstrijden en de doelpunten. Minuten in het doel staan er apart bij.',

	blocks: {
		substitutions: {
			heading: 'Wisselen in twee tikken',
			body: 'Tik wie eruit gaat, tik wie erin komt. De bank staat naast het veld, in dezelfde volgorde als de linies, en bovenaan staat wie tot nu toe het minst heeft gespeeld. Twee spelers van plek laten ruilen kan ook, zonder dat er iemand van de bank hoeft te komen.'
		},
		playingTime: {
			heading: 'Speeltijd zonder invoeren',
			body: 'De minuten volgen uit je wissels, dus je hoeft niets bij te houden. Onder elke naam op het veld staat de speeltijd tot nu toe. Minuten in het doel tellen apart, want een helft keepen is geen halve wedstrijd voetballen.'
		},
		parts: {
			heading: 'Helften of kwarten',
			body: 'Van 11 tegen 11 tot 4 tegen 4, in twee helften of in vier kwarten. Het aantal spelers ligt nergens vast, dus bij de kleinsten werkt het net zo goed als bij de grote elftallen.'
		},
		attendance: {
			heading: 'Presentie op de training',
			body: 'Aanwezig, afgemeld of niet gekomen: één tik per speler. Wie de laatste keren weinig kwam, zie je terug op het moment dat je je opstelling maakt. De app zet het er alleen bij; wat je ermee doet is aan jou.'
		},
		report: {
			heading: 'Een verslagje voor de groepsapp',
			body: 'Na afloop ligt er een kant-en-klaar bericht: de uitslag, wie er scoorden, en de paar regels die je er zelf bij schrijft. De wissels blijven eruit, want daar hoeven de ouders niets van te vinden.'
		},
		touchline: {
			heading: 'Langs de lijn, niet achter een bureau',
			body: 'Het scherm blijft aan zolang de klok loopt, je hoeft nergens te scrollen, en zonder bereik gaat alles gewoon door. Wat je invult blijft op je eigen telefoon staan.'
		}
	},

	privacyHeading: 'Waar je gegevens blijven',
	privacy1:
		'Alles staat op je eigen toestel. Inloggen hoeft niet, en zolang jij dat niet wilt gaat er niets naar een server. Neem je wel een account, dan gaan je gegevens over een beveiligde verbinding en bepaal jij wie erbij kan.',
	privacyShare:
		'Deel je je team met een tweede trainer, dan ziet hij alles wat jij ziet: de spelers, de trainingen en het archief. Jullie zien ook elkaars e-mailadres, zodat iedereen kan nagaan wie er bij de gegevens van die kinderen kan. Uitnodigen gaat op adres en niet met een deelbare code, en je kunt iemand er ook weer uit halen.',
	privacy2:
		'Namen van kinderen zijn geen bijzaak. Daarom bewaart Blaadje alleen wat het echt nodig heeft: een voornaam, een linie, en de minuten die uit je wissels volgen. Geen beoordelingen, geen dossier.',
	privacy3: {
		bold: 'Daar zit ook een keerzijde aan.',
		after:
			'Staat je seizoen alleen op je telefoon, dan is het weg zodra die telefoon weg is: gestolen of in het water. Neem een account, dan staat je team ook online.'
	},

	priceHeading: 'Wat kost het?',
	price: [
		{
			bold: 'Tot januari: gratis.',
			after:
				'Blaadje is nieuw, en ik wil dat zoveel mogelijk trainers het dit najaar langs de lijn uitproberen. Alles werkt.'
		},
		{
			bold: 'Vanaf januari: € 9,99 per team per seizoen.',
			after:
				'De opstelling, de wissels en de speeltijd zijn gratis. Voor € 9,99 volgen alle ouders mee, op elke telefoon: ze zien het programma en de stand en kiezen taken. Met de iPhone-app krijgen ze ook meldingen tijdens de wedstrijd. Eenmalig, je betaalt gewoon in de app. Een seizoen loopt tot en met 31 juli en verlengt niet automatisch, dus je beslist elk jaar opnieuw.'
		}
	],
	priceClub: {
		bold: 'Club met meerdere teams?',
		before: 'Dan regelen we het met één factuur voor alle jeugdtrainers. Mail me:',
		after: '.'
	},

	privacyLink: 'Lees de privacyverklaring',
	footerPrivacy: 'privacy',

	/* Vul hier het adres in zodra Blaadje in de App Store staat; dan verschijnt de
	   knop vanzelf bovenaan en onderaan de pagina. */
	appStoreUrl: null as string | null,
	appStore: 'Download in de App Store',
	appStoreSoon: 'Binnenkort in de App Store',

	originHeading: 'Waar het vandaan komt',
	origin1:
		'Blaadje is gemaakt door een ouder-trainer voor zijn eigen O14. Alles wat er al was bleek een tactiekbord, terwijl je langs de lijn juist een wisselschriftje nodig hebt. Het wordt elke week bij een echte wedstrijd gebruikt, en dat verklaart waarom het doet wat het doet en niet meer dan dat.',
	origin2: {
		before: 'Het is nog volop in ontwikkeling. Loop je ergens tegenaan of mis je iets, mail dan naar',
		after: '. Ik lees alles.'
	},

	email: 'tjaco@blaadje.app',
	footerBefore: 'Blaadje · gemaakt in Nederland ·',
	footerDot: '·'
} as const;

/** De pagina voor ouders: /volg, met de link van de trainer. */
const follow = {
	title: 'Volgen in Blaadje',
	/* wat een ouder kan regelen, zoals de app het noemt */
	kinds: {
		limonade: 'Limonade',
		rijden: 'Rijden',
		fluiten: 'Fluiten',
		vlaggen: 'Vlaggen',
		velddienst: 'Velddienst',
		teamtas: 'Teamtas'
	},
	loading: 'Even ophalen…',
	incomplete: 'Deze link is niet compleet. Vraag de trainer om hem opnieuw te sturen.',
	gone: 'Deze link werkt niet meer. Vraag de trainer om een nieuwe.',
	offline: 'Dat lukte niet. Heb je bereik?',
	retry: 'Probeer opnieuw',
	off: 'Zodra de trainer het team aanzet, zie je hier de wedstrijden en wie wat regelt.',
	appPrompt: 'Heb je de Blaadje-app? Dan krijg je een melding bij de aftrap, elk doelpunt, de rust en het einde.',
	openApp: 'Open in de app',
	whoIsYours: 'Wie is je kind?',
	whoHint: 'Dan zie je wat jullie regelen, en kun je taken overnemen.',
	otherChild: 'Ander kind',
	live: 'Nu bezig',
	upcoming: 'Komt eraan',
	played: 'Gespeeld',
	none: 'Nog geen wedstrijden.',
	home: 'Thuis',
	away: 'Uit',
	you: 'Jullie',
	yours: (taken: string) => `Jullie: ${taken}`,
	open: 'open',
	openCount: (aantal: number) => (aantal === 1 ? '1 taak open' : `${aantal} taken open`),
	nobody: 'Nog niemand',
	nothingYet: 'De trainer heeft nog niets verdeeld.',
	cannot: 'Kan niet',
	iWill: 'Ik doe het',
	iDrive: 'Ik rijd',
	notAfterAll: 'Toch niet',
	absent: (naam: string) => `${naam} kan niet`,
	backIn: (naam: string) => `${naam} kan toch`,
	beaten: 'Iemand anders was je net voor.',
	tooLate: 'De trainer zet de wedstrijd al klaar. Laat het even weten.',
	failed: 'Dat lukte niet meer.',
	trainings: (geweest: number, totaal: number) => `Trainingen: ${geweest} van de ${totaal} geweest`,
	allThere: (naam: string) => `${naam} was er elke keer.`,
	excused: 'afgemeld',
	noShow: 'niet gekomen',
	stop: 'Stop met volgen',
	stopped: 'Je volgt dit team niet meer. Tik op de link van de trainer om weer te volgen.'
} as const;

/** Een adres dat niet (meer) bestaat. */
const notFound = {
	title: 'Niet gevonden',
	heading: 'Deze pagina is er niet',
	home: 'Naar de voorpagina'
} as const;

export const text = { landing, follow, notFound } as const;
