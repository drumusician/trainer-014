import Testing
@testable import BlaadjeKern

/// Iemand van een ander team speelt één wedstrijd mee.
@Suite("invaller van een ander team")
struct InvallerTests {
	private let team = "11111111-1111-4111-8111-111111111111"
	private let aftrap = 1_760_000_000_000.0

	private func toestand() -> AppState {
		var t = emptyState()
		t.players = [Player(id: "p-1", name: "Max"), Player(id: "p-2", name: "Bo")]
		t.match = Match(
			date: "2026-09-27", opponent: "AFC", home: true, formation: "4-3-3",
			lineup: Lineup([("K", "p-1")]), bench: ["p-2"])
		return t
	}

	@Test("staat op de bank en speelt mee")
	func speeltMee() {
		var t = toestand()
		SquadActions.addGuest(&t, "  Jens ", nieuwId: { "gast-1" })
		#expect(t.players.last?.name == "Jens")
		#expect(t.players.last?.guest == true)
		#expect(t.match?.bench.contains("gast-1") == true)
		SquadActions.addGuest(&t, "   ", nieuwId: { "gast-2" })
		#expect(t.players.count == 3, "zonder naam geen gast")
	}

	@Test("na de wedstrijd is hij uit de selectie, en zijn speeltijd blijft staan")
	func wegNaAfloop() throws {
		var t = toestand()
		SquadActions.addGuest(&t, "Jens", nieuwId: { "gast-1" })
		var w = try #require(t.match)
		_ = ClockActions.toggleRunning(&w, nu: aftrap, vandaag: "2026-09-27")
		MatchEventActions.putOnPosition(&w, nu: aftrap + 600_000, position: "SP", spelerId: "gast-1")
		_ = MatchActions.finish(&w, nu: aftrap + 4_200_000)
		t.match = w
		#expect(MatchActions.archiveMatch(&t, nu: aftrap + 4_200_000) != nil)
		#expect(t.players.map(\.name) == ["Max", "Bo"])
		let a = t.archive[0]
		#expect(a.playingTime.first { $0.id == "gast-1" }?.seconds ?? 0 > 0)
		#expect(a.names?["gast-1"] == "Jens")
	}

	@Test("een wedstrijd die niet doorgaat laat geen gast achter")
	func niet() {
		var t = toestand()
		SquadActions.addGuest(&t, "Jens", nieuwId: { "gast-1" })
		SquadActions.removeGuests(&t)
		#expect(t.players.count == 2)
	}

	@Test("gaat mee naar de server als gast, en komt zo terug")
	func server() throws {
		var t = toestand()
		SquadActions.addGuest(&t, "Jens", nieuwId: { "gast-1" })
		let rijen = SyncModel.rijen(van: t, team: team)
		let gast = rijen.filter { $0.tabel == "spelers" && $0.kolommen["gast"] == .getal(1) }
		#expect(gast.count == 1)
		let anderen = rijen.filter { $0.tabel == "spelers" && $0.kolommen["gast"] == nil }
		#expect(anderen.count == 2, "de rest blijft zoals het was")
		let terug = try #require(SyncModel.toestand(uit: SyncModel.alsTabellen(rijen), team: team))
		#expect(terug.players.filter { $0.guest == true }.map(\.name) == ["Jens"])
	}
}
