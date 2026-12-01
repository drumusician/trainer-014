/**
 * What happens during a match: substitutions, swaps, goals.
 *
 * Everything that changes the lineup also lands in the event list, and that is
 * not bookkeeping but the heart of it: playing time is derived from that list
 * and never typed in anywhere. Change the lineup without leaving an event
 * behind, and you rewrite the whole match retroactively.
 *
 * Before kick-off it is different: then you are simply picking a lineup, and
 * there is nothing yet to wind back to.
 */
public enum MatchEventActions {
	/** Put someone from the bench into a position. During a match that is a substitution. */
	@discardableResult
	public static func putOnPosition(_ w: inout Match, nu: Double, position: String, spelerId: String) -> Bool {
		let off = w.lineup[position]
		w.lineup[position] = spelerId
		w.bench = w.bench.filter { $0 != spelerId }
		if let off = off.gevuld {
			w.bench.append(off)
			if ClockActions.kickedOff(w) {
				ClockActions.log(&w, nu: nu, .substitution) {
					$0.off = off
					$0.on = spelerId
					$0.position = position
				}
			}
		}
		return true
	}

	@discardableResult
	public static func putOnPosition(_ w: inout Match?, nu: Double, position: String, spelerId: String) -> Bool {
		met(&w) { putOnPosition(&$0, nu: nu, position: position, spelerId: spelerId) }
	}

	/**
	 * Two players on the pitch swap positions. Recorded, because otherwise the time
	 * per position stops adding up.
	 */
	@discardableResult
	public static func ruil(_ w: inout Match, nu: Double, _ positionA: String, _ positionB: String) -> Bool {
		if positionA == positionB { return false }
		let a = w.lineup[positionA]
		let b = w.lineup[positionB]
		if a.gevuld == nil && b.gevuld == nil { return false }
		w.lineup[positionA] = b
		w.lineup[positionB] = a
		if ClockActions.kickedOff(w) {
			ClockActions.log(&w, nu: nu, .swap) {
				$0.positionA = positionA
				$0.positionB = positionB
				$0.playerA = a
				$0.playerB = b
			}
		}
		return true
	}

	@discardableResult
	public static func ruil(_ w: inout Match?, nu: Double, _ positionA: String, _ positionB: String) -> Bool {
		met(&w) { ruil(&$0, nu: nu, positionA, positionB) }
	}

	/**
	 * Play on in another formation of the same format. Everyone stays on the
	 * pitch; whoever gets another position is recorded as a swap with an empty
	 * position, so the time per position keeps adding up. Only this match changes,
	 * not the formation of the team.
	 */
	@discardableResult
	public static func wisselFormatie(_ w: inout Match, nu: Double, naar: String) -> Bool {
		guard !w.finished, naar != w.formation, formatiesNaast(w.formation).contains(where: { $0.sleutel == naar })
		else { return false }
		let zetten = verplaatsingen(w.lineup, w.formation, naar)
		w.formation = naar
		for z in zetten { ruil(&w, nu: nu, z.van, z.naar) }
		/* Before kick-off nothing refers to the old positions. */
		if !ClockActions.kickedOff(w) {
			for z in zetten where w.lineup[z.van] == nil { w.lineup.remove(z.van) }
		}
		return true
	}

	@discardableResult
	public static func wisselFormatie(_ w: inout Match?, nu: Double, naar: String) -> Bool {
		met(&w) { wisselFormatie(&$0, nu: nu, naar: naar) }
	}

	/* A move out of a position this formation does not have: part of a formation change. */
	private static func isFormatieStap(_ g: MatchEvent, _ formation: String) -> Bool {
		guard g.type == .swap, g.playerA != nil, g.playerB == nil, let van = g.positionA.gevuld else { return false }
		return !positionsOf(formation).contains { $0.id == van }
	}

	/** `eigen`: the opponent scored in his own net. It counts for us, with nobody as the scorer. */
	public static func goal(_ w: inout Match, nu: Double, spelerId: String?, eigen: Bool = false) {
		ClockActions.log(&w, nu: nu, .goal) {
			$0.player = eigen ? nil : spelerId
			$0.eigen = eigen ? true : nil
		}
	}

	public static func goal(_ w: inout Match?, nu: Double, spelerId: String?, eigen: Bool = false) {
		ClockActions.log(&w, nu: nu, .goal) {
			$0.player = eigen ? nil : spelerId
			$0.eigen = eigen ? true : nil
		}
	}

	public static func concede(_ w: inout Match, nu: Double) {
		ClockActions.log(&w, nu: nu, .conceded)
	}

	public static func concede(_ w: inout Match?, nu: Double) {
		ClockActions.log(&w, nu: nu, .conceded)
	}

	/** The assist on the last goal. May come later, may be skipped entirely. */
	@discardableResult
	public static func setAssist(_ w: inout Match, spelerId: String?) -> Bool {
		guard let i = w.events.lastIndex(where: { $0.type == .goal }) else { return false }
		w.events[i].assist = spelerId
		return true
	}

	@discardableResult
	public static func setAssist(_ w: inout Match?, spelerId: String?) -> Bool {
		met(&w) { setAssist(&$0, spelerId: spelerId) }
	}

	/** Tapped by mistake? The last action can be undone, as long as nothing came after it. */
	public static func undoable(_ w: Match?) -> String? {
		guard let w, let laatste = w.events.last else { return nil }
		if isFormatieStap(laatste, w.formation) { return "Formatiewissel" }
		switch laatste.type {
		case .goal: return laatste.eigen == true ? "Eigen doelpunt" : "Doelpunt"
		case .conceded: return "Tegendoelpunt"
		case .substitution: return "Wissel"
		/* A position swap too. Tap the player who scored and then the one who set it
		   up, and you have accidentally made a swap — that has to be undoable. */
		case .swap: return "Positiewissel"
		/* The end of a part is one tap too, right next to pause. */
		case .break: return w.finished ? nil : "Einde " + partName(laatste.part ?? 1, w.parts)
		default: return nil
		}
	}

	@discardableResult
	public static func undoLast(_ w: inout Match) -> Bool {
		guard undoable(w) != nil, let laatste = w.events.last else { return false }
		if isFormatieStap(laatste, w.formation) {
			/* All moves of the change go back in one tap. */
			let formation = w.formation
			while let g = w.events.last, g.t == laatste.t, isFormatieStap(g, formation) {
				ruilTerug(&w, g)
				w.events.removeLast()
			}
			w.formation = formatieVoor(w.lineup.positions.filter { w.lineup[$0].gevuld != nil }, voorkeur: formation)
			return true
		}
		if laatste.type == .break {
			/* As if the part never ended: back in it, and the clock counts on from
			   that moment. Had you paused the clock yourself, it stays as it is. */
			w.part = laatste.part ?? w.part
			w.inBreak = false
			if let since = w.breakSince {
				w.elapsed = laatste.t
				w.since = since
				w.running = true
			}
			w.breakSince = nil
		}
		if laatste.type == .substitution, let position = laatste.position.gevuld {
			w.lineup[position] = laatste.off
			w.bench = w.bench.filter { $0 != laatste.off }
			if let on = laatste.on.gevuld, !w.bench.contains(on) { w.bench.append(on) }
		}
		if laatste.type == .swap { ruilTerug(&w, laatste) }
		w.events.removeLast()
		return true
	}

	private static func ruilTerug(_ w: inout Match, _ g: MatchEvent) {
		guard let positionA = g.positionA.gevuld, let positionB = g.positionB.gevuld else { return }
		let a = w.lineup[positionA]
		w.lineup[positionA] = w.lineup[positionB]
		w.lineup[positionB] = a
	}

	@discardableResult
	public static func undoLast(_ w: inout Match?) -> Bool {
		met(&w) { undoLast(&$0) }
	}
}
