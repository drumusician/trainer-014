import Foundation
import Observation
import StoreKit

/// Vier wedstrijden proberen, en daarna het teamseizoen: één aankoop via Apple
/// zet het team aan tot 31 juli, voor alle ouders. Het verlengt niet vanzelf; elk
/// seizoen koopt iemand het opnieuw.
///
/// Zonder seizoen en na de proef begint de app geen nieuwe wedstrijd. Een
/// wedstrijd die al klaarstaat of loopt, raakt dit nooit. Omdat het bereik langs
/// de lijn wegvalt, onthoudt de telefoon zelf wat de server het laatst zei, wat
/// er hier gespeeld is en wat er hier gekocht is.
///
/// De app geeft bij het kopen het team mee (`appAccountToken`), zodat de server
/// weet welk team het is zonder te weten wie er betaalde. De server kijkt de
/// handtekening van Apple na en rekent uit tot wanneer het geldt
/// (supabase/functions/abonnement); een terugbetaling hoort hij van Apple zelf.
@MainActor
@Observable
final class TeamAbonnement {
    static let product = "app.blaadje.ios.teamseizoen"

    /// In de schermtests: doen alsof er een ingelogd team is.
    static var proef: Bool { ProcessInfo.processInfo.arguments.contains("-proef-abonnement") }

    /// Zoveel wedstrijden probeer je. Op de server net zo (supabase/abonnement.sql).
    static let proefWedstrijden = 4
    /// Korter dan dit telt een wedstrijd niet: even aangetikt is niet gespeeld.
    static let minstensSeconden: Double = 600

    struct Status: Equatable, Codable {
        var aan: Bool
        var abonnementTot: Date?
        /// Hoeveel proefwedstrijden de server van dit team telt.
        var gespeeld = 0

        /// Wat `team_status` teruggeeft.
        static func lees(_ data: Data) -> Status? {
            guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let aan = o["aan"] as? Bool else { return nil }
            func datum(_ k: String) -> Date? {
                guard let s = o[k] as? String else { return nil }
                let f = ISO8601DateFormatter()
                f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                return f.date(from: s) ?? ISO8601DateFormatter().date(from: s)
            }
            return Status(aan: aan, abonnementTot: datum("abonnement_tot"), gespeeld: o["proef_gespeeld"] as? Int ?? 0)
        }

        /// Is er een seizoen gekocht dat nu loopt?
        func gekocht(nu: Date = Date()) -> Bool {
            abonnementTot.map { $0 > nu } ?? false
        }

        /// Kopen kan als het team uit staat, en vanaf mei voor het volgende seizoen.
        func kopen(nu: Date = Date()) -> Bool {
            guard let tot = abonnementTot, tot > nu else { return true }
            return tot.timeIntervalSince(nu) < 100 * 86400
        }
    }

    private(set) var status: Status?
    private(set) var prijs: String?
    private(set) var bezig = false
    private(set) var melding: String?

    /// Wedstrijden die op deze telefoon gespeeld zijn, per team.
    private var hier: [String: [String]] {
        didSet { opslag.set(hier, forKey: "proef.wedstrijden") }
    }
    /// Tot wanneer er op deze telefoon gekocht is, per team: voor als de server
    /// het nog niet weet. Wie betaald heeft staat nooit voor een dichte deur.
    private var hierGekocht: [String: Date] {
        didSet { opslag.set(hierGekocht, forKey: "seizoen.gekocht") }
    }

    @ObservationIgnored private let opslag: UserDefaults
    /// Het team van dit toestel, als dat bekend is. In tests iets anders.
    @ObservationIgnored var team: () -> String? = { nil }

    init(opslag: UserDefaults = .standard) {
        self.opslag = opslag
        hier = opslag.dictionary(forKey: "proef.wedstrijden") as? [String: [String]] ?? [:]
        hierGekocht = opslag.dictionary(forKey: "seizoen.gekocht") as? [String: Date] ?? [:]
    }

    private var sleutel: String { team() ?? "" }

    /// Wat de server het laatst zei; zonder bereik wat hij de vorige keer zei.
    private var bekend: Status? {
        status ?? opslag.data(forKey: "seizoen.status.\(sleutel)").flatMap { try? JSONDecoder().decode(Status.self, from: $0) }
    }

    /// Een wedstrijd die bewaard is. Telt hij mee voor de proef, dan onthouden we hem.
    func gespeeld(_ wedstrijd: String, seconden: Double) {
        guard seconden >= Self.minstensSeconden, !(hier[sleutel]?.contains(wedstrijd) ?? false) else { return }
        hier[sleutel, default: []].append(wedstrijd)
    }

    /// Hoeveel proefwedstrijden er nog zijn.
    var over: Int {
        // Wat gespeeld is voordat het team bekend was (zonder bereik) telt ook.
        let los = sleutel.isEmpty ? 0 : hier[""]?.count ?? 0
        return max(0, Self.proefWedstrijden - max(bekend?.gespeeld ?? 0, (hier[sleutel]?.count ?? 0) + los))
    }

    /// Is er een seizoen gekocht dat nu loopt?
    func gekocht(nu: Date = Date()) -> Bool {
        if bekend?.gekocht(nu: nu) == true { return true }
        return hierGekocht[sleutel].map { $0 > nu } ?? false
    }

    /// Mag er een nieuwe wedstrijd beginnen?
    func magBeginnen(nu: Date = Date()) -> Bool {
        gekocht(nu: nu) || over > 0
    }

    /// In woorden, voor bij Meer en op het beginscherm.
    func stand(nu: Date = Date()) -> String {
        if let tot = bekend?.abonnementTot ?? hierGekocht[sleutel], tot > nu {
            let f = DateFormatter()
            f.locale = Locale(identifier: "nl_NL")
            f.dateFormat = "d MMMM yyyy"
            // Tot en met 31 juli: op de server is het 1 augustus, 0:00.
            return "Het team staat aan tot en met \(f.string(from: tot.addingTimeInterval(-1)))."
        }
        switch over {
        case 0: return "Je \(Self.proefWedstrijden) proefwedstrijden zitten erop."
        case 1: return "Proberen: nog 1 wedstrijd."
        default: return "Proberen: nog \(over) wedstrijden."
        }
    }

    /// Tot wanneer een seizoen geldt dat nu gekocht is: 1 augustus, en vanaf mei
    /// dat van het jaar erna. Hetzelfde als `verwerk.ts` op de server.
    static func geldigTot(gekocht: Date) -> Date {
        var kalender = Calendar(identifier: .gregorian)
        kalender.timeZone = TimeZone(identifier: "Europe/Amsterdam")!
        let d = kalender.dateComponents([.year, .month], from: gekocht)
        let jaar = d.month! >= 5 ? d.year! + 1 : d.year!
        return kalender.date(from: DateComponents(year: jaar, month: 8, day: 1))!
    }

    /// Apple bevestigde een aankoop (of trok hem in) voor een team.
    func onthoudAankoop(team: String, op: Date, ingetrokken: Bool = false) {
        let tot = Self.geldigTot(gekocht: op)
        if ingetrokken {
            if hierGekocht[team] == tot { hierGekocht[team] = nil }
        } else {
            hierGekocht[team] = max(tot, hierGekocht[team] ?? tot)
        }
    }

    private func onthoud(_ t: Transaction) {
        guard let uuid = t.appAccountToken else { return }
        onthoudAankoop(team: uuid.uuidString.lowercased(), op: t.purchaseDate, ingetrokken: t.revocationDate != nil)
    }

    @ObservationIgnored private var aanbod: Product?
    @ObservationIgnored private var luisteraar: Task<Void, Never>?
    /// De stand van het team ophalen, en een aankoop melden bij de server. In tests iets anders.
    @ObservationIgnored var haalStatus: () async -> Status? = { nil }
    @ObservationIgnored var meld: @Sendable (String) async -> Bool = { await Account.meldAankoop($0) }

    /// Bij het openen: luisteren naar wat Apple later nog stuurt, en wat er al
    /// gekocht is opnieuw aan de server geven (een verlenging die de server nog
    /// niet had, staat er dan alsnog).
    func start() {
        luisteraar?.cancel()
        luisteraar = Task { [weak self, meld] in
            for await uitkomst in Transaction.updates {
                guard case .verified(let t) = uitkomst, t.productID == Self.product else { continue }
                self?.onthoud(t)
                _ = await meld(uitkomst.jwsRepresentation)
                await t.finish()
            }
        }
        Task { [weak self, meld] in
            for await uitkomst in Transaction.currentEntitlements {
                guard case .verified(let t) = uitkomst, t.productID == Self.product else { continue }
                self?.onthoud(t)
                _ = await meld(uitkomst.jwsRepresentation)
            }
        }
    }

    func ververs() async {
        let van = sleutel
        let nieuw = await haalStatus()
        // Intussen een ander team: dan hoort dit antwoord er niet meer bij.
        guard van == sleutel else { return }
        status = nieuw
        if let nieuw, let data = try? JSONEncoder().encode(nieuw) { opslag.set(data, forKey: "seizoen.status.\(van)") }
        if aanbod == nil {
            aanbod = try? await Product.products(for: [Self.product]).first
            prijs = aanbod?.displayPrice
        }
    }

    /// Kopen voor dit team.
    func koop(team: String) async {
        guard let aanbod, let teamUUID = UUID(uuidString: team) else {
            melding = "Het seizoen is nu niet te koop. Heb je bereik?"
            return
        }
        bezig = true
        defer { bezig = false }
        do {
            switch try await aanbod.purchase(options: [.appAccountToken(teamUUID)]) {
            case .success(let uitkomst):
                guard case .verified(let t) = uitkomst else {
                    melding = "Apple kon de aankoop niet bevestigen."
                    return
                }
                onthoud(t)
                let gelukt = await meld(uitkomst.jwsRepresentation)
                await t.finish()
                melding = gelukt ? nil : "Gekocht, maar het team aanzetten lukte nog niet. Tik zo op Herstel een aankoop om het opnieuw te proberen."
                await ververs()
            case .pending:
                melding = "De aankoop wacht op goedkeuring, bijvoorbeeld van een ouder."
            case .userCancelled:
                melding = nil
            @unknown default:
                melding = nil
            }
        } catch {
            melding = "Kopen lukte niet. Probeer het nog eens."
        }
    }

    /// Wie al gekocht had (andere telefoon, opnieuw geïnstalleerd).
    func herstel() async {
        bezig = true
        defer { bezig = false }
        try? await AppStore.sync()
        for await uitkomst in Transaction.currentEntitlements {
            guard case .verified(let t) = uitkomst, t.productID == Self.product else { continue }
            onthoud(t)
            _ = await meld(uitkomst.jwsRepresentation)
        }
        await ververs()
    }
}
