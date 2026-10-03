import Foundation
import Compression
import PDFKit
import UniformTypeIdentifiers

/// Legge l'elenco della classe da quello che la scuola manda davvero:
/// CSV, testo, Excel, Word, PDF scritti al computer.
enum LettoreFile {

    static let tipiAccettati: [UTType] = [
        .commaSeparatedText,
        .plainText,
        .text,
        .utf8PlainText,
        .tabSeparatedText,
        .spreadsheet,
        .pdf,
        UTType("org.openxmlformats.spreadsheetml.sheet") ?? .data,        // .xlsx
        UTType("org.openxmlformats.wordprocessingml.document") ?? .data,  // .docx
    ]

    static let formatiDescritti = "CSV, TXT, Excel (.xlsx), Word (.docx), PDF con testo selezionabile"

    enum Errore: LocalizedError {
        case formatoVecchio(String)
        case pdfSenzaTesto
        case illeggibile

        var errorDescription: String? {
            switch self {
            case .formatoVecchio(let estensione):
                return "I file \(estensione) non si leggono: aprilo e salvalo come .xlsx o .csv."
            case .pdfSenzaTesto:
                return "In questo PDF non c'è testo da leggere: se è la scansione di un foglio, l'elenco va incollato a mano."
            case .illeggibile:
                return "Non riesco a leggere questo file."
            }
        }
    }

    static func testo(da url: URL) throws -> String {
        let accessibile = url.startAccessingSecurityScopedResource()
        defer { if accessibile { url.stopAccessingSecurityScopedResource() } }

        let estensione = url.pathExtension.lowercased()
        switch estensione {
        case "xlsx": return try testoDaExcel(url)
        case "docx": return try testoDaWord(url)
        case "pdf": return try testoDaPdf(url)
        case "xls", "numbers": throw Errore.formatoVecchio(".\(estensione)")
        default:
            let dati = try Data(contentsOf: url)
            if let testo = String(data: dati, encoding: .utf8) { return testo }
            if let testo = String(data: dati, encoding: .isoLatin1) { return testo }
            throw Errore.illeggibile
        }
    }

    // MARK: - PDF

    private static func testoDaPdf(_ url: URL) throws -> String {
        guard let documento = PDFDocument(url: url) else { throw Errore.illeggibile }

        // PDFKit restituisce già il testo riga per riga: non serve rimetterlo
        // insieme dalle coordinate, serve che il parser sappia leggere righe
        // come «1 Alterio Andrea 333 1234500».
        let testo = (0..<documento.pageCount)
            .compactMap { documento.page(at: $0)?.string }
            .joined(separator: "\n")
        guard !testo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw Errore.pdfSenzaTesto
        }
        return testo
    }

    // MARK: - Excel e Word (zip pieni di XML)

    private static func testoDaExcel(_ url: URL) throws -> String {
        let archivio = try ZipMinimo(url: url)

        let condivise = stringheCondivise(archivio.testo(di: "xl/sharedStrings.xml") ?? "")
        guard let nomeFoglio = archivio.nomi
            .filter({ $0.hasPrefix("xl/worksheets/sheet") && $0.hasSuffix(".xml") })
            .sorted()
            .first,
              let foglio = archivio.testo(di: nomeFoglio)
        else { throw Errore.illeggibile }

        var righe: [String] = []
        for riga in foglio.components(separatedBy: "<row").dropFirst() {
            var celle: [String] = []
            for cella in riga.components(separatedBy: "<c ").dropFirst() {
                let tipo = valore(di: "t", in: cella)
                let contenuto = fra("<v>", "</v>", in: cella)

                if tipo == "inlineStr" {
                    celle.append(testoSemplice(fra("<is>", "</is>", in: cella) ?? ""))
                } else if let contenuto {
                    if tipo == "s", let indice = Int(contenuto), condivise.indices.contains(indice) {
                        celle.append(condivise[indice])
                    } else {
                        celle.append(contenuto)
                    }
                } else {
                    celle.append("")
                }
            }
            righe.append(celle.joined(separator: ";"))
        }
        return righe.joined(separator: "\n")
    }

    private static func testoDaWord(_ url: URL) throws -> String {
        let archivio = try ZipMinimo(url: url)
        guard let documento = archivio.testo(di: "word/document.xml") else { throw Errore.illeggibile }

        return documento
            .replacingOccurrences(of: "</w:p>", with: "\n")
            .replacingOccurrences(of: "</w:tr>", with: "\n")
            .replacingOccurrences(of: "</w:tc>", with: ";")
            .components(separatedBy: "\n")
            .map { testoSemplice($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }

    private static func stringheCondivise(_ xml: String) -> [String] {
        guard !xml.isEmpty else { return [] }
        return xml.components(separatedBy: "<si>").dropFirst().map { pezzo in
            testoSemplice(pezzo.components(separatedBy: "</si>").first ?? "")
        }
    }

    // MARK: - Pezzetti di XML

    private static func fra(_ apertura: String, _ chiusura: String, in testo: String) -> String? {
        guard let inizio = testo.range(of: apertura),
              let fine = testo.range(of: chiusura, range: inizio.upperBound..<testo.endIndex)
        else { return nil }
        return String(testo[inizio.upperBound..<fine.lowerBound])
    }

    private static func valore(di attributo: String, in testo: String) -> String? {
        guard let inizio = testo.range(of: "\(attributo)=\""),
              let fine = testo.range(of: "\"", range: inizio.upperBound..<testo.endIndex)
        else { return nil }
        return String(testo[inizio.upperBound..<fine.lowerBound])
    }

    private static func testoSemplice(_ xml: String) -> String {
        var risultato = ""
        var dentroTag = false
        for carattere in xml {
            switch carattere {
            case "<": dentroTag = true
            case ">": dentroTag = false
            default: if !dentroTag { risultato.append(carattere) }
            }
        }
        return risultato
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&#39;", with: "'")
    }
}

/// Lettore di zip ridotto all'osso: basta per i file di Office.
struct ZipMinimo {
    private var contenuti: [String: Data] = [:]
    var nomi: [String] { Array(contenuti.keys) }

    init(url: URL) throws {
        let dati = try Data(contentsOf: url)
        try self.init(dati: dati)
    }

    init(dati: Data) throws {
        guard let fineDirectory = ZipMinimo.posizioneFineDirectory(in: dati) else {
            throw LettoreFile.Errore.illeggibile
        }

        let quante = Int(dati.intero16(a: fineDirectory + 10))
        var posizione = Int(dati.intero32(a: fineDirectory + 16))

        for _ in 0..<quante {
            guard posizione + 46 <= dati.count, dati.intero32(a: posizione) == 0x02014b50 else { break }

            let metodo = dati.intero16(a: posizione + 10)
            let compresso = Int(dati.intero32(a: posizione + 20))
            let disteso = Int(dati.intero32(a: posizione + 24))
            let lunghezzaNome = Int(dati.intero16(a: posizione + 28))
            let lunghezzaExtra = Int(dati.intero16(a: posizione + 30))
            let lunghezzaCommento = Int(dati.intero16(a: posizione + 32))
            let inizioIntestazione = Int(dati.intero32(a: posizione + 42))

            let nome = String(
                data: dati.subdata(in: (posizione + 46)..<(posizione + 46 + lunghezzaNome)),
                encoding: .utf8
            ) ?? ""

            // L'intestazione locale dice quanto spazio occupano nome ed extra lì.
            if inizioIntestazione + 30 <= dati.count {
                let nomeLocale = Int(dati.intero16(a: inizioIntestazione + 26))
                let extraLocale = Int(dati.intero16(a: inizioIntestazione + 28))
                let inizioDati = inizioIntestazione + 30 + nomeLocale + extraLocale

                if inizioDati + compresso <= dati.count {
                    let grezzo = dati.subdata(in: inizioDati..<(inizioDati + compresso))
                    if metodo == 0 {
                        contenuti[nome] = grezzo
                    } else if let sgonfiato = ZipMinimo.sgonfia(grezzo, dimensioneAttesa: disteso) {
                        contenuti[nome] = sgonfiato
                    }
                }
            }

            posizione += 46 + lunghezzaNome + lunghezzaExtra + lunghezzaCommento
        }

        if contenuti.isEmpty { throw LettoreFile.Errore.illeggibile }
    }

    func testo(di nome: String) -> String? {
        guard let dati = contenuti[nome] else { return nil }
        return String(data: dati, encoding: .utf8)
    }

    private static func posizioneFineDirectory(in dati: Data) -> Int? {
        guard dati.count > 22 else { return nil }
        let minimo = max(0, dati.count - 65_558)
        var i = dati.count - 22
        while i >= minimo {
            if dati.intero32(a: i) == 0x06054b50 { return i }
            i -= 1
        }
        return nil
    }

    /// I dati dentro uno zip sono deflate grezzo, lo stesso di COMPRESSION_ZLIB.
    private static func sgonfia(_ dati: Data, dimensioneAttesa: Int) -> Data? {
        let capacita = max(dimensioneAttesa, dati.count * 8, 64 * 1024)
        var risultato: Data?

        dati.withUnsafeBytes { (ingresso: UnsafeRawBufferPointer) in
            guard let base = ingresso.bindMemory(to: UInt8.self).baseAddress else { return }
            let uscita = UnsafeMutablePointer<UInt8>.allocate(capacity: capacita)
            defer { uscita.deallocate() }

            let scritti = compression_decode_buffer(uscita, capacita, base, dati.count, nil, COMPRESSION_ZLIB)
            if scritti > 0 { risultato = Data(bytes: uscita, count: scritti) }
        }
        return risultato
    }
}

private extension Data {
    func intero16(a posizione: Int) -> UInt16 {
        guard posizione + 2 <= count else { return 0 }
        return UInt16(self[posizione]) | (UInt16(self[posizione + 1]) << 8)
    }

    func intero32(a posizione: Int) -> UInt32 {
        guard posizione + 4 <= count else { return 0 }
        return UInt32(self[posizione])
            | (UInt32(self[posizione + 1]) << 8)
            | (UInt32(self[posizione + 2]) << 16)
            | (UInt32(self[posizione + 3]) << 24)
    }
}
