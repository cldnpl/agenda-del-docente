import XCTest
import SwiftData
@testable import AgendaDocente

/// Verifica che quanto si inserisce dalle schermate finisca davvero
/// nelle relazioni: è il bug che faceva sparire gli studenti appena aggiunti.
final class InserimentiTests: XCTestCase {

    private func contesto() throws -> ModelContext {
        let schema = Schema([
            Classe.self, Studente.self, Prova.self, Voto.self,
            VoceAgenda.self, NotaSettimana.self, SlotOrario.self,
            Impegno.self, Profilo.self, Colloquio.self, PuntoColloquio.self,
            Istituto.self
        ])
        let configurazione = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return ModelContext(try ModelContainer(for: schema, configurations: configurazione))
    }

    func testStudenteAggiuntoCompareNellaClasse() throws {
        let context = try contesto()
        let classe = Classe(nome: "1A")
        context.insert(classe)

        let studente = Studente(nome: "Rossi Maria", ordine: 1)
        context.insert(studente)
        classe.studenti.append(studente)

        XCTAssertEqual(classe.studenti.count, 1)
        XCTAssertEqual(classe.studentiOrdinati.first?.nome, "Rossi Maria")
        XCTAssertEqual(studente.classe?.nome, "1A")

        let letti = try context.fetch(FetchDescriptor<Studente>())
        XCTAssertEqual(letti.count, 1)
    }

    func testVotoCompareNellaGrigliaEnellaMedia() throws {
        let context = try contesto()
        let classe = Classe(nome: "2B")
        context.insert(classe)

        let studente = Studente(nome: "Bianchi Luca")
        context.insert(studente)
        classe.studenti.append(studente)

        let prova = Prova(titolo: "Verifica 1")
        context.insert(prova)
        classe.prove.append(prova)

        let voto = Voto(valore: "7")
        context.insert(voto)
        studente.voti.append(voto)
        prova.voti.append(voto)

        XCTAssertEqual(studente.voto(perProva: prova)?.valore, "7")
        XCTAssertEqual(studente.media, 7)
    }

    func testPuntoDaDireRestaAttaccatoAlColloquio() throws {
        let context = try contesto()
        let studente = Studente(nome: "Rossi Maria")
        context.insert(studente)
        let colloquio = Colloquio(data: .now)
        context.insert(colloquio)
        colloquio.studente = studente

        let punto = PuntoColloquio(testo: "Chiedere degli assenze di marzo", ordine: 0)
        context.insert(punto)
        colloquio.punti.append(punto)

        XCTAssertEqual(colloquio.puntiOrdinati.count, 1)
        XCTAssertEqual(punto.colloquio?.intestazione, "Rossi Maria")
    }

    func testOgniMateriaHaLaSuaMedia() throws {
        let context = try contesto()
        let classe = Classe(nome: "1A", materia: "Lettere")
        context.insert(classe)
        XCTAssertTrue(classe.haDueMaterie, "La seconda materia dovrebbe nascere con educazione civica")
        XCTAssertEqual(classe.nomeMateria(secondaria: true), "Educazione civica")

        let studente = Studente(nome: "Rossi Maria")
        context.insert(studente)
        classe.studenti.append(studente)

        func aggiungi(_ valore: String, secondaria: Bool) {
            let prova = Prova(titolo: valore, secondaria: secondaria)
            context.insert(prova)
            classe.prove.append(prova)
            let voto = Voto(valore: valore)
            context.insert(voto)
            studente.voti.append(voto)
            prova.voti.append(voto)
        }

        aggiungi("4", secondaria: false)
        aggiungi("6", secondaria: false)
        aggiungi("9", secondaria: true)

        XCTAssertEqual(studente.media(secondaria: false), 5)
        XCTAssertEqual(studente.media(secondaria: true), 9)
        XCTAssertEqual(classe.prove(secondaria: false).count, 2)
        XCTAssertEqual(classe.prove(secondaria: true).count, 1)

        // Il CSV riguarda solo la materia che si sta guardando.
        let civica = ElencoCSV.csvVoti(di: classe, secondaria: true)
        XCTAssertTrue(civica.contains("9"), civica)
        XCTAssertFalse(civica.contains("Media;4"), civica)
    }

    func testClasseSenzaSecondaMateria() throws {
        let context = try contesto()
        let classe = Classe(nome: "2B", materia: "Matematica", materiaDue: "")
        context.insert(classe)
        XCTAssertFalse(classe.haDueMaterie)
    }

    func testLaScuolaDelVecchioCampoFinisceNellElenco() throws {
        let context = try contesto()
        let profilo = Profilo(annoScolastico: "2026/2027")
        profilo.istituto = "IC Giovanni Pascoli"
        context.insert(profilo)

        let istituto = Istituto.migraDalProfilo(profilo, istitutiEsistenti: [], context: context)

        XCTAssertEqual(istituto?.nome, "IC Giovanni Pascoli")
        XCTAssertTrue(profilo.istituto.isEmpty, "Il vecchio campo doveva svuotarsi")

        // Riaprendo la schermata non deve nascere un doppione.
        let secondaVolta = Istituto.migraDalProfilo(profilo, istitutiEsistenti: [istituto!], context: context)
        XCTAssertNil(secondaVolta)
    }

    func testClasseLegataAllaSuaScuola() throws {
        let context = try contesto()
        let istituto = Istituto(nome: "Liceo Vico")
        context.insert(istituto)
        let classe = Classe(nome: "3A")
        context.insert(classe)
        classe.istituto = istituto

        XCTAssertEqual(classe.istituto?.nome, "Liceo Vico")
        XCTAssertEqual(istituto.classi.count, 1)
    }

    func testLetturaDeiVotiNonNumerici() {
        XCTAssertEqual(Voto.numero(da: "7"), 7)
        XCTAssertEqual(Voto.numero(da: "7+"), 7.25)
        XCTAssertEqual(Voto.numero(da: "7-"), 6.75)
        XCTAssertEqual(Voto.numero(da: "6/7"), 6.5)
        XCTAssertEqual(Voto.numero(da: "5½"), 5.5)
        XCTAssertNil(Voto.numero(da: "NC"))
    }
}

/// L'elenco incollato o preso da un CSV deve arrivare pulito.
final class ElencoCSVTests: XCTestCase {

    func testNomiSemplici() {
        let voci = ElencoCSV.analizza("""
        Alterio Andrea
        Annunziata Fabio

        Asile Aurora
        """)
        XCTAssertEqual(voci.map(\.nome), ["Alterio Andrea", "Annunziata Fabio", "Asile Aurora"])
    }

    func testTogliNumerazioneEintestazione() {
        let voci = ElencoCSV.analizza("""
        Cognome e nome
        1. Alterio Andrea
        2) Annunziata Fabio
        3 - Asile Aurora
        """)
        XCTAssertEqual(voci.map(\.nome), ["Alterio Andrea", "Annunziata Fabio", "Asile Aurora"])
    }

    func testColonneConCellulareEmail() {
        let voci = ElencoCSV.analizza("Alterio Andrea;333 1234567;andrea@example.it")
        XCTAssertEqual(voci.count, 1)
        XCTAssertEqual(voci[0].nome, "Alterio Andrea")
        XCTAssertEqual(voci[0].cellulare, "333 1234567")
        XCTAssertEqual(voci[0].email, "andrea@example.it")
    }

    func testVirgolaTraCognomeENomeNonSpezzaLaRiga() {
        let voci = ElencoCSV.analizza("Alterio, Andrea")
        XCTAssertEqual(voci.map(\.nome), ["Alterio Andrea"])
    }

    func testVirgolaComeSeparatoreDiColonne() {
        let voci = ElencoCSV.analizza("Alterio Andrea,3331234567,andrea@example.it")
        XCTAssertEqual(voci[0].nome, "Alterio Andrea")
        XCTAssertEqual(voci[0].cellulare, "3331234567")
        XCTAssertEqual(voci[0].email, "andrea@example.it")
    }

    func testCsvDeiVoti() throws {
        let schema = Schema([Classe.self, Studente.self, Prova.self, Voto.self,
                             VoceAgenda.self, NotaSettimana.self, SlotOrario.self,
                             Impegno.self, Profilo.self, Colloquio.self, PuntoColloquio.self,
                             Istituto.self])
        let context = ModelContext(try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)))

        let classe = Classe(nome: "1A")
        context.insert(classe)
        let studente = Studente(nome: "Alterio Andrea", ordine: 0)
        context.insert(studente)
        classe.studenti.append(studente)
        let prova = Prova(titolo: "Verifica 1", data: Date(timeIntervalSince1970: 1_790_000_000))
        context.insert(prova)
        classe.prove.append(prova)
        let voto = Voto(valore: "7")
        context.insert(voto)
        studente.voti.append(voto)
        prova.voti.append(voto)

        let righe = ElencoCSV.csvVoti(di: classe).components(separatedBy: "\r\n")
        XCTAssertEqual(righe.count, 2)
        XCTAssertTrue(righe[0].hasPrefix("N.;Alunno;Verifica 1 ("), righe[0])
        XCTAssertTrue(righe[1].hasPrefix("1;Alterio Andrea;7;"), righe[1])
        XCTAssertTrue(righe[1].hasSuffix("7,00"), righe[1])
    }
}
