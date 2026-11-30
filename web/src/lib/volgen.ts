/**
 * Volgen als ouder, in de browser: dezelfde functies op de server als de
 * iPhone-app (supabase/volgen.sql en taken.sql), zonder account.
 *
 * De code uit de link is de sleutel. Wie zijn kind kiest, krijgt een
 * willekeurig nummer in deze browser; daar hangt de keuze aan.
 */
import { SUPABASE_SLEUTEL, SUPABASE_URL } from './supabase/config';

export type Task = { id: string; soort: string; wie: string | null; van_mij: boolean };

export type FollowMatch = {
	id: string;
	datum: string;
	aanvang: string | null;
	tegenstander: string;
	thuis: boolean;
	status: 'gepland' | 'bezig' | 'afgelopen';
	voor: number | null;
	tegen: number | null;
	taken: Task[];
	/** jouw kind is afgemeld */
	kan_niet: boolean;
};

export type Child = { id: string; naam: string };

export type FollowPage = {
	team: string;
	/** het team heeft het seizoen (of het is de gratis periode) */
	aan: boolean;
	/** het kind van de link; leeg bij de link van het hele team */
	kind: string | null;
	mijn_kind: Child | null;
	/** om je kind te kiezen, alleen bij de link van het team */
	spelers: Child[];
	wedstrijden: FollowMatch[];
	trainingen: { datum: string; status: string | null }[];
};

const CODE_KEY = 'blaadje-volg-code';
const TOKEN_KEY = 'blaadje-volg-token';

/* Een browser die niets mag bewaren (privévenster) volgt gewoon mee, alleen
   onthoudt hij het niet. */
function read(key: string): string | null {
	try {
		return localStorage.getItem(key);
	} catch {
		return null;
	}
}

function write(key: string, value: string | null) {
	try {
		if (value === null) localStorage.removeItem(key);
		else localStorage.setItem(key, value);
	} catch {
		/* niets te bewaren */
	}
}

const valid = (code: string) => /^[A-Za-z0-9-]{20,80}$/.test(code);

/**
 * De code uit het adres (?c=…). Zonder code in het adres: de laatste die deze
 * browser zag. Een code die niet compleet is, geeft null.
 */
export function followCode(search: string): string | null {
	const inAdres = new URLSearchParams(search).get('c');
	const code = inAdres ?? read(CODE_KEY);
	if (!code || !valid(code)) return null;
	write(CODE_KEY, code);
	return code;
}

export function forgetCode() {
	write(CODE_KEY, null);
}

let inMemory: string | null = null;

export function browserToken(): string {
	const bewaard = read(TOKEN_KEY) ?? inMemory;
	if (bewaard) return bewaard;
	const bytes = crypto.getRandomValues(new Uint8Array(32));
	inMemory = Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
	write(TOKEN_KEY, inMemory);
	return inMemory;
}

/** Een functie op de server aanroepen. Gooit als de server niet bereikbaar is. */
export async function call<T>(name: string, body: Record<string, unknown>): Promise<T> {
	const antwoord = await fetch(`${SUPABASE_URL}/rest/v1/rpc/${name}`, {
		method: 'POST',
		headers: {
			apikey: SUPABASE_SLEUTEL,
			Authorization: `Bearer ${SUPABASE_SLEUTEL}`,
			'Content-Type': 'application/json'
		},
		body: JSON.stringify(body)
	});
	if (!antwoord.ok) throw new Error(`${name}: ${antwoord.status}`);
	/* `ontvolg` geeft niets terug */
	const tekst = await antwoord.text();
	return (tekst ? JSON.parse(tekst) : null) as T;
}

/** "3 – 1", de thuisploeg eerst, zoals op het scorebord. */
export function score(m: FollowMatch): string {
	const voor = m.voor ?? 0;
	const tegen = m.tegen ?? 0;
	return m.thuis ? `${voor} – ${tegen}` : `${tegen} – ${voor}`;
}

/** "za 5 dec". */
export function matchDay(date: string): string {
	const d = new Date(date + 'T12:00:00');
	if (Number.isNaN(d.getTime())) return date;
	return d.toLocaleDateString('nl-NL', { weekday: 'short', day: 'numeric', month: 'short' });
}
