import XCTest

final class Essais: XCTestCase {
    private func app(_ page: String = "accueil", _ env: [String: String] = [:]) -> XCUIApplication {
        let a = XCUIApplication()
        a.launchArguments = ["-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR"]
        a.launchEnvironment = env.merging(["SUIVI_PAGE": page]) { x, _ in x }
        a.launch()
        XCTAssertTrue(a.webViews.firstMatch.waitForExistence(timeout: 30))
        return a
    }
    private func photo(_ n: String) {
        let d = XCUIScreen.main.screenshot().pngRepresentation
        try? FileManager.default.createDirectory(atPath: "/tmp/captures", withIntermediateDirectories: true)
        try? d.write(to: URL(fileURLWithPath: "/tmp/captures/\(n).png"))
        let p = XCTAttachment(data: d, uniformTypeIdentifier: "public.png"); p.name = n; p.lifetime = .keepAlways; add(p)
    }
    private func contient(_ a: XCUIApplication, _ t: String) -> XCUIElement {
        a.webViews.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", t)).firstMatch
    }
    override func setUp() { continueAfterFailure = false }

    /// 1. Premier lancement, puis connexion à Santé avec des données inventées.
    func testA_Sante() throws {
        var a = app("accueil", ["SUIVI_GRAINES": "1"])
        XCTAssertTrue(contient(a, "Bienvenue").waitForExistence(timeout: 15))
        sleep(1); photo("01-bienvenue")
        a.webViews.buttons["Plus tard"].tap()
        sleep(1); photo("02-vide")
        a.webViews.buttons["Réglages"].tap()
        let b = a.webViews.buttons["Connecter Apple Santé"]
        XCTAssertTrue(b.waitForExistence(timeout: 10))
        var k = 0
        while !b.isHittable && k < 8 { a.swipeUp(); k += 1 }
        photo("03-reglages")
        b.tap(); sleep(4); photo("04-autorisation")
        // la feuille d'Apple : tout activer, puis autoriser (deux pages : écriture d'essai et lecture)
        for i in 0..<4 {
            let tout = a.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", ["Turn On All", "Tout activer", "Activer tout"])).firstMatch
            if tout.waitForExistence(timeout: 6) { tout.tap(); sleep(1) }
            photo("05-autorisation-\(i)")
            let ok = a.buttons.matching(NSPredicate(format: "label IN %@", ["Allow", "Autoriser", "Next", "Suivant", "Continue", "Continuer"])).firstMatch
            guard ok.waitForExistence(timeout: 4) else { break }
            ok.tap(); sleep(2)
        }
        if !contient(a, "Synchroniser maintenant").waitForExistence(timeout: 40) { print(a.debugDescription); photo("06-echec"); XCTFail("synchro non terminée") }
        photo("06-synchro")
        a.terminate()
        // relance : les données doivent être toujours là, et la synchro silencieuse doit passer
        a = app("sommeil", ["SUIVI_GRAINES": "1"]); sleep(5); photo("07-sommeil")
        XCTAssertFalse(contient(a, "Aucune nuit récente").exists)
        a.terminate()
        a = app("seances"); sleep(3); photo("08-seances")
        XCTAssertTrue(contient(a, "Marche sur tapis").waitForExistence(timeout: 10))
        a.terminate()
        a = app("poids"); sleep(3); photo("09-poids")
        XCTAssertTrue(contient(a, "Me peser").waitForExistence(timeout: 10))
    }

    /// 2. Clavier, export et sauvegarde.
    func testB_Saisie() throws {
        var a = app("nutrition")
        let champ = a.webViews.textViews.firstMatch.exists ? a.webViews.textViews.firstMatch : a.webViews.textFields.firstMatch
        XCTAssertTrue(champ.waitForExistence(timeout: 10))
        champ.tap(); sleep(1); champ.typeText("150 g de riz"); sleep(2); photo("10-clavier")
        let clavier = a.keyboards.firstMatch
        if clavier.exists { XCTAssertLessThan(champ.frame.maxY, clavier.frame.minY, "champ caché par le clavier") }
        champ.typeText("\n"); sleep(2); photo("11-repas")
        a.terminate()
        a = app("nutrition"); sleep(2)
        XCTAssertTrue(contient(a, "Riz").waitForExistence(timeout: 10), "repas perdu après relance"); photo("12-relance")
        a.terminate()
        a = app("reglages")
        let e = a.webViews.buttons.matching(NSPredicate(format: "label CONTAINS 'Exporter'")).firstMatch
        XCTAssertTrue(e.waitForExistence(timeout: 10))
        var k = 0
        while !e.isHittable && k < 10 { a.swipeUp(); k += 1 }
        e.tap(); sleep(4); photo("13-export")
        XCTAssertTrue(a.otherElements["ActivityListView"].waitForExistence(timeout: 10) || a.collectionViews.firstMatch.exists)
    }

    /// 3. Toutes les pages avec la démonstration (app réinstallée avant).
    func testC_Pages() throws {
        for p in ["accueil", "poids", "nutrition", "sport", "seances", "passeport", "coeur", "sommeil", "progression", "reglages"] {
            let a = app(p, ["SUIVI_DEMO": "1"])
            sleep(3); photo("p-\(p)")
            if p == "poids" || p == "accueil" { a.swipeUp(); sleep(1); photo("p-\(p)-2"); a.swipeUp(); sleep(1); photo("p-\(p)-3"); a.swipeUp(); sleep(1); photo("p-\(p)-4") }
            a.terminate()
        }
    }
}
