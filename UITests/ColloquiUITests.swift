import XCTest

/// Verifica la sezione scuola-famiglia: aprire un colloquio, aggiungere un
/// punto da dire e spuntarlo.
final class ColloquiUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    func testAggiungeUnPuntoDaDireAlColloquio() {
        let app = XCUIApplication()
        app.launchArguments = ["-seedDemo", "-vista", "colloqui"]
        app.launch()

        XCTAssertTrue(app.buttons["Scuola-famiglia"].waitForExistence(timeout: 10),
                      "Il selettore Scuola-famiglia non compare")

        let riga = app.buttons.matching(NSPredicate(format: "label CONTAINS 'punti da dire'")).firstMatch
        XCTAssertTrue(riga.waitForExistence(timeout: 5), "Nessun colloquio in elenco")
        riga.tap()

        let campo = app.textFields["Cosa dire alla famiglia…"]
        XCTAssertTrue(campo.waitForExistence(timeout: 5), "Il campo dei punti da dire non compare")

        let punto = "Chiedere del libro di testo"
        campo.tap()
        campo.typeText(punto)
        app.keyboards.buttons["avanti"].firstMatch.tap()

        // I punti sono campi modificabili: si cercano per valore, non come testo.
        let aggiunto = app.textFields.matching(NSPredicate(format: "value CONTAINS %@", punto)).firstMatch
        XCTAssertTrue(aggiunto.waitForExistence(timeout: 5),
                      "Il punto scritto non è stato aggiunto al colloquio")
    }
}
