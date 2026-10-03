import XCTest

/// Verifica la griglia della classe: il voto e la nota che lo accompagna.
final class GrigliaUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    func testNotaDelVotoSiSalvaERitorna() {
        let app = XCUIApplication()
        app.launchArguments = ["-seedDemo", "-vista", "registro"]
        app.launch()

        // Una cella qualsiasi della griglia: l'etichetta porta nome e prova.
        let cella = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Alterio Andrea, Recupero'")).firstMatch
        XCTAssertTrue(cella.waitForExistence(timeout: 10), "Nessuna cella di voto nella griglia")
        cella.tap()

        let campoNota = app.textViews["campoNotaVoto"].exists
            ? app.textViews["campoNotaVoto"]
            : app.textFields["campoNotaVoto"]
        XCTAssertTrue(campoNota.waitForExistence(timeout: 5), "La sezione Note non compare nella schermata del voto")

        let nota = "Ha sbagliato le subordinate"
        campoNota.tap()
        campoNota.typeText(nota)
        app.buttons["Salva"].tap()

        // Riaprendo la stessa cella la nota deve essere ancora lì.
        XCTAssertTrue(cella.waitForExistence(timeout: 5))
        cella.tap()
        let riletta = app.textViews[nota].exists || app.textFields[nota].exists
            || app.staticTexts[nota].exists
        XCTAssertTrue(riletta, "La nota del voto non è stata salvata")
    }
}
