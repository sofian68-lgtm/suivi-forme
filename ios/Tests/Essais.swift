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
        a.webViews.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", t)).firstMatch
    }
    /// Le Mac d'essai est lent : attendre que la page soit vraiment dessinée.
    private func peinte(_ a: XCUIApplication) {
        let e = a.webViews.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Accueil' OR label CONTAINS 'Bienvenue'")).firstMatch
        XCTAssertTrue(e.waitForExistence(timeout: 90), "page vide")
        sleep(4)
    }
    /// La feuille d'Apple : tout activer, puis autoriser (deux pages : écriture d'essai et lecture).
    /// Selon la version d'iOS, elle appartient à l'app ou à un service à part.
    private func autoriser(_ a: XCUIApplication) -> Bool {
        let hotes = [a, XCUIApplication(bundleIdentifier: "com.apple.HealthPrivacyService")]
        let tous = NSPredicate(format: "label IN %@", ["Turn On All", "Tout activer", "Activer tout", "Activer toutes les catégories"])
        let oui = NSPredicate(format: "label IN %@", ["Allow", "Autoriser", "Next", "Suivant", "Continue", "Continuer"])
        var vu = false, vide = 0, i = 0
        while vide < 12 && i < 40 {
            i += 1
            var fait = false
            for h in hotes where h.state == .runningForeground || h === a {
                let t = h.descendants(matching: .any).matching(tous).firstMatch
                if t.exists && t.isHittable { t.tap(); sleep(2); fait = true }
                let b = h.buttons.matching(oui).firstMatch
                if b.exists && b.isHittable && b.isEnabled { photo("05-autorisation-\(i)"); b.tap(); sleep(3); fait = true }
                if fait { break }
            }
            if fait { vu = true; vide = 0 } else { vide += 1; if vu && vide > 3 { break }; sleep(4) }
        }
        return vu
    }
    override func setUp() { continueAfterFailure = false }

    /// 1. Premier lancement, puis connexion à Santé avec des données inventées.
    func testA_Sante() throws {
        var a = app("accueil", ["SUIVI_GRAINES": "1"])
        XCTAssertTrue(contient(a, "Bienvenue").waitForExistence(timeout: 90))
        sleep(12); photo("01-bienvenue")
        XCTAssertFalse(a.keyboards.firstMatch.exists, "clavier ouvert tout seul")
        a.webViews.buttons["Plus tard"].tap()
        XCTAssertTrue(a.webViews.buttons["Réglages"].waitForExistence(timeout: 30), "accueil non atteint")
        // l'autorisation doit se présenter toute seule
        sleep(12); photo("04-autorisation")
        if !autoriser(a) {
            // jamais apparue : passer par le bouton des Réglages
            a.webViews.buttons["Réglages"].tap(); sleep(3)
            let c = a.webViews.buttons["Connecter Apple Santé"]
            if c.exists { c.tap(); sleep(12); photo("05-bouton"); _ = autoriser(a) }
        } else { a.webViews.buttons["Réglages"].tap() }
        if !contient(a, "Synchroniser maintenant").waitForExistence(timeout: 120) { print(a.debugDescription); photo("06-echec"); XCTFail("synchro non terminée") }
        photo("06-synchro")
        a.terminate()
        // relance : les données doivent être toujours là, et la synchro silencieuse doit passer
        a = app("sommeil", ["SUIVI_GRAINES": "1"]); peinte(a); photo("07-sommeil")
        XCTAssertFalse(contient(a, "Aucune nuit récente").exists)
        a.terminate()
        a = app("seances"); peinte(a); photo("08-seances")
        XCTAssertTrue(contient(a, "Marche sur tapis").waitForExistence(timeout: 60))
        a.terminate()
        a = app("poids"); peinte(a); photo("09-poids")
        XCTAssertTrue(contient(a, "Me peser").waitForExistence(timeout: 60))
    }

    /// 2. Clavier, export et sauvegarde.
    func testB_Saisie() throws {
        var a = app("nutrition"); peinte(a)
        if a.webViews.buttons["Plus tard"].exists { a.webViews.buttons["Plus tard"].tap(); sleep(3) }
        photo("09-nutrition")
        let champ = a.webViews.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@", [XCUIElement.ElementType.textView.rawValue, XCUIElement.ElementType.textField.rawValue])).firstMatch
        XCTAssertTrue(champ.waitForExistence(timeout: 60))
        champ.tap(); sleep(1); champ.typeText("150 g de riz"); sleep(2); photo("10-clavier")
        let clavier = a.keyboards.firstMatch
        if clavier.exists { XCTAssertLessThan(champ.frame.maxY, clavier.frame.minY, "champ caché par le clavier") }
        champ.typeText("\n"); sleep(2); photo("11-repas")
        let garder = a.webViews.buttons["Enregistrer ce repas"]
        XCTAssertTrue(garder.waitForExistence(timeout: 30)); garder.tap(); sleep(4); photo("11-ticket")
        a.terminate()
        a = app("nutrition"); peinte(a)
        XCTAssertTrue(contient(a, "Riz blanc").waitForExistence(timeout: 60), "repas perdu après relance"); photo("12-relance")
        a.terminate()
        a = app("reglages"); peinte(a)
        let e = a.webViews.buttons.matching(NSPredicate(format: "label CONTAINS 'Exporter'")).firstMatch
        XCTAssertTrue(e.waitForExistence(timeout: 60))
        var k = 0
        while !e.isHittable && k < 10 { a.swipeUp(); k += 1 }
        e.tap(); sleep(4); photo("13-export")
        XCTAssertTrue(a.otherElements["ActivityListView"].waitForExistence(timeout: 60) || a.collectionViews.firstMatch.exists)
    }

    /// 3. Toutes les pages avec la démonstration (app réinstallée avant).
    func testC_Pages() throws {
        for p in ["accueil", "poids", "nutrition", "sport", "seances", "passeport", "coeur", "sommeil", "progression", "muscles", "courses", "reglages"] {
            let a = app(p, ["SUIVI_DEMO": "1"])
            peinte(a); photo("p-\(p)")
            if p == "poids" || p == "accueil" { a.swipeUp(); sleep(1); photo("p-\(p)-2"); a.swipeUp(); sleep(1); photo("p-\(p)-3"); a.swipeUp(); sleep(1); photo("p-\(p)-4") }
            a.terminate()
        }
    }

    /// 4. Film des vignettes : ouvrir puis refermer chacune, comme au doigt.
    func testD_Vignettes() throws {
        let a = app("accueil", ["SUIVI_DEMO": "1"]); peinte(a); sleep(3)
        for n in ["Séances", "Progression", "Muscles", "Courses", "Prise de sang", "Cœur", "Repas", "Sommeil", "Passeport"] {
            let t = a.webViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", n)).firstMatch
            var k = 0
            while !(t.exists && t.isHittable && t.frame.maxY < a.frame.height - 110) && k < 8 { a.swipeUp(velocity: .slow); k += 1 }
            guard t.exists && t.isHittable else { print("ABSENTE \(n)"); continue }
            sleep(2); print("OUVRE \(n)"); t.tap(); sleep(2); photo("d-\(n)")
            a.webViews.buttons["Accueil"].firstMatch.tap(); print("FERME \(n)"); sleep(2)
        }
        photo("d-fin")
    }
}
