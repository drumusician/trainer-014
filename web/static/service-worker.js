/* De webapp is weg. Wie hem eerder opende, heeft nog een service worker die de
   oude bestanden bewaart. Deze neemt zijn plaats in, gooit alles weg en meldt
   zichzelf af. Wat de app in de browser bewaarde (localStorage) blijft staan. */
self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('activate', (event) => {
	event.waitUntil(
		(async () => {
			for (const naam of await caches.keys()) await caches.delete(naam);
			await self.registration.unregister();
			for (const venster of await self.clients.matchAll({ type: 'window' })) venster.navigate(venster.url);
		})()
	);
});
