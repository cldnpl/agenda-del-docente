import Foundation

/// Lettura di un elenco di studenti incollato o preso da un file:
/// regge l'esportazione di didUP, i copia-incolla da Excel e la lista scritta a mano.
enum ElencoCSV {

    struct Voce: Identifiable, Equatable {
        let id = UUID()
        var nome: String
        var cellulare: String = ""
        var email: String = ""

        static func == (a: Voce, b: Voce) -> Bool {
            a.nome == b.nome && a.cellulare == b.cellulare && a.email == b.email
        }
    }

    /// Analizza il testo riga per riga. Riconosce il punto e virgola o la virgola
    /// come separatore di colonne, salta l'intestazione e la numerazione iniziale.
    static func analizza(_ testo: String) -> [Voce] {
        testo
            .components(separatedBy: .newlines)
            .compactMap(voce(da:))
    }

    static func voce(da riga: String) -> Voce? {
        let pulita = riga.trimmingCharacters(in: .whitespaces)
        guard !pulita.isEmpty else { return nil }

        let campi = separaCampi(pulita)
        guard var nome = campi.first else { return nil }

        nome = ripulisciNome(nome)
        guard !nome.isEmpty, !sembraIntestazione(nome) else { return nil }

        var voce = Voce(nome: nome)
        for campo in campi.dropFirst() {
            let valore = campo.trimmingCharacters(in: .whitespaces)
            if valore.contains("@") {
                voce.email = valore
            } else if valore.filter(\.isNumber).count >= 6 {
                voce.cellulare = valore
            }
        }
        return voce
    }

    // MARK: - Pezzi

    private static func separaCampi(_ riga: String) -> [String] {
        if riga.contains(";") { return riga.components(separatedBy: ";") }
        if riga.contains("\t") { return riga.components(separatedBy: "\t") }

        // Con la virgola bisogna distinguere "Rossi, Mario" (un nome solo)
        // da "Rossi Mario, 333…, mail@x.it" (tre colonne).
        if riga.contains(",") {
            let parti = riga.components(separatedBy: ",")
            let altriCampiHannoDati = parti.dropFirst().contains { parte in
                parte.contains("@") || parte.filter(\.isNumber).count >= 6
            }
            if altriCampiHannoDati || parti.count > 2 { return parti }
        }
        return [riga]
    }

    /// Via la numerazione iniziale ("1.", "12)", "3 -") e gli spazi doppi.
    private static func ripulisciNome(_ testo: String) -> String {
        var nome = testo.trimmingCharacters(in: .whitespaces)
        nome = nome.replacingOccurrences(
            of: "^\\d+\\s*[\\.\\)\\-:]?\\s+",
            with: "",
            options: .regularExpression
        )
        nome = nome.replacingOccurrences(of: ",", with: " ")
        nome = nome.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        return nome.trimmingCharacters(in: .whitespaces)
    }

    private static func sembraIntestazione(_ nome: String) -> Bool {
        let minuscolo = nome.lowercased()
        let intestazioni = ["nome e cognome", "cognome e nome", "nome", "cognome", "alunno", "alunni", "studente", "studenti"]
        return intestazioni.contains(minuscolo)
    }

    // MARK: - Esportazione dei voti

    /// La griglia in CSV: una riga per alunno, una colonna per prova, più la media.
    /// Punto e virgola e virgola decimale, come si aspetta Excel in italiano.
    static func csvVoti(di classe: Classe, secondaria: Bool = false) -> String {
        let prove = classe.prove(secondaria: secondaria)

        var righe: [String] = []
        righe.append((["N.", "Alunno"] + prove.map { intestazione(di: $0) } + ["Media"])
            .map(protetto)
            .joined(separator: ";"))

        for (indice, studente) in classe.studentiOrdinati.enumerated() {
            var riga = ["\(indice + 1)", studente.nome]
            riga += prove.map { studente.voto(perProva: $0)?.valore ?? "" }
            riga.append(studente.media(secondaria: secondaria)
                .map { String(format: "%.2f", $0).replacingOccurrences(of: ".", with: ",") } ?? "")
            righe.append(riga.map(protetto).joined(separator: ";"))
        }

        return righe.joined(separator: "\r\n")
    }

    private static func intestazione(di prova: Prova) -> String {
        let data = Formatters.dataBreve.string(from: prova.data)
        return prova.titolo.isEmpty ? data : "\(prova.titolo) (\(data))"
    }

    /// Le virgolette e i separatori dentro un campo vanno protetti.
    private static func protetto(_ campo: String) -> String {
        guard campo.contains(";") || campo.contains("\"") || campo.contains("\n") else { return campo }
        return "\"" + campo.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
