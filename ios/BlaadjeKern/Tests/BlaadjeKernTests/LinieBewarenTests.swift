import Testing
@testable import BlaadjeKern

/// Een speler die stopt blijft in oude wedstrijden in zijn linie staan.
@Suite("linie van een vertrokken speler")
struct LinieBewarenTests {
	private let team = "11111111-1111-4111-8111-111111111111"

	private func toestand() -> AppState {
		var t = emptyState()
		t.players = [Player(id: "p-1", name: "Simon", line: .A), Player(id: "p-2", name: "Max", line: .M)]
		var w = Match(
			date: "2026-09-27", opponent: "AFC", home: true, formation: "4-3-3",
			lineup: Lineup([("K", "p-2")]), bench: ["p-1"])
		_ = ClockActions.toggleRunning(&w, nu: 1_760_000_000_000, vandaag: "2026-09-27")
		_ = MatchActions.finish(&w, nu: 1_760_004_200_000)
		t.match = w
		_ = MatchActions.archiveMatch(&t, nu: 1_760_004_200_000)
		return t
	}

	@Test("verwijderen bewaart zijn linie in de wedstrijden waar hij in voorkwam")
	func bewaart() {
		var t = toestand()
		SquadActions.removePlayer(&t, t.players[0])
		#expect(t.players.count == 1)
		#expect(t.archive[0].lines?["p-1"] == "A")
		#expect(t.archive[0].lines?["p-2"] == nil)
	}

	@Test("zonder linie blijft het leeg")
	func zonder() {
		var t = toestand()
		t.players[0].line = .geen
		SquadActions.removePlayer(&t, t.players[0])
		#expect(t.archive[0].lines == nil)
	}

	@Test("overleeft opslaan en de server")
	func server() throws {
		var t = toestand()
		SquadActions.removePlayer(&t, t.players[0])
		let b = try ArchivedMatch(json: t.archive[0].json)
		#expect(b.lines?["p-1"] == "A")
		let rijen = SyncModel.rijen(van: t, team: team)
		let ver = try #require(SyncModel.toestand(uit: SyncModel.alsTabellen(rijen), team: team))
		#expect(ver.archive[0].lines?[SyncModel.uuid("p-1", team: team)] == "A")
		#expect(ver.players.map(\.name) == ["Max"])
	}
}
