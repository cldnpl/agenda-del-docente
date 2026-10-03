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

    // Parole che nei file della scuola intestano le colonne: non sono alunni.
    private static let intestazioni = [
        "n", "n.", "nr", "num", "numero", "progr", "progressivo", "id",
        "nome", "cognome", "nome e cognome", "cognome e nome", "nominativo",
        "alunno", "alunni", "studente", "studenti", "allievo", "allievi",
        "cellulare", "cell", "telefono", "tel", "email", "e-mail", "mail",
        "classe", "sezione", "note", "data", "voto", "media",
    ]

    // Righe di apertura dei fogli stampati: «Elenco 1A», «Classe 2B», «A.S. 2026/27».
    private static let aperture = [
        "elenco", "classe", "istituto", "scuola", "anno", "a.s.", "as", "materia", "docente", "prof",
    ]

    /// Analizza il testo riga per riga, togliendo numerazione, intestazioni e
    /// punteggiatura ai bordi.
    static func analizza(_ testo: String) -> [Voce] {
        righe(di: testo).compactMap(voce(da:))
    }

    /// Divide in righe anche quando il file usa solo \r (vecchi Mac) o quando
    /// l'elenco arriva tutto su una riga sola, numerato: «1. Rossi 2. Bianchi».
    static func righe(di testo: String) -> [String] {
        let righe = testo.components(separatedBy: .newlines)
        let utili = righe.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard utili.count <= 1, let unica = utili.first else { return righe }

        let numerati = unica.ranges(di: "[0-9]+\\s*[.)]\\s*")
        guard numerati.count >= 3 else { return righe }

        return numerati.enumerated().map { indice, intervallo in
            let fine = indice + 1 < numerati.count ? numerati[indice + 1].lowerBound : unica.endIndex
            return String(unica[intervallo.upperBound..<fine])
        }
    }

    static func voce(da riga: String) -> Voce? {
        guard !riga.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        guard !sembraIntestazione(riga) else { return nil }

        let campi = separaCampi(riga).map { $0.trimmingCharacters(in: .whitespaces) }

        // Prima colonna vuota, o che contiene solo il numero d'elenco: si saltano.
        guard let indiceNome = campi.firstIndex(where: { !soloNumeroDiElenco($0) && contieneLettere($0) })
        else { return nil }

        var voce = Voce(nome: ripulisciNome(campi[indiceNome]))

        for campo in campi.dropFirst(indiceNome + 1) {
            if campo.contains("@") {
                voce.email = ripulisciBordi(campo)
            } else if campo.filter(\.isNumber).count >= 6 {
                voce.cellulare = ripulisciBordi(campo)
            }
        }

        if campi.count == 1 {
            // Riga senza colonne, come la stampa un PDF: «1 Alterio Andrea 333 1234500».
            if let email = sfila(espressione: "[^\\s;,]+@[^\\s;,]+", da: &voce.nome) {
                voce.email = email
            }
            if let telefono = sfila(espressione: "[+(]?[0-9][0-9 ./()\\-]{5,}$", da: &voce.nome) {
                voce.cellulare = telefono.trimmingCharacters(in: .whitespaces)
            }
            voce.nome = ripulisciNome(voce.nome)
        } else if campi.indices.contains(indiceNome + 1) {
            // Cognome e nome in due colonne separate: «Rossi;Mario;333…».
            let seguente = campi[indiceNome + 1]
            if soloParole(seguente), !parolaDiIntestazione(seguente) {
                voce.nome = (voce.nome + " " + ripulisciNome(seguente))
                    .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
                    .trimmingCharacters(in: .whitespaces)
            }
        }

        return nomeDaPersona(voce.nome) ? voce : nil
    }

    /// Una riga con due o più parole da intestazione di colonna — «N. Cognome e
    /// nome Cellulare» — è il capo della tabella, non un alunno.
    private static func sembraIntestazione(_ riga: String) -> Bool {
        let parole = riga
            .lowercased()
            .components(separatedBy: CharacterSet(charactersIn: " ;,\t"))
            .map { ripulisciBordi($0) }
            .filter { !$0.isEmpty }

        let quante = parole.filter { intestazioni.contains($0) }.count
        return quante >= 2
    }

    // MARK: - Pezzi

    private static func separaCampi(_ riga: String) -> [String] {
        if riga.contains(";") { return riga.components(separatedBy: ";") }
        if riga.contains("\t") { return riga.components(separatedBy: "\t") }

        // «Rossi, Mario» è un nome solo; «Rossi Mario, 333…, mail@x.it» sono tre colonne.
        if riga.contains(",") {
            let parti = riga.components(separatedBy: ",")
            let altriHannoDati = parti.dropFirst().contains { parte in
                parte.contains("@") || parte.filter(\.isNumber).count >= 6
            }
            if altriHannoDati || parti.count > 2 { return parti }
        }
        return [riga]
    }

    /// «1», «1.», «12)», «3 -»: numerazione, non un nome.
    private static func soloNumeroDiElenco(_ campo: String) -> Bool {
        let pulito = campo.trimmingCharacters(in: .whitespaces)
        guard !pulito.isEmpty else { return false }
        return pulito.range(of: "^[0-9]+\\s*[.)\\-:]?$", options: .regularExpression) != nil
    }

    private static func contieneLettere(_ campo: String) -> Bool {
        campo.contains(where: \.isLetter)
    }

    private static func soloParole(_ campo: String) -> Bool {
        let pulito = campo.trimmingCharacters(in: .whitespaces)
        guard !pulito.isEmpty else { return false }
        return pulito.allSatisfy { $0.isLetter || $0.isWhitespace || $0 == "'" || $0 == "\u{2019}" || $0 == "-" }
    }

    private static func parolaDiIntestazione(_ campo: String) -> Bool {
        intestazioni.contains(ripulisciBordi(campo).lowercased())
    }

    /// Un nome di persona ha lettere, non ha cifre e non è l'intestazione di una
    /// colonna né il titolo del foglio.
    private static func nomeDaPersona(_ nome: String) -> Bool {
        guard !nome.isEmpty, !nome.contains(where: \.isNumber) else { return false }
        guard nome.filter(\.isLetter).count >= 2 else { return false }
        guard !parolaDiIntestazione(nome) else { return false }
        let prima = nome.split(separator: " ").first.map(String.init)?.lowercased() ?? ""
        return !aperture.contains(prima)
    }

    /// Il nome arriva pulito: niente numerazione, niente punteggiatura ai bordi,
    /// niente virgolette dei CSV, niente spazi doppi.
    private static func ripulisciNome(_ testo: String) -> String {
        let senzaNumero = testo
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "^[0-9]+\\s*[.)\\-:]?\\s+", with: "", options: .regularExpression)

        return ripulisciBordi(senzaNumero)
            .replacingOccurrences(of: ",", with: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    /// Toglie dal testo il primo pezzo che corrisponde all'espressione e lo restituisce.
    private static func sfila(espressione: String, da testo: inout String) -> String? {
        guard let intervallo = testo.range(of: espressione, options: .regularExpression) else { return nil }
        let trovato = String(testo[intervallo])
        testo.removeSubrange(intervallo)
        testo = testo.trimmingCharacters(in: .whitespaces)
        return trovato
    }

    /// Via punti e virgola, virgole, trattini, punti e virgolette all'inizio e alla fine.
    private static func ripulisciBordi(_ testo: String) -> String {
        let bordi = CharacterSet(charactersIn: " \"'\u{2019};,.-|·•*\t")
        return testo.trimmingCharacters(in: bordi)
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

extension String {
    /// Gli intervalli che corrispondono a un'espressione regolare.
    func ranges(di espressione: String) -> [Range<String.Index>] {
        var trovati: [Range<String.Index>] = []
        var da = startIndex
        while let intervallo = range(of: espressione, options: .regularExpression, range: da..<endIndex) {
            trovati.append(intervallo)
            da = intervallo.upperBound
            if da >= endIndex { break }
        }
        return trovati
    }
}
