import StoreKit
import StoreKitTest
import XCTest
@testable import Blaadje

/// Het teamabonnement: kopen in de simulator, zonder App Store Connect
/// (Blaadje.storekit), en kijken wat er naar de server gaat.
@MainActor
final class AbonnementTests: XCTestCase {
    final class Server: @unchecked Sendable {
        private let slot = NSLock()
        private var _gemeld: [String] = []
        var gemeld: [String] { slot.withLock { _gemeld } }
        func meld(_ jws: String) -> Bool { slot.withLock { _gemeld.append(jws) }; return true }
    }

    private var sessie: SKTestSession!

    override func setUp() async throws {
        sessie = try SKTestSession(configurationFileNamed: "Blaadje")
        sessie.resetToDefaultState()
        sessie.disableDialogs = true
        sessie.clearTransactions()
    }

    /// Het midden van een JWS, als woordenboek.
    private func inhoud(_ jws: String) throws -> [String: Any] {
        var deel = jws.split(separator: ".")[1].replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while deel.count % 4 != 0 { deel += "=" }
        return try XCTUnwrap(JSONSerialization.jsonObject(with: try XCTUnwrap(Data(base64Encoded: deel))) as? [String: Any])
    }

    func testKopenGeeftHetTeamMeeEnMeldtHetBijDeServer() async throws {
        let server = Server()
        let abonnement = TeamAbonnement(opslag: leeg())
        abonnement.meld = { server.meld($0) }
        abonnement.haalStatus = { .init(aan: true, abonnementTot: Date().addingTimeInterval(200 * 86400)) }
        await abonnement.ververs()
        XCTAssertNotNil(abonnement.prijs, "het abonnement staat te koop")

        let team = "11111111-1111-4111-8111-111111111111"
        await abonnement.koop(team: team)

        let jws = try XCTUnwrap(server.gemeld.last)
        let aankoop = try inhoud(jws)
        XCTAssertEqual(aankoop["productId"] as? String, "app.blaadje.ios.teamseizoen")
        XCTAssertEqual((aankoop["appAccountToken"] as? String)?.lowercased(), team, "de server weet zo welk team het is")
        XCTAssertNotNil(aankoop["purchaseDate"], "de server rekent vanaf de aankoopdatum het seizoen uit")
        XCTAssertNil(abonnement.melding)
        XCTAssertEqual(abonnement.status?.aan, true)
    }

    func testHetProductBestaat() async throws {
        let producten = try await Product.products(for: ["app.blaadje.ios.teamseizoen"])
        XCTAssertEqual(producten.map(\.id), ["app.blaadje.ios.teamseizoen"])
        XCTAssertEqual(producten.first?.type, .nonRenewable, "een seizoen verlengt niet vanzelf")
    }

    func testZonderTeamWordtErNietsGekocht() async {
        let server = Server()
        let abonnement = TeamAbonnement(opslag: leeg())
        abonnement.meld = { server.meld($0) }
        await abonnement.ververs()
        await abonnement.koop(team: "geen-team")
        XCTAssertTrue(server.gemeld.isEmpty)
        XCTAssertNotNil(abonnement.melding)
    }

    /// Een eigen, lege opslag per keer.
    private func leeg() -> UserDefaults { UserDefaults(suiteName: "test-\(UUID().uuidString)")! }

    private func datum(_ s: String) -> Date { ISO8601DateFormatter().date(from: s)! }

    func testDeStandVanDeServer() throws {
        let s = try XCTUnwrap(Status.lees(Data(#"{"aan":true,"abonnement_tot":"2027-07-31T22:00:00+00:00","proef_gespeeld":3}"#.utf8)))
        XCTAssertEqual(s, Status(aan: true, abonnementTot: datum("2027-07-31T22:00:00Z"), gespeeld: 3))
    }

    func testVierWedstrijdenProberenEnDanKopen() {
        let a = TeamAbonnement(opslag: leeg())
        a.team = { "t1" }
        XCTAssertEqual(a.over, 4)
        a.gespeeld("even aangetikt", seconden: 30)
        XCTAssertEqual(a.over, 4, "korter dan tien minuten telt niet")
        for w in ["w1", "w2", "w3", "w3"] { a.gespeeld(w, seconden: 4200) }
        XCTAssertEqual(a.over, 1, "dezelfde wedstrijd telt één keer")
        XCTAssertEqual(a.stand(), "Proberen: nog 1 wedstrijd.")
        XCTAssertTrue(a.magBeginnen())
        a.gespeeld("w4", seconden: 4200)
        XCTAssertFalse(a.magBeginnen())
        XCTAssertEqual(a.stand(), "Je 4 proefwedstrijden zitten erop.")
    }

    func testDeTelefoonOnthoudtDeProefOokNaOpnieuwOpenen() {
        let opslag = leeg()
        let eerst = TeamAbonnement(opslag: opslag)
        // Zonder bereik is het team nog niet bekend; dat telt later gewoon mee.
        eerst.gespeeld("w1", seconden: 4200)
        eerst.team = { "t1" }
        for w in ["w2", "w3", "w4"] { eerst.gespeeld(w, seconden: 4200) }
        let daarna = TeamAbonnement(opslag: opslag)
        daarna.team = { "t1" }
        XCTAssertFalse(daarna.magBeginnen())
    }

    func testDeServerTeltOokWatEenAndereTelefoonSpeelde() async {
        let opslag = leeg()
        let a = TeamAbonnement(opslag: opslag)
        a.team = { "t1" }
        a.haalStatus = { .init(aan: false, abonnementTot: nil, gespeeld: 4) }
        await a.ververs()
        XCTAssertFalse(a.magBeginnen())

        // Langs de lijn zonder bereik: wat de server de vorige keer zei, geldt nog.
        let offline = TeamAbonnement(opslag: opslag)
        offline.team = { "t1" }
        XCTAssertFalse(offline.magBeginnen())
        offline.team = { "t2" }
        XCTAssertTrue(offline.magBeginnen(), "een ander team heeft zijn eigen proef")
    }

    func testWieGekochtHeeftKanOokZonderBereikBeginnen() async {
        let opslag = leeg()
        let a = TeamAbonnement(opslag: opslag)
        a.team = { "t1" }
        a.haalStatus = { .init(aan: true, abonnementTot: self.datum("2027-07-31T22:00:00Z"), gespeeld: 4) }
        await a.ververs()
        let offline = TeamAbonnement(opslag: opslag)
        offline.team = { "t1" }
        XCTAssertTrue(offline.magBeginnen(nu: datum("2027-03-01T12:00:00Z")))
        XCTAssertEqual(offline.stand(nu: datum("2027-03-01T12:00:00Z")), "Het team staat aan tot en met 31 juli 2027.")
        XCTAssertFalse(offline.magBeginnen(nu: datum("2027-08-02T12:00:00Z")), "een volgend seizoen koop je opnieuw")
    }

    func testEenAankoopTeltMeteenOokAlsDeServerHemNogNietHeeft() {
        let a = TeamAbonnement(opslag: leeg())
        a.team = { "t1" }
        for w in ["w1", "w2", "w3", "w4"] { a.gespeeld(w, seconden: 4200) }
        let op = datum("2027-01-15T12:00:00Z")
        a.onthoudAankoop(team: "t1", op: op)
        XCTAssertTrue(a.magBeginnen(nu: op))
        a.onthoudAankoop(team: "t1", op: op, ingetrokken: true)
        XCTAssertFalse(a.magBeginnen(nu: op), "terugbetaald is weer dicht")
    }

    func testEenSeizoenLooptTotEnMetJuliEnVanafMeiHetVolgende() {
        func tot(_ s: String) -> Date { TeamAbonnement.geldigTot(gekocht: datum(s)) }
        XCTAssertEqual(tot("2026-08-20T10:00:00Z"), datum("2027-07-31T22:00:00Z"))
        XCTAssertEqual(tot("2027-04-30T21:59:00Z"), datum("2027-07-31T22:00:00Z"))
        XCTAssertEqual(tot("2027-04-30T22:30:00Z"), datum("2028-07-31T22:00:00Z"), "1 mei in Nederland: het volgende seizoen")
    }

    func testJeKooptAlsHetTeamUitStaatEnVanafMeiHetVolgendeSeizoen() throws {
        let tot = try XCTUnwrap(ISO8601DateFormatter().date(from: "2027-07-31T22:00:00Z"))
        let f = ISO8601DateFormatter()
        XCTAssertTrue(Status(aan: false, abonnementTot: nil).kopen())
        XCTAssertFalse(Status(aan: true, abonnementTot: tot).kopen(nu: try XCTUnwrap(f.date(from: "2026-10-14T12:00:00Z"))))
        XCTAssertTrue(Status(aan: true, abonnementTot: tot).kopen(nu: try XCTUnwrap(f.date(from: "2027-05-01T12:00:00Z"))))
        XCTAssertTrue(Status(aan: false, abonnementTot: tot).kopen(nu: try XCTUnwrap(f.date(from: "2027-08-02T12:00:00Z"))))
    }

    private typealias Status = TeamAbonnement.Status
}
