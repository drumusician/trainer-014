import Testing
@testable import BlaadjeKern

/// In de rust anders gaan staan: niemand gaat eraf, de tijd blijft kloppen.
@Suite("formatie wisselen tijdens de wedstrijd")
struct FormatieWisselTests {
	private let aftrap = 1_760_000_000_000.0

	/// Iedereen opgesteld, speler "p-K" op plek K, en zo verder.
	private func wedstrijd(_ formation: String, afgetrapt: Bool = true) -> Match {
		var w = Match(
			date: "2026-09-12", opponent: "Feyenoord", home: true, formation: formation,
			lineup: Lineup(positionsOf(formation).map { ($0.id, "p-" + $0.id) }), bench: ["reserve"])
		if afgetrapt { _ = ClockActions.toggleRunning(&w, nu: aftrap, vandaag: "2026-09-12") }
		return w
	}

	private func na(_ minuten: Double) -> Double { aftrap + minuten * 60_000 }

	@Test("van de ruit naar 4-3-3: wie een gelijke plek heeft blijft staan, de rest gaat naar de dichtstbijzijnde")
	func vanRuitNaar433() {
		var w = wedstrijd("4-4-2 diamond")
		#expect(MatchEventActions.wisselFormatie(&w, nu: na(35), naar: "4-3-3"))
		#expect(w.formation == "4-3-3")
		for id in ["K", "RV", "CVr", "CVl", "LV", "MR", "ML"] { #expect(w.lineup[id] == "p-" + id) }
		#expect(w.lineup["MC"] == "p-VM")
		#expect(w.lineup["SP"] == "p-SPr")
		#expect(w.lineup["LB"] == "p-SPl")
		#expect(w.lineup["RB"] == "p-TEN")
		#expect(w.bench == ["reserve"])
	}

	@Test("elke overgang binnen een speelvorm: iedereen blijft erin, de tijd klopt, en terugdraaien zet alles terug")
	func alleOvergangen() {
		for format in FORMATS {
			for van in format.formaties.map(\.sleutel) {
				for naar in format.formaties.map(\.sleutel) where naar != van {
					var w = wedstrijd(van)
					let voor = w
					let iedereen = Set(w.lineup.opHetVeld)
					#expect(MatchEventActions.wisselFormatie(&w, nu: na(35), naar: naar), "\(van) → \(naar)")
					let plekken = positionsOf(naar).map(\.id)
					#expect(Set(plekken.compactMap { w.lineup[$0] }) == iedereen, "\(van) → \(naar): niet iedereen staat")
					#expect(w.lineup.opHetVeld.count == iedereen.count)

					let nu = na(70)
					let tijden = playingTimes(w, [], nu: nu)
					for id in iedereen { #expect(tijden[id] == 4200, "\(van) → \(naar): \(id)") }
					if format.name != "4 tegen 4" { #expect(keeperTimes(w, nu: nu).values == [4200]) }
					/* Voor de wissel stond iedereen op zijn oude plek. */
					for i in fieldIntervals(w, nu: nu) where i.van == 0 {
						#expect(i.player == "p-" + i.position, "\(van) → \(naar): \(i.player) begon niet op \(i.position)")
					}

					#expect(MatchEventActions.undoable(w) == "Formatiewissel")
					#expect(MatchEventActions.undoLast(&w))
					#expect(w.formation == van, "\(van) → \(naar): terug")
					#expect(w.events == voor.events)
					for id in positionsOf(van).map(\.id) { #expect(w.lineup[id] == voor.lineup[id]) }
					#expect(w.lineup.opHetVeld.count == iedereen.count)
				}
			}
		}
	}

	@Test("twee keer wisselen in dezelfde rust gaat in twee stappen terug")
	func tweeKeer() {
		var w = wedstrijd("4-4-2 diamond")
		MatchEventActions.wisselFormatie(&w, nu: na(35), naar: "4-3-3")
		let tussen = w
		MatchEventActions.wisselFormatie(&w, nu: na(35), naar: "4-4-2")
		MatchEventActions.undoLast(&w)
		#expect(w.formation == "4-3-3")
		#expect(w.events == tussen.events)
		MatchEventActions.undoLast(&w)
		#expect(w.formation == "4-4-2 diamond")
		#expect(w.events.map(\.type) == [.start])
	}

	@Test("een gewone ruil daarna draai je los terug")
	func ruilDaarna() {
		var w = wedstrijd("4-4-2 diamond")
		MatchEventActions.wisselFormatie(&w, nu: na(35), naar: "4-3-3")
		MatchEventActions.ruil(&w, nu: na(35), "RB", "MC")
		#expect(MatchEventActions.undoable(w) == "Positiewissel")
		MatchEventActions.undoLast(&w)
		#expect(w.formation == "4-3-3")
		#expect(w.lineup["MC"] == "p-VM")
		#expect(MatchEventActions.undoable(w) == "Formatiewissel")
	}

	@Test("wissels van voor en na de formatiewissel tellen goed door")
	func metWissels() {
		var w = wedstrijd("4-4-2 diamond")
		MatchEventActions.putOnPosition(&w, nu: na(20), position: "TEN", spelerId: "reserve")
		MatchEventActions.wisselFormatie(&w, nu: na(35), naar: "4-3-3")
		MatchEventActions.putOnPosition(&w, nu: na(50), position: "RB", spelerId: "p-TEN")
		let tijden = playingTimes(w, [], nu: na(70))
		#expect(tijden["p-TEN"] == 2400)
		#expect(tijden["reserve"] == 1800)
		let perPlek = positionTimes(w, nu: na(70))
		#expect(perPlek["reserve"]?["TEN"] == 900)
		#expect(perPlek["reserve"]?["RB"] == 900)
		#expect(positionText(perPlek["reserve"], w.formation) == "15 min 10 · 15 min RB")
	}

	@Test("voor de aftrap is het gewoon anders opstellen")
	func voorDeAftrap() {
		var w = wedstrijd("4-4-2 diamond", afgetrapt: false)
		#expect(MatchEventActions.wisselFormatie(&w, nu: aftrap, naar: "4-3-3"))
		#expect(w.events.isEmpty)
		#expect(Set(w.lineup.positions) == Set(positionsOf("4-3-3").map(\.id)))
	}

	@Test("niet naar een andere speelvorm, naar dezelfde, of na het eindsignaal")
	func magNiet() {
		var w = wedstrijd("4-3-3")
		#expect(!MatchEventActions.wisselFormatie(&w, nu: na(1), naar: "1-3-3-1"))
		#expect(!MatchEventActions.wisselFormatie(&w, nu: na(1), naar: "4-3-3"))
		w.finished = true
		#expect(!MatchEventActions.wisselFormatie(&w, nu: na(1), naar: "4-4-2"))
	}

	@Test("met een man te weinig verschuift alleen wie moet")
	func eenManTeWeinig() {
		var w = wedstrijd("4-3-3")
		w.lineup["SP"] = nil
		MatchEventActions.wisselFormatie(&w, nu: na(35), naar: "4-4-2")
		let tijden = playingTimes(w, [], nu: na(70))
		#expect(w.lineup.opHetVeld.count == 10)
		for id in w.lineup.opHetVeld { #expect(tijden[id] == 4200) }
		MatchEventActions.undoLast(&w)
		#expect(w.formation == "4-3-3")
	}

	@Test("terugkijken toont elk moment in de formatie van toen")
	func terugkijken() throws {
		var t = emptyState()
		t.players = positionsOf("4-4-2 diamond").map { Player(id: "p-" + $0.id, name: "Naam " + $0.id) }
		var w = wedstrijd("4-4-2 diamond")
		MatchEventActions.wisselFormatie(&w, nu: na(35), naar: "4-3-3")
		_ = MatchActions.finish(&w, nu: na(70))
		t.match = w
		#expect(MatchActions.archiveMatch(&t, nu: na(70)) != nil)
		let a = try #require(t.archive.first)
		let momenten = momentenVan(a, t.players)
		#expect(momenten.map { formatieVoor($0.lineup.keys, voorkeur: a.formation) } == ["4-4-2 diamond", "4-3-3"])
		#expect(momenten[1].tekst.contains("Naam TEN naar RB"))
		/* Ook na de server, die alleen de laatste formatie bewaart. */
		let team = "11111111-1111-4111-8111-111111111111"
		let terug = try #require(SyncModel.toestand(uit: SyncModel.alsTabellen(SyncModel.rijen(van: t, team: team)), team: team))
		let b = try #require(terug.archive.first)
		#expect(momentenVan(b, terug.players).map(\.lineup.count) == [11, 11])
		#expect(b.events.map(\.type) == a.events.map(\.type))
	}

	@Test("de plekken van elke formatie zijn uniek, zodat een opstelling zijn formatie verraadt")
	func plekkenUniek() {
		for format in FORMATS {
			let sets = format.formaties.map { Set(positionsOf($0.sleutel).map(\.id)) }
			#expect(Set(sets).count == sets.count, "\(format.name)")
		}
	}
}
