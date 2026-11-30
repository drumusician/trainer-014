// See https://svelte.dev/docs/kit/types#app.d.ts
declare global {
	interface Window {
		/** Plausible, alleen geladen op de voorpagina. Zie src/lib/analytics.ts. */
		plausible?: ((name: string) => void) & {
			q?: unknown[];
			init?: (opties?: unknown) => void;
			o?: unknown;
		};
	}
}

export {};
