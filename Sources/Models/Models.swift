import Foundation
import SwiftData

// MARK: - Istituto

/// Le scuole in cui si insegna: capita di averne più d'una.
@Model
final class Istituto {
    var nome: String
    var ordine: Int

    @Relationship(inverse: \Classe.istituto)
    var classi: [Classe] = []

    init(nome: String, ordine: Int = 0) {
        self.nome = nome
        self.ordine = ordine
    }

    /// Porta nel nuovo elenco la scuola che stava nel campo singolo del profilo.
    @discardableResult
    static func migraDalProfilo(_ profilo: Profilo, istitutiEsistenti: [Istituto], context: ModelContext) -> Istituto? {
        let nome = profilo.istituto.trimmingCharacters(in: .whitespaces)
        guard !nome.isEmpty else { return nil }

        profilo.istituto = ""
        if let gia = istitutiEsistenti.first(where: { $0.nome.caseInsensitiveCompare(nome) == .orderedSame }) {
            return gia
        }
        let istituto = Istituto(nome: nome, ordine: (istitutiEsistenti.map(\.ordine).max() ?? -1) + 1)
        context.insert(istituto)
        return istituto
    }
}

// MARK: - Classe

@Model
final class Classe {
    var nome: String            // es. "1A"
    var materia: String
    var coloreIndice: Int       // indice in Palette.coloriClasse
    var creataIl: Date
    var istituto: Istituto?

    @Relationship(deleteRule: .cascade, inverse: \Studente.classe)
    var studenti: [Studente] = []

    @Relationship(deleteRule: .cascade, inverse: \Prova.classe)
    var prove: [Prova] = []

    init(nome: String, materia: String = "", coloreIndice: Int = 0) {
        self.nome = nome
        self.materia = materia
        self.coloreIndice = coloreIndice
        self.creataIl = .now
    }

    var studentiOrdinati: [Studente] {
        studenti.sorted { $0.ordine == $1.ordine ? $0.nome < $1.nome : $0.ordine < $1.ordine }
    }

    var proveOrdinate: [Prova] {
        prove.sorted { $0.data < $1.data }
    }
}

// MARK: - Studente

@Model
final class Studente {
    var nome: String            // "Cognome Nome", come sul registro
    var cellulare: String
    var email: String
    var note: String
    var ordine: Int
    var classe: Classe?

    @Relationship(deleteRule: .cascade, inverse: \Voto.studente)
    var voti: [Voto] = []

    init(nome: String, cellulare: String = "", email: String = "", note: String = "", ordine: Int = 0) {
        self.nome = nome
        self.cellulare = cellulare
        self.email = email
        self.note = note
        self.ordine = ordine
    }

    func voto(perProva prova: Prova) -> Voto? {
        voti.first { $0.prova?.persistentModelID == prova.persistentModelID }
    }

    /// Media dei voti numerici registrati.
    var media: Double? {
        let numeri = voti.compactMap { $0.numero }
        guard !numeri.isEmpty else { return nil }
        return numeri.reduce(0, +) / Double(numeri.count)
    }
}

// MARK: - Prova (una colonna della griglia di valutazione)

@Model
final class Prova {
    var titolo: String
    var data: Date
    var tipo: String            // Scritto, Orale, Pratico...
    var classe: Classe?

    @Relationship(deleteRule: .cascade, inverse: \Voto.prova)
    var voti: [Voto] = []

    init(titolo: String, data: Date = .now, tipo: String = TipoProva.orale.rawValue) {
        self.titolo = titolo
        self.data = data
        self.tipo = tipo
    }

    var etichettaBreve: String {
        titolo.isEmpty ? Formatters.giornoMese.string(from: data) : titolo
    }
}

enum TipoProva: String, CaseIterable, Identifiable {
    case scritto = "Scritto"
    case orale = "Orale"
    case pratico = "Pratico"
    case altro = "Altro"

    var id: String { rawValue }

    var simbolo: String {
        switch self {
        case .scritto: return "pencil.line"
        case .orale: return "bubble.left.and.text.bubble.right"
        case .pratico: return "hammer"
        case .altro: return "circle.dashed"
        }
    }
}

// MARK: - Voto

@Model
final class Voto {
    /// Testo libero: consente 7, 7+, 6/7, "A", "NC".
    var valore: String
    var nota: String
    var studente: Studente?
    var prova: Prova?

    init(valore: String, nota: String = "") {
        self.valore = valore
        self.nota = nota
    }

    /// Interpretazione numerica del voto, per la media. Gestisce 7+, 7-, 6/7, 7½.
    var numero: Double? {
        Voto.numero(da: valore)
    }

    static func numero(da testo: String) -> Double? {
        let t = testo.trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "½", with: ".5")
        guard !t.isEmpty else { return nil }

        if t.contains("/") {
            let parti = t.split(separator: "/").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
            guard parti.count == 2 else { return nil }
            return (parti[0] + parti[1]) / 2
        }
        if t.hasSuffix("+"), let base = Double(t.dropLast()) { return base + 0.25 }
        if t.hasSuffix("-"), let base = Double(t.dropLast()) { return base - 0.25 }
        return Double(t)
    }
}

// MARK: - Agenda giornaliera

@Model
final class VoceAgenda {
    var giorno: Date            // normalizzato a inizio giornata
    var testo: String
    var completata: Bool
    var creataIl: Date

    init(giorno: Date, testo: String, completata: Bool = false) {
        self.giorno = Calendar.scolastico.startOfDay(for: giorno)
        self.testo = testo
        self.completata = completata
        self.creataIl = .now
    }
}

@Model
final class NotaSettimana {
    var inizioSettimana: Date
    var testo: String

    init(inizioSettimana: Date, testo: String = "") {
        self.inizioSettimana = Calendar.scolastico.startOfDay(for: inizioSettimana)
        self.testo = testo
    }
}

// MARK: - Orario

@Model
final class SlotOrario {
    var giorno: Int             // 0 = lunedì ... 5 = sabato
    var ora: Int                // 1 ... 9
    var testo: String           // classe o attività
    var definitivo: Bool

    init(giorno: Int, ora: Int, testo: String, definitivo: Bool) {
        self.giorno = giorno
        self.ora = ora
        self.testo = testo
        self.definitivo = definitivo
    }
}

// MARK: - Riunioni e consigli

@Model
final class Impegno {
    var titolo: String
    var data: Date
    var durata: String          // "2h"
    var tipo: String
    var note: String
    var fatto: Bool

    init(titolo: String, data: Date, durata: String = "", tipo: String = TipoImpegno.consiglio.rawValue, note: String = "", fatto: Bool = false) {
        self.titolo = titolo
        self.data = data
        self.durata = durata
        self.tipo = tipo
        self.note = note
        self.fatto = fatto
    }
}

enum TipoImpegno: String, CaseIterable, Identifiable {
    case consiglio = "Consiglio di classe"
    case collegio = "Collegio docenti"
    case dipartimento = "Dipartimento"
    case scrutini = "Scrutini"
    case colloqui = "Colloqui"
    case corso = "Corso / formazione"
    case altro = "Altro"

    var id: String { rawValue }

    var simbolo: String {
        switch self {
        case .consiglio: return "person.3"
        case .collegio: return "building.columns"
        case .dipartimento: return "books.vertical"
        case .scrutini: return "checkmark.seal"
        case .colloqui: return "person.2.wave.2"
        case .corso: return "graduationcap"
        case .altro: return "calendar"
        }
    }

    var sigla: String {
        switch self {
        case .consiglio: return "CdC"
        case .collegio: return "Collegio"
        case .dipartimento: return "Dip."
        case .scrutini: return "Scrutini"
        case .colloqui: return "Colloqui"
        case .corso: return "Corso"
        case .altro: return "Altro"
        }
    }
}

// MARK: - Dati personali

@Model
final class Profilo {
    var nome: String
    var cognome: String
    var indirizzo: String
    var codiceFiscale: String
    var cellulare: String
    var email: String
    var istituto: String        // vecchio campo singolo: viene travasato in Istituto
    var patente: String
    var targa: String
    var numeroEmergenza: String
    var note: String
    var annoScolastico: String  // "2026/2027"

    init(annoScolastico: String) {
        self.nome = ""
        self.cognome = ""
        self.indirizzo = ""
        self.codiceFiscale = ""
        self.cellulare = ""
        self.email = ""
        self.istituto = ""
        self.patente = ""
        self.targa = ""
        self.numeroEmergenza = ""
        self.note = ""
        self.annoScolastico = annoScolastico
    }

    var nomeCompleto: String {
        [nome, cognome].filter { !$0.isEmpty }.joined(separator: " ")
    }
}

// MARK: - Colloqui con le famiglie

@Model
final class Colloquio {
    var data: Date
    var fatto: Bool
    var esito: String               // che cosa ci si è detti, scritto dopo l'incontro
    var studente: Studente?

    @Relationship(deleteRule: .cascade, inverse: \PuntoColloquio.colloquio)
    var punti: [PuntoColloquio] = []

    init(data: Date, fatto: Bool = false, esito: String = "") {
        self.data = data
        self.fatto = fatto
        self.esito = esito
    }

    var puntiOrdinati: [PuntoColloquio] {
        punti.sorted { $0.ordine < $1.ordine }
    }

    var puntiDaDire: Int {
        punti.filter { !$0.detto }.count
    }

    /// Intestazione della riga: lo studente di cui si parla.
    var intestazione: String {
        guard let studente, !studente.nome.isEmpty else { return "Colloquio" }
        return studente.nome
    }

    /// La classe dello studente, quando c'è.
    var classe: String? {
        studente?.classe?.nome
    }
}

/// Un punto da ricordare durante il colloquio: si spunta mentre lo si dice.
@Model
final class PuntoColloquio {
    var testo: String
    var detto: Bool
    var ordine: Int
    var colloquio: Colloquio?

    init(testo: String, detto: Bool = false, ordine: Int = 0) {
        self.testo = testo
        self.detto = detto
        self.ordine = ordine
    }
}
