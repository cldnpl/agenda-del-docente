import SwiftUI
import SwiftData

/// Le pagine delle riunioni: quelle collegiali, mese per mese, e i colloqui con le famiglie.
struct RiunioniView: View {
    @State private var sezione: Sezione = .collegiali

    enum Sezione: String, CaseIterable {
        case collegiali = "Collegiali"
        case famiglie = "Scuola-famiglia"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Sezione", selection: $sezione) {
                    ForEach(Sezione.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)

                Divider()

                switch sezione {
                case .collegiali: RiunioniCollegialiView()
                case .famiglie: ColloquiView()
                }
            }
            .navigationTitle(sezione == .collegiali ? "Riunioni \(AnnoScolastico.etichetta())" : "Colloqui")
            .navigationBarTitleDisplayMode(.inline)
            #if DEBUG
            .onAppear { if ScorciatoiaDebug.sezioneColloqui { sezione = .famiglie } }
            #endif
        }
    }
}

/// Consigli di classe, collegi, dipartimenti e scrutini, un riquadro per mese.
struct RiunioniCollegialiView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Impegno.data) private var impegni: [Impegno]

    @State private var nuovoImpegno: Date?
    @State private var impegnoDaModificare: Impegno?

    private let cal = Calendar.scolastico

    var body: some View {
        ScrollViewReader { scroll in
            List {
                ForEach(AnnoScolastico.mesi(), id: \.self) { mese in
                    sezioneMese(mese).id(mese)
                }
            }
            .listStyle(.insetGrouped)
            .onAppear {
                guard let meseCorrente = AnnoScolastico.mesi().first(where: {
                    cal.isDate($0, equalTo: .now, toGranularity: .month)
                }) else { return }
                scroll.scrollTo(meseCorrente, anchor: .top)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { nuovoImpegno = .now } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Aggiungi impegno")
            }
        }
        .sheet(item: $nuovoImpegno) { data in
            ModificaImpegnoView(impegno: nil, dataIniziale: data)
        }
        .sheet(item: $impegnoDaModificare) { impegno in
            ModificaImpegnoView(impegno: impegno, dataIniziale: impegno.data)
        }
    }

    @ViewBuilder
    private func sezioneMese(_ mese: Date) -> some View {
        let delMese = impegni(di: mese)

        Section {
            if delMese.isEmpty {
                Button {
                    nuovoImpegno = primoGiorno(di: mese)
                } label: {
                    Label("Aggiungi", systemImage: "plus.circle.fill")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            } else {
                ForEach(delMese) { impegno in
                    Button {
                        impegnoDaModificare = impegno
                    } label: {
                        RigaImpegno(impegno: impegno)
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { indici in
                    for i in indici { context.delete(delMese[i]) }
                }

                Button {
                    nuovoImpegno = primoGiorno(di: mese)
                } label: {
                    Label("Aggiungi", systemImage: "plus.circle.fill")
                        .font(.callout)
                }
            }
        } header: {
            HStack {
                Text(Formatters.mese.string(from: mese).capitalized)
                Spacer()
                if !delMese.isEmpty {
                    Text(oreTotali(delMese))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .textCase(nil)
        }
    }

    private func impegni(di mese: Date) -> [Impegno] {
        impegni.filter { cal.isDate($0.data, equalTo: mese, toGranularity: .month) }
    }

    private func primoGiorno(di mese: Date) -> Date {
        cal.isDate(mese, equalTo: .now, toGranularity: .month) ? .now : mese
    }

    private func oreTotali(_ lista: [Impegno]) -> String {
        let ore = lista.compactMap { Double($0.durata.replacingOccurrences(of: "h", with: "").replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)) }
        guard !ore.isEmpty else { return "\(lista.count) impegni" }
        let totale = ore.reduce(0, +)
        return totale == totale.rounded() ? "\(Int(totale))h" : String(format: "%.1fh", totale)
    }
}

private struct RigaImpegno: View {
    @Bindable var impegno: Impegno

    var body: some View {
        HStack(spacing: 12) {
            VStack(spacing: 0) {
                Text(Formatters.giornoNumero.string(from: impegno.data))
                    .font(.headline.monospacedDigit())
                Text(Formatters.ora.string(from: impegno.data))
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(impegno.titolo.isEmpty ? (TipoImpegno(rawValue: impegno.tipo)?.rawValue ?? "Impegno") : impegno.titolo)
                    .strikethrough(impegno.fatto, color: .secondary)
                    .foregroundStyle(impegno.fatto ? .secondary : .primary)
                HStack(spacing: 6) {
                    Label(TipoImpegno(rawValue: impegno.tipo)?.sigla ?? "Altro",
                          systemImage: TipoImpegno(rawValue: impegno.tipo)?.simbolo ?? "calendar")
                    if !impegno.durata.isEmpty {
                        Text("· \(impegno.durata)")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                withAnimation { impegno.fatto.toggle() }
            } label: {
                Image(systemName: impegno.fatto ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(impegno.fatto ? Palette.colore(2) : .secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Nuovo / modifica impegno

struct ModificaImpegnoView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let impegno: Impegno?
    let dataIniziale: Date

    @State private var titolo = ""
    @State private var data = Date.now
    @State private var tipo = TipoImpegno.consiglio
    @State private var durata = ""
    @State private var note = ""

    private let durateRapide = ["1h", "1,5h", "2h", "3h", "4h"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Impegno") {
                    Picker("Tipo", selection: $tipo) {
                        ForEach(TipoImpegno.allCases) { t in
                            Label(t.rawValue, systemImage: t.simbolo).tag(t)
                        }
                    }
                    TextField("Titolo (facoltativo)", text: $titolo)
                    DatePicker("Data e ora", selection: $data)
                        .environment(\.locale, Locale(identifier: "it_IT"))
                }

                Section("Durata") {
                    TextField("Es. 2h", text: $durata)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(durateRapide, id: \.self) { d in
                                Button(d) { durata = d }
                                    .font(.subheadline)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color(.secondarySystemBackground), in: Capsule())
                            }
                        }
                    }
                }

                Section("Note") {
                    TextField("Ordine del giorno, aula…", text: $note, axis: .vertical)
                        .lineLimit(2...6)
                }

                if let impegno {
                    Section {
                        Button("Elimina impegno", role: .destructive) {
                            context.delete(impegno)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(impegno == nil ? "Nuovo impegno" : "Modifica impegno")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annulla") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Salva") { salva() } }
            }
            .onAppear {
                if let impegno {
                    titolo = impegno.titolo
                    data = impegno.data
                    tipo = TipoImpegno(rawValue: impegno.tipo) ?? .consiglio
                    durata = impegno.durata
                    note = impegno.note
                } else {
                    data = dataIniziale
                }
            }
        }
    }

    private func salva() {
        if let impegno {
            impegno.titolo = titolo
            impegno.data = data
            impegno.tipo = tipo.rawValue
            impegno.durata = durata
            impegno.note = note
        } else {
            context.insert(Impegno(titolo: titolo, data: data, durata: durata, tipo: tipo.rawValue, note: note))
        }
        dismiss()
    }
}

extension Date: @retroactive Identifiable {
    public var id: TimeInterval { timeIntervalSince1970 }
}
