import BlaadjeKern
import Foundation

/// Voor de tests die de app echt bedienen: een vaste beginstand in het geheugen,
/// zodat een test nooit iemands echte seizoen raakt en altijd hetzelfde ziet.
enum Proefstand {
    static var isProef: Bool { ProcessInfo.processInfo.arguments.contains { $0.hasPrefix("-proef-") } }
    /// De tests beginnen binnen; alleen met `-proef-welkom` zie je het eerste scherm.
    static var zonderInloggen: Bool { isProef && !ProcessInfo.processInfo.arguments.contains("-proef-welkom") }

    @MainActor
    static func model() -> AppModel {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-proef-klok") { Vergrendelklok.aan = true }
        if args.contains("-proef-leeg") || args.contains("-proef-welkom") { return AppModel(bestand: nil, toestand: emptyState()) }
        if args.contains("-proef-team") { return AppModel(bestand: nil, toestand: team()) }
        if args.contains("-proef-seizoen") { return AppModel(bestand: nil, toestand: seizoen()) }
        Vergrendelklok.aan = true
        return AppModel()
    }

    /// Met `-proef-volgt`: iemand die al een kind volgt, met een server die altijd hetzelfde antwoordt.
    @MainActor
    static func volgen() -> Volgen {
        guard isProef else { return Volgen() }
        let opslag = UserDefaults(suiteName: "proef-volgen-\(UUID().uuidString)")!
        if ProcessInfo.processInfo.arguments.contains("-proef-volgt") { opslag.set(["code-van-sem-0123456789"], forKey: "volgen.codes") }
        if ProcessInfo.processInfo.arguments.contains("-proef-teamlink") {
            opslag.set(["teamlink-jo14-0123456789"], forKey: "volgen.codes")
            opslag.set("proef-token-0123456789abcdef0123456789", forKey: "volgen.token")
        }
        let v = Volgen(verkeer: { functie, inhoud in
            if inhoud["p_code"]?.hasPrefix("teamlink-") == true {
                guard functie == "volgpagina" else { return Data("true".utf8) }
                return Data("""
                {"team":"JO14-1","kind":null,"mijn_kind":{"id":"p2","naam":"Noah"},"seizoen":"2026/27","trainingen":[],
                 "spelers":[{"id":"p1","naam":"Sem"},{"id":"p2","naam":"Noah"},{"id":"p3","naam":"Luuk"}],
                 "wedstrijden":[{"id":"w1","datum":"2026-10-25","aanvang":"10:30","tegenstander":"Ajax","thuis":true,"status":"gepland","voor":null,"tegen":null,
                   "taken":[{"id":"t1","soort":"limonade","wie":"Noah","van_mij":true},{"id":"t2","soort":"vlaggen","wie":"Sem","van_mij":false},
                            {"id":"t3","soort":"velddienst","wie":null,"van_mij":false}]},
                  {"id":"w2","datum":"2026-11-01","aanvang":null,"tegenstander":"PSV","thuis":false,"status":"gepland","voor":null,"tegen":null,
                   "kan_niet":true,"taken":[{"id":"t4","soort":"rijden","wie":"Luuk","van_mij":false}]}]}
                """.utf8)
            }
            guard functie == "volgpagina", inhoud["p_code"]?.hasPrefix("code-van-") == true else { return Data("null".utf8) }
            return Data("""
            {"team":"JO14-1","kind":"Sem","seizoen":"2026/27",
             "wedstrijden":[{"datum":"2026-09-05","tegenstander":"Excelsior","thuis":true,"status":"afgelopen","voor":3,"tegen":1},
                            {"datum":"2026-09-12","tegenstander":"Sparta","thuis":false,"status":"bezig","voor":1,"tegen":0},
                            {"datum":"2026-09-19","tegenstander":"Feyenoord","thuis":true,"status":"gepland","voor":null,"tegen":null}],
             "trainingen":[{"datum":"2026-09-01","status":"aanwezig"},{"datum":"2026-09-03","status":"afgemeld"}]}
            """.utf8)
        }, opslag: opslag)
        v.vraagMeldingen = {}
        return v
    }

    /// Met `-proef-abonnement`: een team waarvan de proef op is.
    static var abonnement: TeamAbonnement.Status? {
        guard ProcessInfo.processInfo.arguments.contains("-proef-abonnement") else { return nil }
        return TeamAbonnement.Status(aan: false, abonnementTot: nil, gespeeld: TeamAbonnement.proefWedstrijden)
    }

    static func team() -> AppState {
        var t = emptyState()
        t.teamName = "JO14-1"
        t.formation = "4-3-3"
        t.parts = 2
        t.minutesPerPart = 35
        let namen: [(String, FieldLine, Bool)] = [
            ("Sem", .geen, true), ("Noah", .V, false), ("Luuk", .V, false), ("Finn", .V, false), ("Bram", .V, false),
            ("Daan", .M, false), ("Jesse", .M, false), ("Milan", .M, false),
            ("Ruben", .A, false), ("Thijs", .A, false), ("Lars", .A, false),
            ("Stijn", .A, false), ("Tim", .M, false), ("Joep", .V, true),
        ]
        t.players = namen.enumerated().map { i, n in Player(id: "p\(i + 1)", name: n.0, line: n.1, keeper: n.2 ? true : nil) }
        let plekken = ["K", "RV", "CVr", "CVl", "LV", "MR", "MC", "ML", "RB", "SP", "LB"]
        t.defaultLineup = DefaultLineup(
            formation: "4-3-3",
            lineup: Lineup(plekken.enumerated().map { i, plek in (plek, "p\(i + 1)") }),
            bench: ["p12", "p13", "p14"]
        )
        return t
    }

    /// Met `-proef-seizoen`: het team van hierboven met een half seizoen erin en een
    /// wedstrijd die net loopt. Voor de schermafdrukken op blaadje.app; alles gaat
    /// via dezelfde acties als in de app, dus de speeltijd klopt echt.
    @MainActor
    static func seizoen(nu: Date = Date()) -> AppState {
        var t = team()
        let ms = nu.timeIntervalSince1970 * 1000
        let minuut = 60_000.0
        // Wedstrijden op zaterdag, trainingen op dinsdag, vanaf de laatste zaterdag terug.
        let weekdag = Calendar(identifier: .gregorian).component(.weekday, from: nu)
        let zaterdag = nu.addingTimeInterval(-Double(weekdag % 7) * 86_400)
        func dag(_ wekenTerug: Int, _ dagenEerder: Int = 0) -> String {
            AppModel.tekst(zaterdag.addingTimeInterval(-Double(wekenTerug * 7 + dagenEerder) * 86_400))
        }
        // (tegenstander, thuis, doelpunten: minuut, van ons, wie) en wie er wanneer in kwam.
        typealias Wissel = (minuut: Double, plek: String, in: String)
        let gespeeld: [(String, Bool, [(Double, Bool, String?)], [Wissel], [String])] = [
            ("Zeeburgia", true, [(12, true, "p9"), (31, false, nil), (58, true, "p10")],
             [(20, "SP", "p12"), (35, "MC", "p13"), (50, "LV", "p10")], []),
            ("AFC", false, [(8, false, nil), (40, true, "p7"), (66, true, "p12")],
             [(25, "RB", "p12"), (35, "RV", "p14"), (55, "ML", "p9")], ["p5"]),
            ("Diemen", true, [(22, true, "p11"), (47, true, "p6"), (61, false, nil), (69, true, "p13")],
             [(20, "LB", "p13"), (35, "CVr", "p12"), (52, "MR", "p11")], []),
            ("Waterwijk", false, [(15, false, nil), (55, false, nil)],
             [(18, "MC", "p12"), (35, "SP", "p13"), (50, "RV", "p7")], ["p13"]),
            ("Buitenveldert", true, [(5, true, "p10"), (33, true, "p9"), (44, false, nil)],
             [(22, "ML", "p14"), (35, "LB", "p12"), (54, "SP", "p8")], []),
            ("Ouder-Amstel", false, [(28, true, "p6"), (63, true, "p12")],
             [(17, "RV", "p12"), (35, "MR", "p13"), (48, "CVl", "p5")], ["p4"]),
        ]
        for (i, w) in gespeeld.enumerated() {
            let datum = dag(gespeeld.count - i)
            let begin = ms - Double(gespeeld.count - i) * 7 * 86_400_000
            MatchActions.nieuwe(&t, opponent: w.0, home: w.1, vandaag: datum)
            for afwezig in w.4 { MatchActions.setAbsent(&t, spelerId: afwezig, absent: true) }
            ClockActions.toggleRunning(&t.match, nu: begin, vandaag: datum)
            var gebeurd: [(Double, () -> Void)] = []
            for g in w.2 {
                let op = begin + g.0 * minuut + (g.0 > 35 ? 10 * minuut : 0)
                gebeurd.append((op, { if g.1 { MatchEventActions.goal(&t.match, nu: op, spelerId: g.2) } else { MatchEventActions.concede(&t.match, nu: op) } }))
            }
            for x in w.3 {
                let op = begin + x.minuut * minuut + (x.minuut >= 35 ? 10 * minuut : 0)
                gebeurd.append((op, {
                    guard let m = t.match, m.bench.contains(x.in) else { return }
                    MatchEventActions.putOnPosition(&t.match, nu: op, position: x.plek, spelerId: x.in)
                }))
            }
            let rust = begin + 35 * minuut
            gebeurd.append((rust, { ClockActions.togglePart(&t.match, nu: rust, vandaag: datum) }))
            gebeurd.append((rust + 10 * minuut, { ClockActions.togglePart(&t.match, nu: rust + 10 * minuut, vandaag: datum) }))
            for (_, doe) in gebeurd.sorted(by: { $0.0 < $1.0 }) { doe() }
            let eind = begin + 80 * minuut
            MatchActions.finish(&t.match, nu: eind)
            MatchActions.archiveMatch(&t, nu: eind)
            t.match = nil
        }

        // Elke week een training, met af en toe iemand afgemeld of niet gekomen.
        for week in (1...8).reversed() {
            let training = TrainingActions.newTraining(&t, vandaag: dag(week - 1, 4), nieuwId: { "t\(week)" })
            for (n, speler) in ["p3", "p8", "p12", "p5", "p13", "p2", "p11", "p14"].enumerated() where (n + week) % 3 == 0 {
                TrainingActions.cycleAttendance(&t, trainingId: training.id, speler)
                if (n + week) % 2 == 0 { TrainingActions.cycleAttendance(&t, trainingId: training.id, speler) }
            }
        }

        if ProcessInfo.processInfo.arguments.contains("-proef-geen-wedstrijd") { return t }
        // Vandaag: 23 minuten gespeeld, één wissel gedaan, 1-0 voor.
        let vandaag = AppModel.tekst(nu)
        let begin = ms - 23 * minuut
        MatchActions.nieuwe(&t, opponent: "Sparta", home: true, vandaag: vandaag)
        ClockActions.toggleRunning(&t.match, nu: begin, vandaag: vandaag)
        MatchEventActions.goal(&t.match, nu: begin + 14 * minuut, spelerId: "p9")
        MatchEventActions.putOnPosition(&t.match, nu: begin + 18 * minuut, position: "SP", spelerId: "p12")
        return t
    }
}
