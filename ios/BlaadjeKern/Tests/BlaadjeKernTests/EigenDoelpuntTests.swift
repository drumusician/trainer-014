import Testing
@testable import BlaadjeKern

/// De tegenstander schiet in zijn eigen doel: het telt voor ons, zonder maker.
@Suite("eigen doelpunt van de tegenstander")
struct EigenDoelpuntTests {
	private let aftrap = 1_760_000_000_000.0

	private func wedstrijd() -> Match {
		var w = Match(
			date: "2026-09-12", opponent: "Feyenoord", home: true, formation: "4-3-3",
			lineup: Lineup(positionsOf("4-3-3").map { ($0.id, "p-" + $0.id) }), bench: [])
		_ = ClockActions.toggleRunning(&w, nu: aftrap, vandaag: "2026-09-12")
		return w
	}

	@Test("telt in de stand, heeft geen maker, en is terug te draaien")
	func telt() {
		var w = wedstrijd()
		MatchEventActions.goal(&w, nu: aftrap + 600_000, spelerId: "p-SP", eigen: true)
		#expect(score(w) == Score(1, 0))
		#expect(w.events.last?.player == nil)
		#expect(w.events.last?.eigen == true)
		#expect(MatchEventActions.undoable(w) == "Eigen doelpunt")
		#expect(MatchEventActions.undoLast(&w))
		#expect(score(w) == Score(0, 0))
	}

	@Test("een gewoon doelpunt blijft zoals het was")
	func gewoon() {
		var w = wedstrijd()
		MatchEventActions.goal(&w, nu: aftrap + 600_000, spelerId: "p-SP")
		#expect(w.events.last?.eigen == nil)
		#expect(w.events.last?.player == "p-SP")
		#expect(w.events.last?.json.objectValue?["eigen"] == nil)
	}

	@Test("overleeft opslaan en inlezen")
	func json() throws {
		var w = wedstrijd()
		MatchEventActions.goal(&w, nu: aftrap + 600_000, spelerId: nil, eigen: true)
		let terug = try MatchEvent(json: w.events.last!.json)
		#expect(terug.eigen == true)
	}

	@Test("staat in het verslag, niet als speler, en telt niet voor een speler")
	func verslag() {
		var t = emptyState()
		t.players = [Player(id: "p-SP", name: "Sam")]
		var w = wedstrijd()
		MatchEventActions.goal(&w, nu: aftrap + 600_000, spelerId: nil, eigen: true)
		_ = MatchActions.finish(&w, nu: aftrap + 4_200_000)
		t.match = w
		#expect(MatchActions.archiveMatch(&t, nu: aftrap + 4_200_000) != nil)
		let a = t.archive[0]
		#expect(a.score == Score(1, 0))
		#expect(seasonTotals(t.archive, t.players).allSatisfy { $0.doelpunten == 0 })
		#expect(eventText(a.events[a.events.count - 2], t.players, a.names, a.parts ?? 2, a.formation).contains("Eigen doelpunt"))
	}

	@Test("naar de server en terug, en oude gebeurtenissen houden hun nummer")
	func sync() throws {
		let team = "11111111-1111-4111-8111-111111111111"
		var t = emptyState()
		t.players = [Player(id: "p-SP", name: "Sam")]
		var w = wedstrijd()
		MatchEventActions.goal(&w, nu: aftrap + 600_000, spelerId: "p-SP")
		MatchEventActions.goal(&w, nu: aftrap + 900_000, spelerId: nil, eigen: true)
		_ = MatchActions.finish(&w, nu: aftrap + 4_200_000)
		t.match = w
		_ = MatchActions.archiveMatch(&t, nu: aftrap + 4_200_000)
		let rijen = SyncModel.rijen(van: t, team: team)
		let eigen = rijen.filter { $0.tabel == "gebeurtenissen" && $0.kolommen["eigen"] == .getal(1) }
		#expect(eigen.count == 1)
		let gewoon = rijen.filter { $0.tabel == "gebeurtenissen" && $0.kolommen["soort"] == .tekst("doelpunt") && $0.kolommen["eigen"] == nil }
		#expect(gewoon.count == 1)
		let terug = try #require(SyncModel.toestand(uit: SyncModel.alsTabellen(rijen), team: team))
		let goals = terug.archive[0].events.filter { $0.type == .goal }
		#expect(goals.map(\.eigen) == [nil, true])
		#expect(goals.map(\.player) == [SyncModel.uuid("p-SP", team: team), nil])
	}
}
