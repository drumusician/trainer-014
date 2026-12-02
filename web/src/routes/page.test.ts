import { beforeEach, describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/svelte';
import { tick } from 'svelte';
import { text } from '$lib/text/nl';
import Landing from './+page.svelte';
import Fout from './+error.svelte';

/*
 * De voorpagina is het enige stuk van Blaadje dat gemeten wordt en het eerste
 * dat vreemden te zien krijgen.
 */
beforeEach(() => {
	document.head.innerHTML = '';
	vi.restoreAllMocks();
});

describe('de voorpagina', () => {
	it('wijst naar de app in de App Store, en zegt niet meer dat hij eraan komt', () => {
		render(Landing);
		expect(text.landing.appStoreUrl).toMatch(/^https:\/\/apps\.apple\.com\//);
		expect(screen.queryByText(text.landing.appStoreSoon)).toBeNull();
		const links = screen.getAllByRole('link').filter((l) => l.getAttribute('href') === text.landing.appStoreUrl);
		expect(links.length).toBeGreaterThan(0);
	});

	/* De webapp is weg: geen enkele knop mag er nog heen wijzen. Alleen de App Store, de privacyverklaring en de mail. */
	it('wijst alleen naar de App Store, de privacyverklaring en de mail', () => {
		render(Landing);
		for (const l of screen.getAllByRole('link')) {
			const href = l.getAttribute('href') ?? '';
			expect(href === '/privacy' || href === text.landing.appStoreUrl || href.startsWith('mailto:'), href).toBe(true);
		}
	});

	/*
	 * Er stond 'ben jij de enige die bij je eigen team kan'. Sinds je een tweede
	 * trainer kunt uitnodigen is dat niet meer waar, en het stond op een openbare
	 * pagina. Wat je deelt hoort te staan waar iemand het leest vóór hij deelt,
	 * niet waar hij het ontdekt.
	 */
	it('zegt wat een tweede trainer te zien krijgt', () => {
		render(Landing);
		const tekst = document.body.textContent ?? '';
		expect(tekst).not.toContain('de enige die bij je eigen team kan');
		expect(tekst).toContain('ziet hij alles wat jij ziet');
		expect(tekst).toContain('elkaars e-mailadres');
	});

	it('vertelt de zes dingen die de app doet', () => {
		render(Landing);
		expect(document.querySelectorAll('.blokken > div')).toHaveLength(6);
	});

	it('meet niets op een ander adres dan blaadje.app', async () => {
		render(Landing);
		await tick();
		expect(document.querySelector('script[src*=plausible]')).toBeNull();
	});
});

describe('een pagina die er niet is', () => {
	it('wijst terug naar de voorpagina', () => {
		render(Fout);
		expect(screen.getByRole('link').getAttribute('href')).toBe('/');
	});
});
