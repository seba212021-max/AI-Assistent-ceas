import XCTest

/// Apasă butoanele adevărate, în simulator. Fiecare apăsare trebuie să schimbe ceva pe ecran.
final class ButoaneTests: XCTestCase {
    var app: XCUIApplication!
    override func setUp() { continueAfterFailure = false }

    private func porneste(_ ecran: String? = nil, _ alte: [String] = []) {
        app = XCUIApplication(); app.launchArguments = (ecran.map { ["-ecran", $0] } ?? ["-intampinat", "YES"]) + alte
        app.launch()
    }
    private func gaseste(_ t: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "(label BEGINSWITH[c] %@) AND (elementType == %d OR elementType == %d OR elementType == %d)", t, XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.cell.rawValue, XCUIElement.ElementType.switch.rawValue)).firstMatch
    }
    private func text(_ t: String) -> XCUIElement { app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", t)).firstMatch }
    private func vede(_ t: String, _ sec: Double = 15, line: UInt = #line) {
        XCTAssertTrue(text(t).waitForExistence(timeout: sec) || gaseste(t).exists, "nu apare „\(t)”", line: line)
    }
    /// Un pas mic de derulare: degetul se oprește înainte de a se ridica, deci lista nu alunecă mai departe.
    private func deruleaza(_ sus: Bool) {
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: sus ? 0.75 : 0.4)), b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: sus ? 0.4 : 0.75))
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 0.25)
    }
    private func seVede(_ b: XCUIElement) -> Bool { b.exists && b.isHittable && b.frame.midY > 62 && b.frame.midY < app.frame.height - 4 }
    /// Derulează în jos, apoi înapoi în sus, până când butonul se poate apăsa.
    private func adu(_ b: XCUIElement, _ pasi: Int = 16) -> Bool {
        _ = b.waitForExistence(timeout: 8)
        for i in 0..<pasi * 2 where !seVede(b) { deruleaza(i < pasi) }
        return seVede(b)
    }
    private func apasa(_ t: String, line: UInt = #line) {
        let b = gaseste(t); let bun = adu(b); if !bun { poza("nu-se-apasa-\(t)") }
        XCTAssertTrue(bun, "butonul „\(t)” nu se poate apăsa", line: line)
        b.tap()
    }
    private func inapoi() { let b = app.navigationBars.buttons.firstMatch; if b.waitForExistence(timeout: 5) { b.tap() } }
    private func poza(_ n: String) { let a = XCTAttachment(screenshot: app.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }
    private var textePeEcran: [String] { app.staticTexts.allElementsBoundByIndex.map(\.label) }

    func testRaspunsulSiButoaneleLui() {
        porneste("raspuns"); vede("Simpler", 25)
        let intai = textePeEcran
        apasa("Simpler"); sleep(2); XCTAssertNotEqual(intai, textePeEcran, "„Simpler” nu schimbă textul"); poza("mai-simplu")
        let simplu = textePeEcran
        apasa("Details"); sleep(2); XCTAssertNotEqual(simplu, textePeEcran, "„Details” nu schimbă textul"); poza("detalii")
        apasa("View source"); vede("License"); poza("sursa")
        apasa("Open all"); vede("Pe scurt")
        let stea = app.buttons.matching(identifier: "Add to favorites").firstMatch; XCTAssertTrue(stea.waitForExistence(timeout: 10)); stea.tap()
        XCTAssertTrue(app.buttons.matching(identifier: "Remove from favorites").firstMatch.waitForExistence(timeout: 5)); poza("lectie-favorita")
        app.terminate(); porneste("favorite"); vede("Mitoza"); apasa("Diviziunea celulară"); vede("Pe scurt")
        app.buttons.matching(identifier: "Remove from favorites").firstMatch.tap()
        app.terminate(); porneste("favorite"); vede("Tap the star")
    }
    func testSugestiaDePeEcranulPrincipal() {
        porneste(); vede("Ask", 25)
        // întâia sugestie este primul buton de sub „Ask”
        let b = app.buttons.allElementsBoundByIndex, i = b.firstIndex { $0.label == "Ask" }!
        XCTAssertTrue(adu(b[i + 1], 4))
        b[i + 1].tap(); vede("Continue", 25); poza("raspuns-sugestie")
        app.terminate(); porneste("istoric"); XCTAssertFalse(text("Your questions appear here").waitForExistence(timeout: 4), "întrebarea nu a ajuns în istoric")
        poza("istoric")
    }
    func testFiecareDalaDeschideEcranulEi() {
        porneste(); vede("Ask", 25)
        for (dala, apare) in [("Subjects", "topics"), ("Quiz", "Mixed"), ("Flashcards", "Tap to flip"), ("Bac mode", "20 questions"), ("Formulas", "Mathematics"), ("Timeline", "History"), ("Recents", "Recents"),
                              ("Favorites", "Favorites"), ("Statistics", "Statistics"), ("Fun facts", "Another one"), ("Data", "Update information"), ("Settings", "AI wording")] {
            apasa(dala); vede(apare); inapoi(); XCTAssertTrue(gaseste(dala).waitForExistence(timeout: 8), "nu s-a întors de la \(dala)")
        }
    }
    func testRasfoireCuDigitalCrown() {
        porneste("materii"); vede("topics", 25); sleep(1)
        let inainte = app.staticTexts.allElementsBoundByIndex.filter(\.isHittable).map(\.label)
        XCUIDevice.shared.rotateDigitalCrown(delta: 3); sleep(2)
        XCTAssertNotEqual(inainte, app.staticTexts.allElementsBoundByIndex.filter(\.isHittable).map(\.label), "Digital Crown nu derulează lista"); poza("coroana")
        app.terminate(); porneste("clase"); apasa("Grade 9"); sleep(1); app.cells.firstMatch.tap(); sleep(1)
        app.cells.firstMatch.tap(); vede("Pe scurt")
        for _ in 0..<12 where !gaseste("Test yourself").exists { app.swipeUp(velocity: .fast) }
        apasa("Test yourself"); vede("1/5"); poza("quiz-din-lectie")
    }
    func testQuizPanaLaRezultat() {
        porneste("quiz"); apasa("Mixed"); vede("1/10", 20); sleep(1) // ecranul nou încă alunecă: atingerea din timpul tranziției se pierde
        for i in 1...10 {
            XCTAssertTrue(app.navigationBars.staticTexts["\(i)/10"].waitForExistence(timeout: 8) || text("\(i)/10").exists)
            let raspuns = app.scrollViews.buttons.firstMatch; XCTAssertTrue(adu(raspuns, 6))
            raspuns.tap(); apasa(i < 10 ? "Next" : "Result")
        }
        vede("of 10"); poza("rezultat"); apasa("Done")
        app.terminate(); porneste("statistici"); vede("correct of"); poza("statistici-cu-date")
        app.terminate(); porneste("bac"); vede("20 questions")
    }
    func testCarduri() {
        porneste("carduri"); vede("Tap to flip", 20)
        for n in ["Easy", "Hard", "Wrong"] { app.scrollViews.buttons.firstMatch.tap(); vede("Answer"); apasa(n); vede("Tap to flip") }
        poza("carduri")
    }
    /// Prinde blocajul găsit la audit: aplicația rămânea la „Searching…” sau îngheța la derularea unei lecții.
    func testNuSeBlocheaza() {
        for i in 0..<12 {
            porneste(i % 3 == 2 ? "lectie" : "raspuns"); vede(i % 3 == 2 ? "Pe scurt" : "View source", 25)
            for _ in 0..<4 { app.swipeUp(velocity: .fast) }
            for _ in 0..<2 { app.swipeDown(velocity: .fast) }
            XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10), "aplicația nu mai răspunde, încercarea \(i + 1)")
            app.terminate()
        }
    }
    func testFaptNou() {
        porneste(); vede("Ask", 25); apasa("Fun facts"); vede("Another one"); let a = textePeEcran
        apasa("Another one"); sleep(2); XCTAssertNotEqual(a, textePeEcran)
    }
    func testSetariSiStergere() {
        porneste("raspuns"); vede("View source", 25); app.terminate()
        porneste("istoric"); vede("mitoza"); apasa("ce este mitoza"); apasa("Ask again"); vede("View source", 25)
        app.terminate(); porneste("setari")
        let h = app.switches["Haptics"]; XCTAssertTrue(adu(h, 10), "„Haptics” nu se vede")
        let v = h.value as? String; h.tap(); sleep(1); XCTAssertNotEqual(v, h.value as? String, "„Haptics” nu se schimbă"); h.tap()
        apasa("Diagnostic"); vede("Memory"); inapoi()
        apasa("Delete history"); vede("cannot be undone"); poza("stergere"); apasa("Delete all"); sleep(1)
        app.terminate(); porneste("istoric"); vede("Your questions appear here")
    }
    /// Drumul adevărat al primei porniri, fără scenă de probă: `-intampinat NO` este starea de după instalare.
    func testPrimaPornire() {
        func primaOara() { app = XCUIApplication(); app.launchArguments = ["-intampinat", "NO"]; app.launch(); vede("Welcome", 25) }
        primaOara(); apasa("Profile"); sleep(1); poza("profil")
        app.cells.element(boundBy: 1).tap(); sleep(1)
        apasa("Start"); sleep(2); poza("dupa-start"); XCTAssertTrue(text("Welcome").waitForNonExistence(timeout: 15), "ecranul de întâmpinare nu se închide"); XCTAssertTrue(gaseste("Ask").waitForExistence(timeout: 10)); poza("dupa-intampinare")
        app.terminate(); primaOara(); apasa("Get Wikipedia"); vede("Update information"); poza("din-intampinare-la-date")
    }
    func testScrisDeLaTastatura() {
        porneste(); vede("Ask", 25); apasa("Ask")
        let camp = app.textFields.firstMatch, zona = app.textViews.firstMatch
        XCTAssertTrue(camp.waitForExistence(timeout: 10) || zona.exists, "nu se deschide tastatura: \(app.debugDescription.prefix(1500))"); poza("tastatura")
        (camp.exists ? camp : zona).tap(); (camp.exists ? camp : zona).typeText("cat face 7 ori 8"); poza("scris")
        let gata = app.buttons.matching(NSPredicate(format: "label IN {'Done', 'done', 'Search', 'OK'}")).firstMatch
        XCTAssertTrue(gata.waitForExistence(timeout: 5), "fără Done: \(app.debugDescription.prefix(2500))"); gata.tap(); vede("56", 15); poza("raspuns-scris")
    }
    /// Fără internet sau fără server: un mesaj clar, iar aplicația merge mai departe.
    func testActualizareFaraInternet() {
        porneste("date", ["-adresa", "http://127.0.0.1:9/manifest.json"]); apasa("Update information"); vede("Connection interrupted", 60); poza("fara-internet")
        inapoi(); vede("Ask")
    }
    /// Cu serverul de probă pornit de scripts/butoane.sh: alegere, descărcare, pauză, reluare, instalare.
    func testDescarcareDinButoane() throws {
        let a = "http://127.0.0.1:8790/manifest.json"
        porneste("date", ["-adresa", a]); apasa("Update information"); vede("Choose what you want"); poza("pachete")
        apasa("Lessons"); XCTAssertFalse(gaseste("Download").exists, "fără niciun pachet bifat nu e nimic de descărcat"); apasa("Lessons")
        apasa("Download"); vede("Start"); poza("intrebare-pornire"); apasa("Start"); vede("Pause", 20); poza("in-curs")
        apasa("Pause"); vede("Resume"); poza("pauza")
        // pauza rămâne și după închiderea aplicației
        app.terminate(); porneste("date", ["-adresa", a]); vede("Resume", 25); poza("pauza-dupa-repornire")
        apasa("Resume"); vede("on watch", 120); poza("instalat")
        // ștergerea cere confirmare
        apasa("Lessons"); apasa("Delete unchecked"); vede("Delete the unchecked"); poza("confirma-stergerea")
    }
}
