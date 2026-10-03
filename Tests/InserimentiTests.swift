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
            Impegno.self, Profilo.self, Colloquio.self, PuntoColloquio.self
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

    func testLetturaDeiVotiNonNumerici() {
        XCTAssertEqual(Voto.numero(da: "7"), 7)
        XCTAssertEqual(Voto.numero(da: "7+"), 7.25)
        XCTAssertEqual(Voto.numero(da: "7-"), 6.75)
        XCTAssertEqual(Voto.numero(da: "6/7"), 6.5)
        XCTAssertEqual(Voto.numero(da: "5½"), 5.5)
        XCTAssertNil(Voto.numero(da: "NC"))
    }
}
