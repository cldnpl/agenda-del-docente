import XCTest

/// Due materie per classe: ognuna con la sua griglia.
final class MaterieUITests: XCTestCase {

    override func setUp() {
        continueAfterFailure = false
    }

    func testIlSelettoreCambiaLeProveMostrate() {
        let app = XCUIApplication()
        app.launchArguments = ["-seedDemo", "-vista", "registro"]
        app.launch()

        let selettore = app.segmentedControls["selettoreMateria"]
        XCTAssertTrue(selettore.waitForExistence(timeout: 10), "Manca il selettore delle due materie")

        // Materia principale: c'è la colonna «Tema», non quelle di civica.
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Tema'")).firstMatch.exists,
                      "La griglia della materia principale non mostra le sue prove")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Costituzione'")).firstMatch.exists,
                       "Le prove di educazione civica non devono stare nella prima griglia")

        selettore.buttons["Educazione civica"].tap()

        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Costituzione'")).firstMatch
            .waitForExistence(timeout: 5), "La griglia di educazione civica non mostra le sue prove")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Tema'")).firstMatch.exists,
                       "Le prove della materia principale non devono comparire in civica")
    }
}
