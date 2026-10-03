#if DEBUG
import Foundation
import SwiftData

/// Popola l'app con dati finti per provare le schermate.
/// Si attiva lanciando l'app con l'argomento `-seedDemo`.
enum DatiDemo {
    static var richiesto: Bool {
        ProcessInfo.processInfo.arguments.contains("-seedDemo")
    }

    static func popola(_ context: ModelContext) {
        let classi = ["1A", "1B", "2A", "2C", "3B"]
        let nomi = [
            "Alterio Andrea", "Annunziata Fabio", "Asile Aurora", "Borriello Aurora",
            "Di Sieno Manuel", "Fucile Gaia", "Iannotti Silvia", "Insogna Alfonso",
            "Lanzonica Lara", "Lisena Andrea", "Mottalano Anna", "Pernasilico Giuseppe"
        ]

        for (i, nome) in classi.enumerated() {
            let classe = Classe(nome: nome, materia: "Lettere", coloreIndice: i)
            context.insert(classe)

            for (j, studente) in nomi.prefix(8 + i).enumerated() {
                let s = Studente(nome: studente, cellulare: "333 000 00\(j)", email: "", ordine: j)
                s.classe = classe
                context.insert(s)
            }

            for k in 0..<6 {
                let dellaSeconda = k >= 4     // le ultime due sono di educazione civica
                let prova = Prova(
                    titolo: ["Verifica 1", "Orale", "Tema", "Recupero", "Costituzione", "Cittadinanza"][k],
                    data: Calendar.scolastico.date(byAdding: .day, value: -(k * 9), to: .now) ?? .now,
                    tipo: [TipoProva.scritto, .orale, .scritto, .altro, .orale, .scritto][k].rawValue,
                    secondaria: dellaSeconda
                )
                prova.classe = classe
                context.insert(prova)

                for (j, s) in classe.studenti.enumerated() where (j + k) % 3 != 0 {
                    let valori = ["5", "5½", "6", "6½", "7", "7+", "8", "9", "4"]
                    let v = Voto(valore: valori[(j + k) % valori.count])
                    v.studente = s
                    v.prova = prova
                    context.insert(v)
                }
            }
        }

        // Orario
        let griglia: [(Int, Int, String)] = [
            (0, 1, "2C"), (0, 2, "1B"), (1, 1, "3B"), (1, 2, "1B"), (1, 3, "1C"), (1, 4, "3A"),
            (2, 1, "1A"), (2, 2, "2A"), (2, 3, "3B"), (3, 2, "3A"), (4, 1, "2B"), (4, 3, "1C")
        ]
        for (g, o, t) in griglia {
            context.insert(SlotOrario(giorno: g, ora: o, testo: t, definitivo: true))
        }

        // Riunioni
        let cal = Calendar.scolastico
        for (offset, titolo, tipo, durata) in [
            (2, "Consiglio di classe 1A", TipoImpegno.consiglio, "2h"),
            (9, "Collegio docenti", TipoImpegno.collegio, "2h"),
            (16, "Dipartimento di lettere", TipoImpegno.dipartimento, "3h"),
            (40, "Scuola aperta", TipoImpegno.altro, "3h")
        ] as [(Int, String, TipoImpegno, String)] {
            let data = cal.date(byAdding: .day, value: offset, to: .now) ?? .now
            context.insert(Impegno(titolo: titolo, data: data, durata: durata, tipo: tipo.rawValue))
        }

        // Colloqui con le famiglie
        let studentiPrimaClasse = (try? context.fetch(FetchDescriptor<Classe>()))?.first?.studentiOrdinati ?? []
        for (indice, (offset, punti)) in [
            (1, ["Compiti non consegnati da due settimane", "Proporre il recupero del pomeriggio"]),
            (3, ["Complimenti per i progressi in italiano", "Chiedere dell'assenza del 12"]),
            (-6, ["Parlare del comportamento in classe"])
        ].enumerated() as EnumeratedSequence<[(Int, [String])]> {
            let colloquio = Colloquio(
                data: cal.date(byAdding: .day, value: offset, to: .now) ?? .now,
                fatto: offset < 0
            )
            context.insert(colloquio)
            colloquio.studente = studentiPrimaClasse.indices.contains(indice) ? studentiPrimaClasse[indice] : studentiPrimaClasse.first
            for (i, testo) in punti.enumerated() {
                let punto = PuntoColloquio(testo: testo, ordine: i)
                context.insert(punto)
                colloquio.punti.append(punto)
            }
        }

        // Agenda
        for (offset, testo) in [(0, "Correggere i compiti della 2A"), (1, "Ricevimento genitori"), (2, "Portare le fotocopie")] {
            let giorno = cal.date(byAdding: .day, value: offset, to: .now) ?? .now
            context.insert(VoceAgenda(giorno: giorno, testo: testo))
        }
    }
}
#endif

#if DEBUG
/// Apre l'app direttamente su una sezione: `-vista valutazioni`, `-vista orario`…
enum ScorciatoiaDebug {
    static var tab: Int? {
        guard let valore = valore else { return nil }
        switch valore {
        case "agenda": return 0
        case "classi", "studenti", "valutazioni", "registro": return 1
        case "orario": return 2
        case "riunioni", "colloqui": return 3
        case "profilo": return 4
        default: return nil
        }
    }

    static var apriPrimaClasse: Bool {
        ["studenti", "valutazioni", "registro"].contains(valore ?? "")
    }

    static var sezioneColloqui: Bool { valore == "colloqui" }

    private static var valore: String? {
        let argomenti = ProcessInfo.processInfo.arguments
        guard let i = argomenti.firstIndex(of: "-vista"), i + 1 < argomenti.count else { return nil }
        return argomenti[i + 1]
    }
}
#endif
