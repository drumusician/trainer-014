import Testing
@testable import BlaadjeKern

/// Per ongeluk "einde 1e helft": één keer terug, en er is geen seconde kwijt.
@Suite("een helft terugdraaien")
struct HelftTerugTests {
	private let aftrap = 1_760_000_000_000.0
	private func na(_ minuten: Double) -> Double { aftrap + minuten * 60_000 }

	private func wedstrijd(parts: Int = 2) -> Match {
		var w = Match(date: "2026-09-12", opponent: "Feyenoord", home: true, formation: "4-3-3", lineup: ["K": "p1"], parts: parts)
		_ = ClockActions.toggleRunning(&w, nu: aftrap, vandaag: "2026-09-12")
		return w
	}

	@Test("meteen terug: de klok loopt door alsof er niets gebeurd is")
	func meteen() {
		var w = wedstrijd()
		_ = ClockActions.togglePart(&w, nu: na(20), vandaag: "2026-09-12")
		#expect(MatchEventActions.undoable(w) == "Einde 1e helft")
		#expect(MatchEventActions.undoLast(&w))
		#expect(w.part == 1 && !w.inBreak && w.running)
		#expect(w.events.map(\.type) == [.start])
		#expect(elapsed(w, nu: na(25)) == 1500)
		#expect(ClockActions.canStartNextPart(w))
	}

	@Test("ook nadat de klok weer gestart is, en de echte rust komt daarna gewoon")
	func naHerstart() {
		var w = wedstrijd()
		_ = ClockActions.togglePart(&w, nu: na(20), vandaag: "2026-09-12")
		_ = ClockActions.togglePart(&w, nu: na(22), vandaag: "2026-09-12")
		#expect(w.part == 2)
		MatchEventActions.undoLast(&w)
		#expect(w.part == 1 && w.running)
		#expect(elapsed(w, nu: na(30)) == 1800)
		#expect(playingTimes(w, [], nu: na(30))["p1"] == 1800)
		_ = ClockActions.togglePart(&w, nu: na(35), vandaag: "2026-09-12")
		#expect(w.inBreak && w.part == 1)
		#expect(w.events.map(\.t) == [0, 2100])
	}

	@Test("stond de klok al stil, dan blijft hij stilstaan")
	func gepauzeerd() {
		var w = wedstrijd()
		_ = ClockActions.toggleRunning(&w, nu: na(10), vandaag: "2026-09-12")
		_ = ClockActions.togglePart(&w, nu: na(12), vandaag: "2026-09-12")
		MatchEventActions.undoLast(&w)
		#expect(!w.running && !w.inBreak && w.part == 1)
		#expect(elapsed(w, nu: na(30)) == 600)
	}

	@Test("bij kwarten ga je één kwart terug")
	func kwarten() {
		var w = wedstrijd(parts: 4)
		_ = ClockActions.togglePart(&w, nu: na(15), vandaag: "2026-09-12")
		_ = ClockActions.togglePart(&w, nu: na(17), vandaag: "2026-09-12")
		_ = ClockActions.togglePart(&w, nu: na(25), vandaag: "2026-09-12")
		#expect(MatchEventActions.undoable(w) == "Einde 2e kwart")
		MatchEventActions.undoLast(&w)
		#expect(w.part == 2 && w.running)
		#expect(elapsed(w, nu: na(27)) == 1500)
	}

	@Test("niet meer als de wedstrijd afgesloten is")
	func afgesloten() {
		var w = wedstrijd()
		_ = ClockActions.togglePart(&w, nu: na(35), vandaag: "2026-09-12")
		w.finished = true
		#expect(MatchEventActions.undoable(w) == nil)
	}

	@Test("het moment van drukken gaat mee naar de server en terug")
	func synchroon() throws {
		var t = emptyState()
		t.players = [Player(id: "p1", name: "Sem")]
		var w = wedstrijd()
		_ = ClockActions.togglePart(&w, nu: na(20), vandaag: "2026-09-12")
		t.match = w
		let team = "11111111-1111-4111-8111-111111111111"
		let terug = try #require(SyncModel.toestand(uit: SyncModel.alsTabellen(SyncModel.rijen(van: t, team: team)), team: team))
		#expect(terug.match?.breakSince == na(20))
		#expect(try Match(json: w.json) == w)
	}
}
