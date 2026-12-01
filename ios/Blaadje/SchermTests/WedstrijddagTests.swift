import XCTest

/// Bedient de app zoals een trainer langs de lijn dat doet, van aftrap tot archief.
final class WedstrijddagTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    /// Schermafdrukken komen in de map uit PROEF_BEELDEN, als die gezet is.
    private func beeld(_ naam: String) {
        guard let map = ProcessInfo.processInfo.environment["PROEF_BEELDEN"] else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: map).appendingPathComponent("\(naam).png"))
    }

    func testEenWedstrijdVanAftrapTotArchief() {
        app.launchArguments = ["-proef-team"]
        app.launch()

        app.buttons["Nieuwe wedstrijd"].tap()
        let veld = app.textFields["Tegenstander"]
        XCTAssertTrue(veld.waitForExistence(timeout: 5))
        veld.typeText("Sparta")
        app.buttons["Begin"].tap()

        // Wie is er? Joep is ziek. Hij staat onderaan de lijst.
        XCTAssertTrue(app.buttons["Sem, aanwezig"].waitForExistence(timeout: 5))
        beeld("1-wie-is-er")
        app.swipeUp()
        XCTAssertTrue(app.buttons["Joep, aanwezig"].waitForExistence(timeout: 5))
        app.buttons["Joep, aanwezig"].tap()
        XCTAssertTrue(app.buttons["Joep, afwezig"].exists)
        XCTAssertTrue(app.staticTexts["13 van de 14 zijn er."].exists)
        app.buttons["Naar de opstelling"].tap()

        // De standaardopstelling staat er al; Joep zit niet op de bank.
        XCTAssertTrue(app.buttons["K: Sem"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Bank: Stijn"].exists)
        XCTAssertFalse(app.buttons["Bank: Joep"].exists)
        beeld("2-opstelling")
        app.buttons["Naar de wedstrijd"].tap()

        XCTAssertTrue(app.buttons["Aftrap"].waitForExistence(timeout: 5))
        beeld("3-voor-de-aftrap")
        app.buttons["Aftrap"].tap()
        XCTAssertTrue(app.buttons["Pauze"].waitForExistence(timeout: 5))

        // Een wissel: Thijs eruit, Stijn erin. Twee tikken.
        app.buttons["SP: Thijs"].tap()
        sleep(1)
        beeld("4-speler-gekozen")
        app.buttons["Bank: Stijn"].tap()
        XCTAssertTrue(app.buttons["SP: Stijn"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Bank: Thijs"].exists)

        // Een doelpunt van Ruben, zonder assist.
        app.buttons["Doelpunt"].tap()
        XCTAssertTrue(app.buttons["Weet ik niet"].waitForExistence(timeout: 5))
        beeld("4b-wie-scoorde")
        app.buttons["RB: Ruben"].tap()
        XCTAssertTrue(app.buttons["Geen assist"].waitForExistence(timeout: 5))
        app.buttons["Geen assist"].tap()
        XCTAssertTrue(app.staticTexts["1 – 0"].exists)

        // En een tegen, die we terugdraaien.
        app.buttons["Tegendoelpunt"].tap()
        XCTAssertTrue(app.staticTexts["1 – 1"].waitForExistence(timeout: 5))
        app.buttons["Tegendoelpunt terugdraaien"].tap()
        XCTAssertTrue(app.staticTexts["1 – 0"].waitForExistence(timeout: 5))
        beeld("5-tijdens-de-wedstrijd")

        // Twee plekken na elkaar: die ruilen.
        app.buttons["K: Sem"].tap()
        app.buttons["LV: Bram"].tap()
        XCTAssertTrue(app.buttons["K: Bram"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["LV: Sem"].exists)

        app.buttons["Meer opties"].tap()
        app.buttons["Wedstrijd afsluiten"].tap()
        app.buttons["Afsluiten"].tap()

        // Afgelopen: de uitslag, wie speelde, en wie er niet was.
        XCTAssertTrue(app.buttons["Bewaar in het archief"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["1 – 0"].exists)
        XCTAssertTrue(app.staticTexts["Stijn"].exists || app.staticTexts["Sem"].exists)
        beeld("6-afgelopen")
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Joep"].waitForExistence(timeout: 5), "wie er niet was hoort apart te staan")
        app.buttons["Bewaar in het archief"].tap()

        // Terug op het beginscherm, met het seizoen erbij.
        XCTAssertTrue(app.buttons["Nieuwe wedstrijd"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Dit seizoen"].exists)
        beeld("7-begin-na-afloop")
        app.tabBars.buttons["Seizoen"].tap()
        let bewaard = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "JO14-1 – Sparta")).firstMatch
        XCTAssertTrue(bewaard.waitForExistence(timeout: 5), "de bewaarde wedstrijd hoort bij Seizoen te staan")
        XCTAssertTrue(bewaard.label.contains("1 – 0"))
        beeld("8-seizoen")

        // Eén speler: Ruben scoorde, dat staat op zijn eigen pagina.
        app.buttons["Spelers"].tap()
        let ruben = app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", "Ruben")).firstMatch
        XCTAssertTrue(ruben.waitForExistence(timeout: 5))
        ruben.tap()
        XCTAssertTrue(app.staticTexts["doelpunt"].waitForExistence(timeout: 5), "Ruben scoorde één keer")
        XCTAssertTrue(app.staticTexts["Wedstrijden"].exists)
        beeld("8b-speler")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        // Om bij Ruben te komen is de lijst gescrold; de keuze staat bovenaan.
        app.swipeDown()
        app.swipeDown()
        let wedstrijden = app.segmentedControls.buttons["Wedstrijden"]
        XCTAssertTrue(wedstrijden.waitForExistence(timeout: 5))
        wedstrijden.tap()

        // Terugkijken, en een doelpunt bijwerken dat je langs de lijn miste.
        XCTAssertTrue(bewaard.waitForExistence(timeout: 5))
        bewaard.tap()
        XCTAssertTrue(app.buttons["Bijwerken"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["SP: Thijs"].exists, "de opstelling bij de aftrap hoort terug te rekenen te zijn")
        beeld("9-bewaard")
        app.buttons["Bijwerken"].tap()
        app.swipeUp()
        let minuut = app.textFields["Minuut"]
        XCTAssertTrue(minuut.waitForExistence(timeout: 5))
        minuut.tap()
        minuut.typeText("20")
        app.buttons["Tegen"].tap()
        beeld("9-bijwerken")
        app.buttons["Voeg doelpunt toe"].tap()
        app.swipeDown()
        app.swipeDown()
        XCTAssertTrue(app.staticTexts["1 – 1"].waitForExistence(timeout: 5), "de stand telt opnieuw na een doelpunt erbij")
    }

    func testDeKlokStaatBuitenDeApp() {
        app.launchArguments = ["-proef-team", "-proef-klok"]
        app.launch()

        app.buttons["Nieuwe wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Begin"].waitForExistence(timeout: 5))
        app.textFields["Tegenstander"].typeText("Sparta")
        app.buttons["Begin"].tap()
        app.buttons["Naar de opstelling"].tap()
        app.buttons["Naar de wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Aftrap"].waitForExistence(timeout: 5))
        app.buttons["Aftrap"].tap()
        app.buttons["Doelpunt"].tap()
        app.buttons["Weet ik niet"].tap()

        // De app uit beeld: de stand en de klok horen bovenin te blijven staan.
        XCUIDevice.shared.press(.home)
        let buiten = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let stand = buiten.staticTexts["1–0"]
        XCTAssertTrue(stand.waitForExistence(timeout: 10), "de stand hoort buiten de app zichtbaar te zijn")
        beeld("k1-eiland")
        stand.press(forDuration: 1.2)
        sleep(2)
        beeld("k2-eiland-open")

        // Terug in de app en afsluiten: dan hoort hij weg te zijn.
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.activate()
        XCTAssertTrue(app.buttons["Meer opties"].waitForExistence(timeout: 10))
        sleep(1)
        app.buttons["Meer opties"].tap()
        XCTAssertTrue(app.buttons["Wedstrijd afsluiten"].waitForExistence(timeout: 5))
        app.buttons["Wedstrijd afsluiten"].tap()
        app.buttons["Afsluiten"].tap()
        XCTAssertTrue(app.buttons["Bewaar in het archief"].waitForExistence(timeout: 5))
        XCUIDevice.shared.press(.home)
        sleep(2)
        XCTAssertFalse(buiten.staticTexts["1–0"].exists, "na het laatste fluitsignaal hoort de klok weg te zijn")
    }

    func testHetToetsenbordGaatWeerWeg() {
        app.launchArguments = ["-proef-team"]
        app.launch()

        app.tabBars.buttons["Team"].tap()
        let naam = app.textFields["Teamnaam"]
        XCTAssertTrue(naam.waitForExistence(timeout: 5))
        naam.tap()
        naam.typeText(" thuis")
        XCTAssertTrue(app.keyboards.firstMatch.exists)
        beeld("m1-toetsenbord")

        app.toolbars.buttons["Klaar"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "het toetsenbord hoort weg te kunnen")
        XCTAssertTrue(app.tabBars.buttons["Wedstrijd"].isHittable, "anders kom je niet meer bij de andere schermen")
        app.tabBars.buttons["Wedstrijd"].tap()
        XCTAssertTrue(app.staticTexts["JO14-1 thuis"].waitForExistence(timeout: 5), "de nieuwe naam staat bovenaan")
    }

    func testEenOuderVolgtMetDeLinkVanDeTrainer() {
        app.launchArguments = ["-proef-leeg"]
        app.launch()

        // Niet iedereen die de app opent is trainer.
        XCTAssertTrue(app.buttons["Ik heb een link"].waitForExistence(timeout: 5))
        beeld("v1-begin")
        app.buttons["Ik heb een link"].tap()
        let veld = app.textViews["Plak hier de link"].exists ? app.textViews["Plak hier de link"] : app.textFields["Plak hier de link"]
        XCTAssertTrue(veld.waitForExistence(timeout: 5))
        veld.tap()
        veld.typeText("https://blaadje.app/volg/?c=code-van-sem-0123456789")
        app.buttons["Volg"].tap()

        // Het scherm voor wie volgt: de wedstrijd van nu, wat er komt, en de trainingen.
        // Per wedstrijd de tegenstander, met thuis of uit eronder; de eigen teamnaam niet steeds opnieuw.
        XCTAssertTrue(app.staticTexts["Sparta"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Uit"].exists)
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label BEGINSWITH %@", "Feyenoord")).firstMatch.exists)
        beeld("v2-volgen")
        let gemist = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "afgemeld")).firstMatch
        XCTAssertTrue(gemist.waitForExistence(timeout: 5), "een gemiste training van het eigen kind hoort erop te staan")
        // Een ouder ziet geen tabs voor een team dat hij niet heeft.
        XCTAssertTrue(app.tabBars.buttons["Volgen"].exists)
        XCTAssertTrue(app.tabBars.buttons["Meer"].exists)
        XCTAssertFalse(app.tabBars.buttons["Seizoen"].exists)
    }

    func testHetProgrammaMetTaken() {
        app.launchArguments = ["-proef-team"]
        app.launch()

        // Een wedstrijd in het programma: vandaag, thuis tegen Ajax.
        XCTAssertTrue(app.buttons["Wedstrijd in het programma"].waitForExistence(timeout: 5))
        beeld("pr1-leeg")
        app.buttons["Wedstrijd in het programma"].tap()
        let veld = app.textFields["Tegenstander"]
        XCTAssertTrue(veld.waitForExistence(timeout: 5))
        veld.typeText("Ajax")
        app.buttons["Zet erin"].tap()

        // Hij staat op het beginscherm, en omdat het vandaag is, is hij de wedstrijd van vandaag.
        let rij = app.buttons.matching(identifier: "programma").firstMatch
        XCTAssertTrue(rij.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Thuis tegen Ajax"].exists)
        rij.tap()

        // Wie regelt wat: de limonade bij Noah, en een rijder erbij.
        let limonade = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Limonade")).firstMatch
        XCTAssertTrue(limonade.waitForExistence(timeout: 5))
        limonade.tap()
        XCTAssertTrue(app.buttons["Noah"].waitForExistence(timeout: 5))
        app.buttons["Noah"].tap()
        // Thuis: geen rijders, en de limonade begon open.
        XCTAssertFalse(app.buttons["Rijder erbij"].exists)
        // Thuis fluit een scheidsrechter van de club.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Fluiten")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Vereniging"].waitForExistence(timeout: 5))
        app.buttons["Vereniging"].tap()
        beeld("pr2-taken")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Limonade Noah")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Fluiten vereniging")).firstMatch.exists)
        beeld("pr3-begin")

        // Wie deed wat: Noah heeft de limonade een keer.
        app.buttons["Wie deed wat"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Taak")).firstMatch.waitForExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Taak")).firstMatch.tap()
        app.buttons["Limonade"].tap()
        XCTAssertTrue(app.staticTexts["Bram"].waitForExistence(timeout: 5))
        beeld("pr4-wie-deed-wat")
        // Minst vaak bovenaan: Noah, die al een keer had, staat onderaan.
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Noah, 1×"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        // Op de dag zelf: één tik, en het is de wedstrijd.
        app.buttons["Thuis tegen Ajax"].tap()
        XCTAssertTrue(app.buttons["Sem, aanwezig"].waitForExistence(timeout: 5))
        app.buttons["Naar de opstelling"].tap()
        XCTAssertTrue(app.buttons["Wie zat op de bank"].waitForExistence(timeout: 5))

        // Toch iemand afgemeld: vanaf de opstelling terug naar Wie is er?.
        app.navigationBars.buttons["Wie is er?"].tap()
        XCTAssertTrue(app.buttons["Noah, aanwezig"].waitForExistence(timeout: 5))
        app.buttons["Noah, aanwezig"].tap()
        XCTAssertTrue(app.buttons["Noah, afwezig"].waitForExistence(timeout: 5))
        app.buttons["Naar de opstelling"].tap()

        // Dicht vóór de aftrap: hij staat weer gewoon in het programma.
        app.navigationBars.buttons["Sluit"].tap()
        XCTAssertTrue(app.buttons["Thuis tegen Ajax"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Klaar voor de aftrap"].exists)

        // Weer open: meteen de opstelling, om nog te veranderen.
        app.buttons["Thuis tegen Ajax"].tap()
        XCTAssertTrue(app.buttons["Wie zat op de bank"].waitForExistence(timeout: 5))
    }

    func testEenOuderZietZijnTaken() {
        app.launchArguments = ["-proef-leeg", "-proef-teamlink"]
        app.launch()
        if app.tabBars.buttons["Volgen"].waitForExistence(timeout: 5) { app.tabBars.buttons["Volgen"].tap() }
        XCTAssertTrue(app.staticTexts["Noah · JO14-1"].waitForExistence(timeout: 5))
        // In de lijst alleen wat jullie doen en wat nog open is; tik erop voor de rest.
        let wedstrijd = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Jullie: limonade")).firstMatch
        XCTAssertTrue(wedstrijd.waitForExistence(timeout: 5), "de limonade is van Noah, dus van deze ouder")
        beeld("o1-taken")
        wedstrijd.tap()
        XCTAssertTrue(app.buttons["Kan niet"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Ik doe het"].exists, "de velddienst staat nog open")
        XCTAssertTrue(app.switches["Noah doet mee"].exists)
        XCTAssertFalse(app.buttons["Ik rijd"].exists, "thuis rijdt niemand")
        beeld("o2-wedstrijd")

        // Uit: Luuk rijdt al, en Noah is afgemeld.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let uit = app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "Noah kan niet")).firstMatch
        XCTAssertTrue(uit.waitForExistence(timeout: 5))
        uit.tap()
        XCTAssertTrue(app.buttons["Ik rijd"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Luuk"].exists)
        XCTAssertEqual(app.switches["Noah doet mee"].value as? String, "0")
        beeld("o3-uit")
    }

    func testHetEersteSchermVoorTrainerEnOuder() {
        app.launchArguments = ["-proef-welkom"]
        app.launch()
        XCTAssertTrue(app.buttons["Ik ben trainer"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.tabBars.firstMatch.exists, "zonder inloggen geen trainersschermen")
        beeld("w1-welkom")
        app.buttons["Ik ben trainer"].tap()
        XCTAssertTrue(app.textFields["Je e-mailadres"].waitForExistence(timeout: 5))
        app.buttons["Sluit"].tap()
        app.buttons["Ik volg een team"].tap()
        XCTAssertTrue(app.textFields["Plak hier de link"].waitForExistence(timeout: 5))
        beeld("w2-volgen")
    }

    func testNaDeProefVraagtEenNieuweWedstrijdHetSeizoen() {
        app.launchArguments = ["-proef-team", "-proef-abonnement"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Je 4 proefwedstrijden zitten erop."].waitForExistence(timeout: 5))
        beeld("k1-begin")
        app.buttons["Nieuwe wedstrijd"].tap()
        XCTAssertTrue(app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", "Koop dit seizoen")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.textFields["Tegenstander"].exists)
        beeld("k2-koopblad")
    }

    func testHetTeamabonnementStaatBijMeer() {
        app.launchArguments = ["-proef-team", "-proef-abonnement"]
        app.launch()
        app.tabBars.buttons["Meer"].tap()
        let tekst = app.staticTexts["Je 4 proefwedstrijden zitten erop."]
        XCTAssertTrue(tekst.waitForExistence(timeout: 5), "de proef is op")
        XCTAssertTrue(app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", "Koop dit seizoen")).firstMatch.exists)
        beeld("ab1-meer")

        // Bij Team: de drie stappen om ouders erbij te halen; inloggen is hier al gedaan.
        app.tabBars.buttons["Team"].tap()
        XCTAssertTrue(app.staticTexts["Zet het team aan"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons.containing(NSPredicate(format: "label CONTAINS %@", "€")).firstMatch.exists)
        XCTAssertFalse(app.buttons["Deel"].isEnabled, "delen kan pas als het team aanstaat")
        beeld("ab2-team")

        // Een speler: tik erop en je past alles aan op één plek.
        app.buttons.containing(NSPredicate(format: "label BEGINSWITH %@", "Sem")).firstMatch.tap()
        XCTAssertTrue(app.switches["Kan keepen"].waitForExistence(timeout: 5))
        beeld("ab3-speler")
    }

    func testEenTrainingBijhouden() {
        app.launchArguments = ["-proef-team"]
        app.launch()

        app.tabBars.buttons["Trainingen"].tap()
        beeld("t1-leeg")
        app.buttons["Training van vandaag"].tap()
        XCTAssertTrue(app.buttons["Sem, aanwezig"].waitForExistence(timeout: 5))
        app.buttons["Noah, aanwezig"].tap()
        XCTAssertTrue(app.buttons["Noah, afgemeld"].waitForExistence(timeout: 5))
        app.buttons["Luuk, aanwezig"].tap()
        app.buttons["Luuk, afgemeld"].tap()
        XCTAssertTrue(app.buttons["Luuk, niet gekomen"].waitForExistence(timeout: 5))
        beeld("t2-training")
        app.navigationBars.buttons.firstMatch.tap()

        let regel = app.staticTexts["12 aanwezig, 1 afgemeld, 1 niet gekomen"]
        XCTAssertTrue(regel.waitForExistence(timeout: 5), "de lijst hoort te tellen wie er was")
        beeld("t3-lijst")
    }

    func testEenWisselUitHetPlan() {
        app.launchArguments = ["-proef-team"]
        app.launch()

        app.buttons["Nieuwe wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Begin"].waitForExistence(timeout: 5))
        app.buttons["Begin"].tap()
        XCTAssertTrue(app.buttons["Naar de opstelling"].waitForExistence(timeout: 5))
        app.buttons["Naar de opstelling"].tap()

        // Vooraf: wie zat er al veel op de bank, en wat weten we al over de rust.
        XCTAssertTrue(app.buttons["Wie zat op de bank"].waitForExistence(timeout: 5))
        beeld("p1-opstelling")
        app.buttons["Wie zat op de bank"].tap()
        XCTAssertTrue(app.staticTexts["nu op de bank"].firstMatch.waitForExistence(timeout: 5))
        beeld("p2-bank")
        app.buttons["Klaar"].tap()

        app.buttons["Wisselplan"].tap()
        XCTAssertTrue(app.staticTexts["Nog niets gepland."].waitForExistence(timeout: 5))
        // In het rooster: in de kolom van de rust Thijs eruit, Stijn erin.
        beeld("p3-rooster")
        app.buttons["Thijs, Rust: speelt"].tap()
        app.buttons["Stijn, Rust: bank"].tap()
        XCTAssertTrue(app.buttons["Stijn, Rust: speelt"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Thijs, Rust: bank"].exists)
        XCTAssertTrue(app.buttons["Stijn, 53′: speelt"].exists, "hij blijft erin tot een volgende wissel")
        beeld("p3-plan")
        app.buttons["Klaar"].tap()

        app.buttons["Naar de wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Aftrap"].waitForExistence(timeout: 5))
        app.buttons["Aftrap"].tap()
        XCTAssertFalse(app.buttons["Wissel"].exists, "in minuut 0 hoef je nog niet te lezen wat er in de rust gebeurt")

        // Rust: nu staat de stap onder het veld, en één tik voert hem uit.
        app.buttons["Einde 1e helft"].tap()
        XCTAssertTrue(app.buttons["Wissel"].waitForExistence(timeout: 5))
        beeld("p4-rust")
        app.buttons["Wissel"].tap()
        XCTAssertTrue(app.buttons["SP: Stijn"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Bank: Thijs"].exists)
        XCTAssertFalse(app.buttons["Wissel"].exists, "een gedane stap hoort weg te zijn")
    }

    func testInDeRustAndersGaanStaan() {
        app.launchArguments = ["-proef-team"]
        app.launch()

        app.buttons["Nieuwe wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Begin"].waitForExistence(timeout: 5))
        app.buttons["Begin"].tap()
        XCTAssertTrue(app.buttons["Naar de opstelling"].waitForExistence(timeout: 5))
        app.buttons["Naar de opstelling"].tap()
        app.buttons["Naar de wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Aftrap"].waitForExistence(timeout: 5))
        app.buttons["Aftrap"].tap()
        app.buttons["Einde 1e helft"].tap()

        // Van 4-3-3 naar de ruit: de middelste zakt, de rechtsbuiten komt erachter.
        app.buttons["Meer opties"].tap()
        let formatie = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Formatie")).firstMatch
        XCTAssertTrue(formatie.waitForExistence(timeout: 5))
        beeld("f1-menu")
        formatie.tap()
        let ruit = app.buttons["4-4-2 diamond"]
        XCTAssertTrue(ruit.waitForExistence(timeout: 5))
        beeld("f2-keuze")
        ruit.tap()
        XCTAssertTrue(app.buttons["10: Ruben"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["VM: Jesse"].exists)
        XCTAssertTrue(app.buttons["Bank: Stijn"].exists, "niemand gaat eraf")
        beeld("f3-ruit")

        // Eén tik terug.
        app.buttons["Formatiewissel terugdraaien"].tap()
        XCTAssertTrue(app.buttons["RB: Ruben"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["10: Ruben"].exists)
    }

    func testPerOngelukDeHelftBeeindigd() {
        app.launchArguments = ["-proef-team"]
        app.launch()

        app.buttons["Nieuwe wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Begin"].waitForExistence(timeout: 5))
        app.buttons["Begin"].tap()
        XCTAssertTrue(app.buttons["Naar de opstelling"].waitForExistence(timeout: 5))
        app.buttons["Naar de opstelling"].tap()
        app.buttons["Naar de wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Aftrap"].waitForExistence(timeout: 5))
        app.buttons["Aftrap"].tap()
        app.buttons["Einde 1e helft"].tap()

        // De klok weer aangezet, en dan pas gezien dat het te vroeg was.
        app.buttons["Start 2e helft"].tap()
        XCTAssertTrue(app.buttons["Pauze"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Einde 1e helft"].exists)
        app.buttons["Einde 1e helft terugdraaien"].tap()
        let ja = app.buttons["Terugdraaien"]
        XCTAssertTrue(ja.waitForExistence(timeout: 5), "eerst even vragen")
        beeld("h1-vraag")
        ja.tap()
        XCTAssertTrue(app.buttons["Einde 1e helft"].waitForExistence(timeout: 5), "de eerste helft loopt weer")
        XCTAssertTrue(app.buttons["Pauze"].exists)
        beeld("h2-terug")
    }

    func testEigenDoelpuntVanDeTegenstander() {
        app.launchArguments = ["-proef-team"]
        app.launch()

        app.buttons["Nieuwe wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Begin"].waitForExistence(timeout: 5))
        app.buttons["Begin"].tap()
        XCTAssertTrue(app.buttons["Naar de opstelling"].waitForExistence(timeout: 5))
        app.buttons["Naar de opstelling"].tap()
        app.buttons["Naar de wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Aftrap"].waitForExistence(timeout: 5))
        app.buttons["Aftrap"].tap()

        app.buttons["Doelpunt"].tap()
        let eigen = app.buttons["Eigen doelpunt tegenstander"]
        XCTAssertTrue(eigen.waitForExistence(timeout: 5))
        beeld("e1-kiezen")
        eigen.tap()
        XCTAssertFalse(app.buttons["Geen assist"].exists, "bij een eigen doelpunt is er geen maker en dus ook geen assist")
        XCTAssertTrue(app.buttons["Eigen doelpunt terugdraaien"].waitForExistence(timeout: 5))
        beeld("e2-gescoord")
    }

    func testInvallerVanEenAnderTeam() {
        app.launchArguments = ["-proef-team"]
        app.launch()

        app.buttons["Nieuwe wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Begin"].waitForExistence(timeout: 5))
        app.buttons["Begin"].tap()
        XCTAssertTrue(app.buttons["Naar de opstelling"].waitForExistence(timeout: 5))
        app.buttons["Naar de opstelling"].tap()
        app.buttons["Naar de wedstrijd"].tap()
        XCTAssertTrue(app.buttons["Aftrap"].waitForExistence(timeout: 5))
        app.buttons["Aftrap"].tap()

        app.buttons["Meer opties"].tap()
        app.buttons["Invaller van een ander team"].tap()
        let naam = app.textFields["Naam"]
        XCTAssertTrue(naam.waitForExistence(timeout: 5))
        naam.typeText("Jens")
        beeld("g1-naam")
        app.buttons["Erbij"].tap()
        XCTAssertTrue(app.staticTexts["Jens"].waitForExistence(timeout: 5), "hij staat op de bank")
        beeld("g2-op-de-bank")
    }

    func testEenNieuwTeamOpzetten() {
        app.launchArguments = ["-proef-leeg"]
        app.launch()

        app.buttons["Aan de slag"].tap()
        let naam = app.textFields["Bijvoorbeeld JO14-1"]
        XCTAssertTrue(naam.waitForExistence(timeout: 5))
        naam.tap()
        naam.typeText("JO11-2")
        let namen = app.textViews["Eén naam per regel"].exists ? app.textViews["Eén naam per regel"] : app.textFields["Eén naam per regel"]
        namen.tap()
        namen.typeText("Anna\nBo\nCas\n")
        beeld("0-aan-de-slag")
        app.buttons["Klaar"].tap()

        XCTAssertTrue(app.buttons["Nieuwe wedstrijd"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["JO11-2"].exists)
        app.tabBars.buttons["Team"].tap()
        XCTAssertTrue(app.staticTexts["Anna"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Cas"].exists)
        beeld("0-team")
    }

    /// Langs elk tabblad, voor wie de schermen wil zien (met BEELDEN).
    func testEenRondjeDoorDeApp() {
        app.launchArguments = ["-proef-team"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Wedstrijd"].waitForExistence(timeout: 5))
        beeld("r1-wedstrijd")
        for (tab, naam) in [("Trainingen", "r2-trainingen"), ("Team", "r3-team"), ("Seizoen", "r4-seizoen"), ("Meer", "r5-meer")] {
            app.tabBars.buttons[tab].tap()
            sleep(1)
            beeld(naam)
        }
        app.swipeUp()
        sleep(1)
        beeld("r6-meer-onder")
    }

    /// De plaatjes voor blaadje.app: een lopende wedstrijd en het seizoen (met BEELDEN).
    func testSchermenVoorDeWebsite() {
        app.launchArguments = ["-proef-seizoen"]
        app.launch()
        XCTAssertTrue(app.buttons["Verder met de wedstrijd"].waitForExistence(timeout: 5))
        beeld("site-begin")
        app.buttons["Verder met de wedstrijd"].tap()
        sleep(2)
        beeld("site-wedstrijd")
        app.terminate()
        app.launchArguments = ["-proef-seizoen", "-proef-geen-wedstrijd"]
        app.launch()
        app.tabBars.buttons["Seizoen"].tap()
        app.buttons["Spelers"].tap()
        sleep(1)
        beeld("site-spelers")
        app.buttons["Wedstrijden"].tap()
        sleep(1)
        beeld("site-wedstrijden")
    }
}
