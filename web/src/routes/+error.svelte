<script lang="ts">
	import { text } from '$lib/text/nl';
</script>

<svelte:head>
	<title>{text.notFound.title} · Blaadje</title>
	<meta name="robots" content="noindex" />
</svelte:head>

<main>
	<h1>{text.notFound.heading}</h1>
	<p><a class="knop prim" href="/">{text.notFound.home}</a></p>
</main>

<style>
	main {
		max-width: 30rem;
		margin: 0 auto;
		padding: 48px 20px;
	}
</style>
