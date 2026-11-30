<script lang="ts">
	import { onMount } from 'svelte';
	import { detectDevice } from '$lib/domain/device';
	import { shortDate } from '$lib/domain/dates';
	import { text } from '$lib/text/nl';
	import {
		browserToken,
		call,
		followCode,
		forgetCode,
		matchDay,
		score,
		type FollowMatch,
		type FollowPage,
		type Task
	} from '$lib/volgen';

	const t = text.follow;
	const kinds: Record<string, string> = text.follow.kinds;

	let phase = $state<'loading' | 'ready' | 'incomplete' | 'gone' | 'offline' | 'stopped'>('loading');
	let page = $state<FollowPage | null>(null);
	let code = $state('');
	let token = '';
	let ios = $state(false);
	let notice = $state('');
	let busy = $state(false);
	/** opnieuw kiezen, nadat er al een kind stond */
	let choosing = $state(false);

	/* Alleen het laatste antwoord telt: een oude verversing die later binnenkomt
	   zou anders een taak terugzetten die je net koos. */
	let asked = 0;

	async function refresh() {
		const nummer = ++asked;
		try {
			const antwoord = await call<FollowPage | null>('volgpagina', { p_code: code, p_token: token });
			if (nummer !== asked || phase === 'stopped') return;
			page = antwoord;
			phase = antwoord ? 'ready' : 'gone';
			if (notice === t.offline) notice = '';
		} catch {
			if (nummer !== asked) return;
			if (page) notice = t.offline;
			else phase = 'offline';
		}
	}

	async function act(name: string, extra: Record<string, unknown>, refused: string) {
		busy = true;
		try {
			const gelukt = await call<boolean>(name, { p_code: code, p_token: token, ...extra });
			notice = gelukt ? '' : refused;
			await refresh();
		} catch {
			notice = t.offline;
		} finally {
			busy = false;
		}
	}

	async function choose(speler: string) {
		await act('volg', { p_omgeving: 'web', p_speler: speler }, t.failed);
		choosing = false;
	}

	async function stop() {
		busy = true;
		try {
			await call('ontvolg', { p_code: code, p_token: token });
			forgetCode();
			phase = 'stopped';
			notice = '';
		} catch {
			notice = t.offline;
		} finally {
			busy = false;
		}
	}

	onMount(() => {
		ios = detectDevice(navigator.userAgent, navigator.maxTouchPoints) === 'ios';
		const gevonden = followCode(location.search);
		if (!gevonden) {
			phase = 'incomplete';
			return;
		}
		code = gevonden;
		token = browserToken();
		refresh();

		/* Tijdens een wedstrijd loopt de stand vanzelf mee, zolang je kijkt. */
		const zichtbaar = () => {
			if (document.visibilityState === 'visible' && phase === 'ready') refresh();
		};
		const klok = setInterval(zichtbaar, 30_000);
		document.addEventListener('visibilitychange', zichtbaar);
		return () => {
			clearInterval(klok);
			document.removeEventListener('visibilitychange', zichtbaar);
		};
	});

	const live = $derived(page?.wedstrijden.filter((w) => w.status === 'bezig') ?? []);
	const upcoming = $derived(page?.wedstrijden.filter((w) => w.status === 'gepland') ?? []);
	const played = $derived(page?.wedstrijden.filter((w) => w.status === 'afgelopen').toReversed() ?? []);
	const child = $derived(page?.kind ?? page?.mijn_kind?.naam ?? null);
	const mustChoose = $derived(!!page && !page.kind && page.spelers.length > 0 && (!page.mijn_kind || choosing));
	const missed = $derived(page?.trainingen.filter((x) => x.status === 'afgemeld' || x.status === 'afwezig') ?? []);

	const word = (task: Task) => kinds[task.soort] ?? task.soort;
	const when = (w: FollowMatch) =>
		(w.thuis ? t.home : t.away) + ' · ' + matchDay(w.datum) + (w.aanvang ? ', ' + w.aanvang : '');
	const mine = (w: FollowMatch) =>
		w.taken
			.filter((x) => x.van_mij)
			.map((x) => word(x).toLowerCase())
			.join(', ');
	const openCount = (w: FollowMatch) => w.taken.filter((x) => x.wie === null).length;
	/* Wie er rijden, die van jou eerst. */
	const drivers = (w: FollowMatch) =>
		w.taken
			.filter((x) => x.soort === 'rijden' && x.wie !== null)
			.toSorted((a, b) => Number(b.van_mij) - Number(a.van_mij));
</script>

<svelte:head>
	<title>{t.title}</title>
	<meta name="robots" content="noindex" />
	<!-- De code in het adres is de sleutel; die gaat naar niemand anders mee. -->
	<meta name="referrer" content="no-referrer" />
</svelte:head>

<main class="volg">
	<div class="kolom">
		{#if phase === 'loading'}
			<p class="stil">{t.loading}</p>
		{:else if phase === 'incomplete'}
			<h1>{t.title}</h1>
			<p>{t.incomplete}</p>
		{:else if phase === 'gone'}
			<h1>{t.title}</h1>
			<p>{t.gone}</p>
		{:else if phase === 'stopped'}
			<h1>{t.title}</h1>
			<p>{t.stopped}</p>
		{:else if phase === 'offline'}
			<h1>{t.title}</h1>
			<p>{t.offline}</p>
			<button class="prim" onclick={refresh}>{t.retry}</button>
		{:else if page}
			{#if ios && page.aan}
				<aside class="appkaart">
					<p>{t.appPrompt}</p>
					<a class="knop prim" href="blaadje://volg/{code}">{t.openApp}</a>
					{#if text.landing.appStoreUrl}
						<a class="knop" href={text.landing.appStoreUrl}>{text.landing.appStore}</a>
					{/if}
				</aside>
			{/if}

			<div class="titel">
				<h1>{child ? `${child} · ${page.team}` : page.team}</h1>
				{#if !page.kind && page.mijn_kind && !choosing}
					<button class="klein" onclick={() => (choosing = true)}>{t.otherChild}</button>
				{/if}
			</div>

			{#if !page.aan}
				<p class="stil">{t.off}</p>
			{:else}
				{#if mustChoose}
					<section class="kaart kiezen">
						<h2>{t.whoIsYours}</h2>
						<p class="stil">{t.whoHint}</p>
						<div class="namen">
							{#each page.spelers as s (s.id)}
								<button disabled={busy} onclick={() => choose(s.id)}>{s.naam}</button>
							{/each}
						</div>
					</section>
				{/if}

				{#each live as w (w.id)}
					<section class="kaart live">
						<p class="label">{t.live}</p>
						<h2>{w.tegenstander}</h2>
						<p class="stil">{w.thuis ? t.home : t.away}</p>
						<p class="stand">{score(w)}</p>
					</section>
				{/each}

				{#if upcoming.length}
					<h3>{t.upcoming}</h3>
				{/if}
				{#each upcoming as w, i (w.id)}
					<details class="kaart wedstrijd" open={i === 0}>
						<summary>
							<span class="tegen">{w.tegenstander}</span>
							<span class="stil">{when(w)}</span>
							{#if w.kan_niet && child}<span class="vlag">{t.absent(child)}</span>{/if}
							{#if mine(w)}<span class="vlag jullie">{t.yours(mine(w))}</span>{/if}
							{#if openCount(w)}<span class="vlag open">{t.openCount(openCount(w))}</span>{/if}
						</summary>

						{#each w.taken.filter((x) => x.soort !== 'rijden') as task (task.id)}
							<div class="taak">
								<span class="soort">{word(task)}</span>
								{#if task.van_mij}
									<span class="wie jullie">{t.you}</span>
									<button
										class="klein"
										disabled={busy}
										onclick={() => act('taak_kan_niet', { p_taak: task.id }, t.failed)}>{t.cannot}</button
									>
								{:else if task.wie}
									<span class="wie">{task.wie}</span>
								{:else}
									<span class="wie open">{t.open}</span>
									{#if child}
										<button
											class="klein prim"
											disabled={busy}
											onclick={() => act('taak_doe_ik', { p_taak: task.id }, t.beaten)}>{t.iWill}</button
										>
									{/if}
								{/if}
							</div>
						{/each}

						{#if !w.thuis}
							{@const rijden = drivers(w)}
							{@const ik = rijden.some((x) => x.van_mij)}
							<div class="taak">
								<span class="soort">{kinds.rijden}</span>
								{#if rijden.length}
									<span class="wie" class:jullie={ik}>{rijden.map((x) => (x.van_mij ? t.you : x.wie)).join(', ')}</span>
								{:else}
									<span class="wie open">{t.nobody}</span>
								{/if}
								{#if child}
									<button
										class="klein"
										class:prim={!ik}
										disabled={busy}
										onclick={() => act('ik_rijd', { p_wedstrijd: w.id, p_rijd: !ik }, t.failed)}
										>{ik ? t.notAfterAll : t.iDrive}</button
									>
								{/if}
							</div>
						{:else if w.taken.every((x) => x.soort === 'rijden')}
							<p class="stil">{t.nothingYet}</p>
						{/if}

						{#if child}
							<button
								class="afmelden"
								class:uit={!w.kan_niet}
								disabled={busy}
								onclick={() => act('kind_kan_niet', { p_wedstrijd: w.id, p_kan_niet: !w.kan_niet }, t.tooLate)}
								>{w.kan_niet ? t.backIn(child) : t.absent(child)}</button
							>
						{/if}
					</details>
				{/each}

				{#if !live.length && !upcoming.length}
					<p class="stil">{t.none}</p>
				{/if}

				{#if played.length}
					<h3>{t.played}</h3>
					<ul class="lijst">
						{#each played as w (w.id)}
							<li>
								<span
									><span class="tegen">{w.tegenstander}</span>
									<span class="stil">{w.thuis ? t.home : t.away} · {shortDate(w.datum)}</span></span
								>
								<b class:gewonnen={(w.voor ?? 0) > (w.tegen ?? 0)}>{score(w)}</b>
							</li>
						{/each}
					</ul>
				{/if}

				{#if page.kind && page.trainingen.length}
					<h3>{t.trainings(page.trainingen.length - missed.length, page.trainingen.length)}</h3>
					{#if missed.length}
						<ul class="lijst">
							{#each missed.toReversed() as x, i (i)}
								<li><span>{matchDay(x.datum)}</span><span>{x.status === 'afgemeld' ? t.excused : t.noShow}</span></li>
							{/each}
						</ul>
					{:else}
						<p>{t.allThere(page.kind)}</p>
					{/if}
				{/if}

				{#if !page.kind && page.mijn_kind}
					<button class="stoppen klein" disabled={busy} onclick={stop}>{t.stop}</button>
				{/if}
			{/if}
		{/if}
	</div>

	{#if notice}
		<p class="melding" role="status">{notice}</p>
	{/if}
</main>

<style>
	.volg {
		background: var(--bank);
		min-height: 100dvh;
		display: flex;
		flex-direction: column;
	}
	.kolom {
		width: 100%;
		flex: 1;
		max-width: 30rem;
		margin: 0 auto;
		padding: 16px 14px calc(40px + env(safe-area-inset-bottom));
		line-height: 1.45;
	}
	h1 {
		font-size: 22px;
		margin: 8px 0;
		flex: 1;
		min-width: 0;
		overflow-wrap: anywhere;
	}
	/* app.css zet kopjes in de app in kleine hoofdletters; hier zijn het namen. */
	h2 {
		font-size: 18px;
		text-transform: none;
		letter-spacing: normal;
		color: var(--inkt);
		margin: 0;
		overflow-wrap: anywhere;
	}
	h3 {
		font-size: 13px;
		color: var(--grijs);
		margin: 22px 0 6px;
	}
	p {
		margin: 0 0 10px;
	}
	.stil {
		color: var(--grijs);
		font-size: 14px;
	}
	.titel {
		display: flex;
		align-items: center;
		gap: 10px;
	}
	.kaart,
	.appkaart,
	.lijst {
		background: #fff;
		border: 1px solid var(--lijn);
		border-radius: 14px;
		padding: 12px 14px;
		margin: 0 0 10px;
	}
	.appkaart {
		background: var(--groen-licht);
		border-color: var(--groen-licht);
		font-size: 15px;
	}
	.namen {
		display: flex;
		flex-wrap: wrap;
		gap: 8px;
	}
	.live .label {
		color: var(--oranje);
		font-size: 12px;
		font-weight: 700;
		letter-spacing: 0.06em;
		text-transform: uppercase;
		margin: 0;
	}
	.stand {
		font-size: 40px;
		font-weight: 700;
		font-variant-numeric: tabular-nums;
		margin: 0;
	}
	summary {
		display: flex;
		flex-direction: column;
		cursor: pointer;
		list-style: none;
	}
	summary::-webkit-details-marker {
		display: none;
	}
	.tegen {
		font-weight: 600;
		overflow-wrap: anywhere;
	}
	.vlag {
		font-size: 13px;
		font-weight: 600;
		color: var(--grijs);
	}
	.jullie {
		color: var(--groen);
		font-weight: 700;
	}
	.open {
		color: var(--oranje);
	}
	.taak {
		display: flex;
		align-items: center;
		gap: 10px;
		min-height: 46px;
		border-top: 1px solid var(--lijn);
		margin-top: 8px;
		padding-top: 8px;
	}
	.soort {
		color: var(--grijs);
		width: 6.2em;
		flex: none;
	}
	.wie {
		flex: 1;
		min-width: 0;
		overflow-wrap: anywhere;
	}
	.afmelden {
		width: 100%;
		margin-top: 12px;
	}
	.lijst {
		list-style: none;
		padding-top: 2px;
		padding-bottom: 2px;
	}
	.lijst li {
		display: flex;
		justify-content: space-between;
		align-items: center;
		gap: 12px;
		padding: 9px 0;
	}
	.lijst li + li {
		border-top: 1px solid var(--lijn);
	}
	.lijst li > span:first-child {
		display: flex;
		flex-direction: column;
		min-width: 0;
	}
	.lijst b {
		font-variant-numeric: tabular-nums;
		white-space: nowrap;
	}
	.gewonnen {
		color: var(--groen);
	}
	.stoppen {
		margin-top: 20px;
	}
	.melding {
		position: sticky;
		bottom: 0;
		margin: 0;
		padding: 12px 16px calc(12px + env(safe-area-inset-bottom));
		background: var(--oranje-licht);
		color: var(--oranje);
		font-weight: 600;
		text-align: center;
	}
</style>
