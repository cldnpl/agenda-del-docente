import XCTest

/// Una docente può avere due scuole: devono starci entrambe.
final class ProfiloUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    func testSiPossonoAggiungereDueScuole() {
        let app = XCUIApplication()
        app.launchArguments = ["-seedDemo", "-vista", "profilo"]
        app.launch()

        aggiungi("IC Giovanni Pascoli", in: app)
        aggiungi("Liceo Vico", in: app)

        XCTAssertTrue(app.textFields["IC Giovanni Pascoli"].exists, "La prima scuola non è in elenco")
        XCTAssertTrue(app.textFields["Liceo Vico"].exists, "La seconda scuola non è in elenco")
    }

    private func aggiungi(_ nome: String, in app: XCUIApplication) {
        let tasto = app.buttons["aggiungiScuola"]
        XCTAssertTrue(tasto.waitForExistence(timeout: 10), "Manca il tasto per aggiungere una scuola")
        tasto.tap()

        let campo = app.textFields["campoNuovaScuola"]
        XCTAssertTrue(campo.waitForExistence(timeout: 5))
        campo.typeText(nome)
        app.buttons["confermaScuola"].tap()
    }
}
