import XCTest

/// Ripete dall'interfaccia il gesto che falliva: scrivere il nome di uno
/// studente e vederlo comparire in elenco.
final class ElencoStudentiUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    func testStudenteScrittoCompareInElenco() {
        let app = XCUIApplication()
        app.launchArguments = ["-seedDemo", "-vista", "studenti"]
        app.launch()

        let nome = "Zuccaro Teresa"

        let tastoAggiungi = app.buttons["aggiungiStudente"]
        XCTAssertTrue(tastoAggiungi.waitForExistence(timeout: 10), "La barra «Aggiungi studente» non compare")
        tastoAggiungi.tap()

        let campo = app.textFields["campoNuovoStudente"]
        XCTAssertTrue(campo.waitForExistence(timeout: 5), "Il campo di inserimento non compare")
        campo.typeText(nome)

        app.buttons["confermaStudente"].tap()

        XCTAssertTrue(app.staticTexts[nome].waitForExistence(timeout: 5),
                      "Lo studente scritto non è stato aggiunto all'elenco")
    }

    /// Anche chiudendo la barra con la X, quello che è già scritto non va perso.
    func testNomeScrittoNonSiPerdeChiudendoLaBarra() {
        let app = XCUIApplication()
        app.launchArguments = ["-seedDemo", "-vista", "studenti"]
        app.launch()

        let nome = "Quaranta Nicola"

        let tastoAggiungi = app.buttons["aggiungiStudente"]
        XCTAssertTrue(tastoAggiungi.waitForExistence(timeout: 10))
        tastoAggiungi.tap()

        let campo = app.textFields["campoNuovoStudente"]
        XCTAssertTrue(campo.waitForExistence(timeout: 5))
        campo.typeText(nome)

        app.buttons["Chiudi"].tap()

        XCTAssertTrue(app.staticTexts[nome].waitForExistence(timeout: 5),
                      "Chiudendo la barra il nome scritto è andato perso")
    }
}
