import Foundation
import SwiftUI

// MARK: - Calendario

extension Calendar {
    /// Calendario italiano: settimana che inizia di lunedì.
    static let scolastico: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "it_IT")
        c.firstWeekday = 2
        return c
    }()

    func inizioSettimana(per data: Date) -> Date {
        let componenti = dateComponents([.yearForWeekOfYear, .weekOfYear], from: data)
        return date(from: componenti) ?? startOfDay(for: data)
    }

    func giorniSettimana(da inizio: Date) -> [Date] {
        (0..<7).compactMap { date(byAdding: .day, value: $0, to: inizio) }
    }
}

// MARK: - Formati

enum Formatters {
    static let giornoMese: DateFormatter = formatter("d MMM")
    static let giornoEsteso: DateFormatter = formatter("EEEE d")
    static let giornoNumero: DateFormatter = formatter("d")
    static let meseAnno: DateFormatter = formatter("MMMM yyyy")
    static let mese: DateFormatter = formatter("MMMM")
    static let dataCompleta: DateFormatter = formatter("EEEE d MMMM yyyy")
    static let dataBreve: DateFormatter = formatter("d MMM yyyy")
    static let ora: DateFormatter = formatter("HH:mm")

    private static func formatter(_ formato: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "it_IT")
        f.calendar = .scolastico
        f.setLocalizedDateFormatFromTemplate(formato)
        f.dateFormat = formato
        return f
    }
}

// MARK: - Anno scolastico

enum AnnoScolastico {
    /// L'anno scolastico corrente: inizia a settembre.
    static func corrente(riferimento: Date = .now) -> (inizio: Int, fine: Int) {
        let cal = Calendar.scolastico
        let anno = cal.component(.year, from: riferimento)
        let mese = cal.component(.month, from: riferimento)
        return mese >= 9 ? (anno, anno + 1) : (anno - 1, anno)
    }

    static func etichetta(riferimento: Date = .now) -> String {
        let a = corrente(riferimento: riferimento)
        return "\(a.inizio)/\(a.fine)"
    }

    /// I dodici mesi dell'anno scolastico, da luglio a giugno, come sull'agenda cartacea.
    static func mesi(riferimento: Date = .now) -> [Date] {
        let a = corrente(riferimento: riferimento)
        let cal = Calendar.scolastico
        return (0..<12).compactMap { offset in
            let mese = 7 + offset
            let anno = mese <= 12 ? a.inizio : a.fine
            let normalizzato = mese <= 12 ? mese : mese - 12
            return cal.date(from: DateComponents(year: anno, month: normalizzato, day: 1))
        }
    }
}

// MARK: - Colori

enum Palette {
    static let coloriClasse: [Color] = [
        Color(red: 0.26, green: 0.38, blue: 0.70),   // blu inchiostro
        Color(red: 0.78, green: 0.35, blue: 0.29),   // rosso corretto
        Color(red: 0.25, green: 0.55, blue: 0.43),   // verde
        Color(red: 0.84, green: 0.59, blue: 0.21),   // ocra
        Color(red: 0.48, green: 0.36, blue: 0.64),   // viola
        Color(red: 0.20, green: 0.54, blue: 0.62),   // petrolio
        Color(red: 0.74, green: 0.42, blue: 0.56),   // rosa antico
        Color(red: 0.42, green: 0.45, blue: 0.50)    // grafite
    ]

    static func colore(_ indice: Int) -> Color {
        coloriClasse[((indice % coloriClasse.count) + coloriClasse.count) % coloriClasse.count]
    }

    /// Verde per le sufficienze piene, ambra per il limite, rosso sotto il 6.
    static func coloreVoto(_ numero: Double?) -> Color {
        guard let numero else { return .secondary }
        switch numero {
        case ..<5.5: return Color(red: 0.78, green: 0.25, blue: 0.22)
        case ..<6: return Color(red: 0.85, green: 0.55, blue: 0.12)
        case ..<7.5: return Color(red: 0.25, green: 0.50, blue: 0.40)
        default: return Color(red: 0.17, green: 0.45, blue: 0.32)
        }
    }
}

// MARK: - Giorni della settimana

enum GiorniScuola {
    static let nomi = ["Lunedì", "Martedì", "Mercoledì", "Giovedì", "Venerdì", "Sabato"]
    static let sigle = ["LUN", "MAR", "MER", "GIO", "VEN", "SAB"]
    static let ore = Array(1...9)
}

// MARK: - Stato vuoto riutilizzabile

struct VistaVuota: View {
    let simbolo: String
    let titolo: String
    let messaggio: String
    var testoAzione: String? = nil
    var azione: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: simbolo)
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(.tertiary)
            Text(titolo)
                .font(.headline)
            Text(messaggio)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if let testoAzione, let azione {
                Button(action: azione) {
                    // Label esplicita: con `Button(_:systemImage:)` l'icona
                    // spariva dentro il bordo prominente.
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                        Text(testoAzione)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                }
                .buttonStyle(.borderedProminent)
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: 320)
        .padding(32)
    }
}
