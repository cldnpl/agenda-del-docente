import XCTest

/// Incollare un elenco e ritrovarselo nella griglia della classe.
final class ImportaElencoUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    func testElencoIncollatoFinisceNellaGriglia() {
        let app = XCUIApplication()
        app.launchArguments = ["-seedDemo", "-vista", "registro"]
        app.launch()

        let menu = app.buttons["menuClasse"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "Il menu della classe non compare")
        menu.tap()
        app.buttons["Importa elenco…"].tap()

        let campo = app.textViews["campoElenco"]
        XCTAssertTrue(campo.waitForExistence(timeout: 5), "Il campo dove incollare l'elenco non compare")
        campo.tap()
        campo.typeText("Cognome e nome\n1. Zuccaro Teresa\n2. Quaranta Nicola\n")

        app.buttons["confermaImporta"].tap()

        XCTAssertTrue(app.staticTexts["Zuccaro Teresa"].waitForExistence(timeout: 5),
                      "Il primo nome importato non è nella griglia")
        XCTAssertTrue(app.staticTexts["Quaranta Nicola"].exists,
                      "Il secondo nome importato non è nella griglia")
        // L'intestazione «Cognome e nome» non deve diventare uno studente.
        XCTAssertFalse(app.staticTexts["Cognome e nome"].exists,
                       "L'intestazione del file è stata importata come alunno")
    }
}
