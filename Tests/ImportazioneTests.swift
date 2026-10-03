import XCTest
@testable import AgendaDocente

/// L'elenco deve arrivare pulito da qualunque file: è lì che si rompeva.
final class ImportazioneTests: XCTestCase {

    private func nomi(_ testo: String) -> [String] {
        ElencoCSV.analizza(testo).map(\.nome)
    }

    func testNomiSemplici() {
        XCTAssertEqual(nomi("Alterio Andrea\nAnnunziata Fabio\n\nAsile Aurora"),
                       ["Alterio Andrea", "Annunziata Fabio", "Asile Aurora"])
    }

    func testNumerazioneEIntestazione() {
        XCTAssertEqual(nomi("Cognome e nome\n1. Alterio Andrea\n2) Annunziata Fabio\n3 - Asile Aurora"),
                       ["Alterio Andrea", "Annunziata Fabio", "Asile Aurora"])
    }

    /// Il caso che non faceva confermare l'importazione.
    func testNumeroDiElencoInUnaColonnaAParte() {
        XCTAssertEqual(nomi(";1;Alterio Andrea;\n;2;Annunziata Fabio;\n;3;Asile Aurora;"),
                       ["Alterio Andrea", "Annunziata Fabio", "Asile Aurora"])
    }

    func testBordiPuliti() {
        XCTAssertEqual(nomi("\"Alterio Andrea\";\n- Annunziata Fabio -\n;;Asile Aurora;;"),
                       ["Alterio Andrea", "Annunziata Fabio", "Asile Aurora"])
    }

    func testIntestazioniDiColonnaScartate() {
        XCTAssertEqual(nomi("N.;Cognome e nome;Cellulare\n1;Alterio Andrea;333 1234567"),
                       ["Alterio Andrea"])
    }

    func testTitoloDelFoglioScartato() {
        XCTAssertEqual(nomi("Elenco 1A\nClasse 2B\nAlterio Andrea"), ["Alterio Andrea"])
    }

    func testCognomeENomeInDueColonne() {
        let voci = ElencoCSV.analizza("Cognome;Nome;Cellulare\nAlterio;Andrea;333 1234567")
        XCTAssertEqual(voci.map(\.nome), ["Alterio Andrea"])
        XCTAssertEqual(voci.first?.cellulare, "333 1234567")
    }

    /// Il caso «mi esce un alunno solo con dentro tutto l'elenco».
    func testElencoNumeratoTuttoSuUnaRiga() {
        XCTAssertEqual(nomi("1. Alterio Andrea 2. Annunziata Fabio 3. Asile Aurora"),
                       ["Alterio Andrea", "Annunziata Fabio", "Asile Aurora"])
    }

    func testRigheSenzaLettereNonDiventanoAlunni() {
        XCTAssertTrue(ElencoCSV.analizza("1\n;;;\n   \n42").isEmpty)
    }

    func testCellulareEdEmail() {
        let voce = ElencoCSV.voce(da: ";1;Alterio Andrea;333 1234567;andrea@example.it")
        XCTAssertEqual(voce?.nome, "Alterio Andrea")
        XCTAssertEqual(voce?.cellulare, "333 1234567")
        XCTAssertEqual(voce?.email, "andrea@example.it")
    }

    // MARK: - Altri formati

    private func url(_ nome: String) throws -> URL {
        let bundle = Bundle(for: type(of: self))
        if let diretto = bundle.url(forResource: nome, withExtension: nil) { return diretto }
        let dentroCartella = bundle.resourceURL?.appendingPathComponent("Dati/\(nome)")
        if let dentroCartella, FileManager.default.fileExists(atPath: dentroCartella.path) { return dentroCartella }
        throw XCTSkip("File di prova \(nome) non incluso nel bundle")
    }

    func testLeggeUnExcel() throws {
        let testo = try LettoreFile.testo(da: try url("elenco.xlsx"))
        XCTAssertEqual(nomi(testo), ["Alterio Andrea", "Annunziata Fabio", "Asile Aurora"])
        XCTAssertEqual(ElencoCSV.analizza(testo).first?.cellulare, "333 1234567")
    }

    func testLeggeUnWord() throws {
        let testo = try LettoreFile.testo(da: try url("elenco.docx"))
        XCTAssertEqual(nomi(testo), ["Alterio Andrea", "Annunziata Fabio", "Asile Aurora"])
    }

    func testLeggeUnPdfStampato() throws {
        let testo = try LettoreFile.testo(da: try url("elenco.pdf"))
        let voci = ElencoCSV.analizza(testo)

        XCTAssertEqual(voci.map(\.nome), [
            "Alterio Andrea", "Annunziata Fabio", "Asile Aurora", "Borriello Aurora",
            "Di Sieno Manuel", "Fucile Gaia", "Iannotti Silvia", "Insogna Alfonso",
            "Lanzonica Lara", "Lisena Andrea", "Mottalano Anna", "Pernasilico Giuseppe",
        ])
        XCTAssertEqual(voci.first?.cellulare, "333 1234500")
    }

    func testFormatiVecchiLoDiconoChiaramente() throws {
        let temporaneo = FileManager.default.temporaryDirectory.appendingPathComponent("prova.xls")
        try Data("x".utf8).write(to: temporaneo)
        XCTAssertThrowsError(try LettoreFile.testo(da: temporaneo)) { errore in
            XCTAssertTrue(errore.localizedDescription.contains(".xlsx"), errore.localizedDescription)
        }
    }
}

extension ImportazioneTests {
    /// Le righe di un PDF arrivano senza colonne: numero, nome e telefono insieme.
    func testRigaSenzaColonneDaPdf() {
        let voce = ElencoCSV.voce(da: "1 Alterio Andrea 333 1234500")
        XCTAssertEqual(voce?.nome, "Alterio Andrea")
        XCTAssertEqual(voce?.cellulare, "333 1234500")
    }

    func testRigaSenzaColonneConEmail() {
        let voce = ElencoCSV.voce(da: "3 Asile Aurora aurora@example.it")
        XCTAssertEqual(voce?.nome, "Asile Aurora")
        XCTAssertEqual(voce?.email, "aurora@example.it")
    }

    func testIntestazioneSenzaColonneScartata() {
        XCTAssertNil(ElencoCSV.voce(da: "N. Cognome e nome Cellulare"))
    }
}
