import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { cleanup, fireEvent, render, screen, waitFor } from '@testing-library/svelte';
import Volg from './+page.svelte';
import { browserToken, followCode, score, type FollowPage } from '$lib/volgen';

/* De pagina die een ouder opent met de link van de trainer, op elke telefoon. */

const CODE = 'teamlink-jo12-0123456789';

function pagina(over: Partial<FollowPage> = {}): FollowPage {
	return {
		team: 'JO12-2',
		aan: true,
		kind: null,
		mijn_kind: { id: 's1', naam: 'Sem' },
		spelers: [
			{ id: 's1', naam: 'Sem' },
			{ id: 's2', naam: 'Noah' }
		],
		wedstrijden: [
			{
				id: 'w1',
				datum: '2026-12-05',
				aanvang: '10:30',
				tegenstander: 'Ajax',
				thuis: false,
				status: 'gepland',
				voor: null,
				tegen: null,
				kan_niet: false,
				taken: [
					{ id: 't1', soort: 'limonade', wie: 'Sem', van_mij: true },
					{ id: 't2', soort: 'vlaggen', wie: null, van_mij: false },
					{ id: 't3', soort: 'teamtas', wie: 'Noah', van_mij: false }
				]
			},
			{
				id: 'w2',
				datum: '2026-11-28',
				aanvang: null,
				tegenstander: 'Sparta',
				thuis: false,
				status: 'afgelopen',
				voor: 3,
				tegen: 1,
				kan_niet: false,
				taken: []
			},
			{
				id: 'w3',
				datum: '2026-11-30',
				aanvang: null,
				tegenstander: 'PSV',
				thuis: true,
				status: 'bezig',
				voor: 2,
				tegen: 0,
				kan_niet: false,
				taken: []
			}
		],
		trainingen: [],
		...over
	};
}

type Aanroep = { naam: string; inhoud: Record<string, unknown> };
let aanroepen: Aanroep[] = [];

/** De server: `volgpagina` geeft de pagina, de rest geeft `antwoord`. */
function server(p: FollowPage | null, antwoord: unknown = true) {
	vi.stubGlobal(
		'fetch',
		vi.fn(async (url: string, opties: { body: string }) => {
			const naam = url.split('/').pop()!;
			aanroepen.push({ naam, inhoud: JSON.parse(opties.body) });
			const uit = naam === 'volgpagina' ? p : antwoord;
			return new Response(naam === 'ontvolg' ? '' : JSON.stringify(uit), { status: 200 });
		})
	);
}

function alsToestel(ua: string) {
	Object.defineProperty(navigator, 'userAgent', { value: ua, configurable: true });
}

const knop = (naam: string) => screen.getByRole('button', { name: naam });
const laatste = (naam: string) => aanroepen.filter((a) => a.naam === naam).at(-1)?.inhoud;

async function open(p: FollowPage | null = pagina(), antwoord: unknown = true) {
	server(p, antwoord);
	render(Volg);
	await waitFor(() => expect(document.body.textContent).not.toContain('Even ophalen'));
}

beforeEach(() => {
	aanroepen = [];
	localStorage.clear();
	history.pushState({}, '', `/volg/?c=${CODE}`);
	alsToestel('Mozilla/5.0 (Linux; Android 14; Pixel 8)');
});

afterEach(() => {
	cleanup();
	vi.unstubAllGlobals();
});

describe('volgen in de browser', () => {
	it('vraagt de pagina met de code en een eigen nummer van deze browser', async () => {
		await open();
		expect(laatste('volgpagina')).toEqual({ p_code: CODE, p_token: browserToken() });
		expect(browserToken()).toMatch(/^[0-9a-f]{64}$/);
		expect(screen.getByRole('heading', { level: 1 }).textContent).toBe('Sem · JO12-2');
	});

	it('zegt het als de link niet compleet is, zonder de server te vragen', async () => {
		history.pushState({}, '', '/volg/?c=kort');
		await open();
		expect(document.body.textContent).toContain('niet compleet');
		expect(aanroepen).toHaveLength(0);
	});

	it('onthoudt de code, zodat de pagina ook zonder code weer opent', async () => {
		followCode(`?c=${CODE}`);
		history.pushState({}, '', '/volg/');
		await open();
		expect(laatste('volgpagina')?.p_code).toBe(CODE);
	});

	it('zegt het als de link niet meer werkt', async () => {
		await open(null);
		expect(document.body.textContent).toContain('werkt niet meer');
	});

	it('laat zonder bereik opnieuw proberen', async () => {
		vi.stubGlobal(
			'fetch',
			vi.fn(async () => new Response('', { status: 500 }))
		);
		render(Volg);
		await waitFor(() => expect(knop('Probeer opnieuw')).toBeTruthy());
		server(pagina());
		await fireEvent.click(knop('Probeer opnieuw'));
		await waitFor(() => expect(document.body.textContent).toContain('Ajax'));
	});

	it('toont niets van het team zolang het niet aanstaat', async () => {
		await open(pagina({ aan: false, wedstrijden: [], spelers: [], mijn_kind: null }));
		expect(document.body.textContent).toContain('Zodra de trainer het team aanzet');
		expect(screen.queryByRole('button')).toBeNull();
	});

	it('vraagt welk kind van jou is, en volgt dan als browser', async () => {
		await open(pagina({ mijn_kind: null }));
		/* zonder kind valt er niets over te nemen */
		expect(screen.queryByRole('button', { name: 'Ik doe het' })).toBeNull();
		await fireEvent.click(knop('Noah'));
		await waitFor(() =>
			expect(laatste('volg')).toEqual({ p_code: CODE, p_token: browserToken(), p_omgeving: 'web', p_speler: 's2' })
		);
	});

	it('laat een ander kind kiezen', async () => {
		await open();
		await fireEvent.click(knop('Ander kind'));
		await fireEvent.click(knop('Noah'));
		await waitFor(() => expect(laatste('volg')?.p_speler).toBe('s2'));
	});

	it('zet de stand met de thuisploeg eerst', async () => {
		await open();
		expect(document.querySelector('.live .stand')?.textContent).toBe('2 – 0');
		expect(document.querySelector('.lijst')?.textContent).toContain('1 – 3');
		expect(score(pagina().wedstrijden[1])).toBe('1 – 3');
	});

	it('neemt een open taak over en geeft je eigen taak terug', async () => {
		await open();
		await fireEvent.click(knop('Ik doe het'));
		await waitFor(() => expect(laatste('taak_doe_ik')?.p_taak).toBe('t2'));
		await waitFor(() => expect((knop('Kan niet') as HTMLButtonElement).disabled).toBe(false));
		await fireEvent.click(knop('Kan niet'));
		await waitFor(() => expect(laatste('taak_kan_niet')?.p_taak).toBe('t1'));
	});

	it('zegt het als iemand je voor was', async () => {
		await open(pagina(), false);
		await fireEvent.click(knop('Ik doe het'));
		await waitFor(() => expect(screen.getByRole('status').textContent).toContain('net voor'));
	});

	it('zegt bij een uitwedstrijd dat je rijdt', async () => {
		await open();
		await fireEvent.click(knop('Ik rijd'));
		await waitFor(() => expect(laatste('ik_rijd')).toMatchObject({ p_wedstrijd: 'w1', p_rijd: true }));
	});

	it('meldt je kind af voor een wedstrijd', async () => {
		await open();
		await fireEvent.click(knop('Sem kan niet'));
		await waitFor(() => expect(laatste('kind_kan_niet')).toMatchObject({ p_wedstrijd: 'w1', p_kan_niet: true }));
	});

	it('zegt het als er geen bereik is bij het tikken', async () => {
		await open();
		vi.stubGlobal(
			'fetch',
			vi.fn(async () => {
				throw new TypeError('offline');
			})
		);
		await fireEvent.click(knop('Ik rijd'));
		await waitFor(() => expect(screen.getByRole('status').textContent).toContain('bereik'));
		expect(document.body.textContent).toContain('Ajax');
	});

	it('stopt met volgen en vergeet de code', async () => {
		await open();
		await fireEvent.click(knop('Stop met volgen'));
		await waitFor(() => expect(document.body.textContent).toContain('Je volgt dit team niet meer'));
		expect(laatste('ontvolg')).toEqual({ p_code: CODE, p_token: browserToken() });
		expect(followCode('')).toBeNull();
	});

	it('toont bij de link van een kind de trainingen, zonder kiezen of stoppen', async () => {
		await open(
			pagina({
				kind: 'Sem',
				spelers: [],
				trainingen: [
					{ datum: '2026-11-24', status: 'aanwezig' },
					{ datum: '2026-11-26', status: 'afgemeld' }
				]
			})
		);
		expect(document.body.textContent).toContain('Trainingen: 1 van de 2 geweest');
		expect(screen.queryByRole('button', { name: 'Ander kind' })).toBeNull();
		expect(screen.queryByRole('button', { name: 'Stop met volgen' })).toBeNull();
	});

	it('biedt de app alleen op een iPhone aan', async () => {
		await open();
		expect(screen.queryByRole('link', { name: 'Open in de app' })).toBeNull();
		cleanup();
		alsToestel('Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X)');
		await open();
		expect(screen.getByRole('link', { name: 'Open in de app' }).getAttribute('href')).toBe(`blaadje://volg/${CODE}`);
	});

	it('ververst als je weer naar de pagina kijkt, en houdt wat er stond zonder bereik', async () => {
		await open();
		const eerder = aanroepen.length;
		document.dispatchEvent(new Event('visibilitychange'));
		await waitFor(() => expect(aanroepen.length).toBe(eerder + 1));
		vi.stubGlobal(
			'fetch',
			vi.fn(async () => new Response('', { status: 503 }))
		);
		document.dispatchEvent(new Event('visibilitychange'));
		await waitFor(() => expect(screen.getByRole('status').textContent).toContain('bereik'));
		expect(document.body.textContent).toContain('Ajax');
		/* en de melding gaat weg zodra het weer lukt */
		server(pagina());
		document.dispatchEvent(new Event('visibilitychange'));
		await waitFor(() => expect(screen.queryByRole('status')).toBeNull());
	});

	it('blijft volgen als stoppen niet lukt', async () => {
		await open();
		vi.stubGlobal(
			'fetch',
			vi.fn(async () => new Response('', { status: 503 }))
		);
		await fireEvent.click(knop('Stop met volgen'));
		await waitFor(() => expect(screen.getByRole('status').textContent).toContain('bereik'));
		expect(followCode('')).toBe(CODE);
	});

	it('zegt het als er nog niets staat, en als je kind er altijd was', async () => {
		await open(
			pagina({ kind: 'Sem', spelers: [], wedstrijden: [], trainingen: [{ datum: '2026-11-24', status: 'aanwezig' }] })
		);
		expect(document.body.textContent).toContain('Nog geen wedstrijden.');
		expect(document.body.textContent).toContain('Sem was er elke keer.');
	});

	it('zegt bij een thuiswedstrijd zonder taken dat er niets verdeeld is, en wie afgemeld is', async () => {
		const w = { ...pagina().wedstrijden[0], thuis: true, taken: [], kan_niet: true };
		await open(pagina({ wedstrijden: [w] }));
		expect(document.body.textContent).toContain('nog niets verdeeld');
		await fireEvent.click(knop('Sem kan toch'));
		await waitFor(() => expect(laatste('kind_kan_niet')?.p_kan_niet).toBe(false));
	});

	it('zegt toch niet rijden als je al reed', async () => {
		const w = { ...pagina().wedstrijden[0], taken: [{ id: 'r', soort: 'rijden', wie: 'Sem', van_mij: true }] };
		await open(pagina({ wedstrijden: [w] }));
		await fireEvent.click(knop('Toch niet'));
		await waitFor(() => expect(laatste('ik_rijd')?.p_rijd).toBe(false));
	});
});
