import SwiftUI
import SwiftData

/// La pagina "Calendario 26/27": i dodici mesi dell'anno scolastico a colpo d'occhio.
struct CalendarioAnnoView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var voci: [VoceAgenda]
    @Query private var impegni: [Impegno]

    private let cal = Calendar.scolastico
    private let colonne = [GridItem(.adaptive(minimum: 150), spacing: 20)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: colonne, spacing: 24) {
                    ForEach(AnnoScolastico.mesi(), id: \.self) { mese in
                        MiniMese(mese: mese, giorniSegnati: giorniSegnati)
                    }
                }
                .padding()
            }
            .navigationTitle("Calendario \(AnnoScolastico.etichetta())")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fine") { dismiss() }
                }
            }
        }
    }

    private var giorniSegnati: Set<Date> {
        var insieme = Set<Date>()
        for v in voci { insieme.insert(cal.startOfDay(for: v.giorno)) }
        for i in impegni { insieme.insert(cal.startOfDay(for: i.data)) }
        return insieme
    }
}

private struct MiniMese: View {
    let mese: Date
    let giorniSegnati: Set<Date>

    private let cal = Calendar.scolastico

    var body: some View {
        VStack(spacing: 6) {
            Text(Formatters.mese.string(from: mese).capitalized)
                .font(.subheadline.weight(.semibold))

            HStack(spacing: 0) {
                ForEach(["L", "M", "M", "G", "V", "S", "D"], id: \.self) { g in
                    Text(g)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            ForEach(settimane, id: \.self) { settimana in
                HStack(spacing: 0) {
                    ForEach(Array(settimana.enumerated()), id: \.offset) { _, giorno in
                        CellaGiorno(giorno: giorno, mese: mese, segnato: giorno.map { giorniSegnati.contains(cal.startOfDay(for: $0)) } ?? false)
                    }
                }
            }
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    /// Griglia del mese: celle vuote prima del primo giorno, poi i giorni.
    private var settimane: [[Date?]] {
        guard let intervallo = cal.range(of: .day, in: .month, for: mese),
              let primo = cal.date(from: cal.dateComponents([.year, .month], from: mese))
        else { return [] }

        // weekday 1 = domenica → indice 6; 2 = lunedì → 0
        let weekday = cal.component(.weekday, from: primo)
        let offset = (weekday + 5) % 7

        var celle: [Date?] = Array(repeating: nil, count: offset)
        celle += intervallo.compactMap { cal.date(byAdding: .day, value: $0 - 1, to: primo) }
        while celle.count % 7 != 0 { celle.append(nil) }

        return stride(from: 0, to: celle.count, by: 7).map { Array(celle[$0..<$0 + 7]) }
    }
}

private struct CellaGiorno: View {
    let giorno: Date?
    let mese: Date
    let segnato: Bool

    private let cal = Calendar.scolastico

    var body: some View {
        ZStack {
            if let giorno {
                let oggi = cal.isDateInToday(giorno)
                Circle()
                    .fill(oggi ? Palette.colore(0) : .clear)
                    .frame(width: 20, height: 20)
                Text(Formatters.giornoNumero.string(from: giorno))
                    .font(.caption2)
                    .foregroundStyle(oggi ? .white : .primary)
                if segnato && !oggi {
                    Circle()
                        .fill(Palette.colore(1))
                        .frame(width: 4, height: 4)
                        .offset(y: 9)
                }
            } else {
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, minHeight: 22)
    }
}
