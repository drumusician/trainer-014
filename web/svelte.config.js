import adapter from '@sveltejs/adapter-static';
import { vitePreprocess } from '@sveltejs/vite-plugin-svelte';

/** De website: geen server, een map met bestanden. */
export default {
	preprocess: vitePreprocess(),
	compilerOptions: {
		runes: ({ filename }) => (filename.split(/[/\\]/).includes('node_modules') ? undefined : true)
	},
	kit: {
		adapter: adapter({ fallback: '404.html' }),
		prerender: { entries: ['/', '/privacy', '/volg/'], crawl: false, handleUnseenRoutes: 'ignore' }
	}
};
