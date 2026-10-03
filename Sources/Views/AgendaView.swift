import SwiftUI
import SwiftData

struct AgendaView: View {
    @Environment(\.modelContext) private var context
    @Query private var voci: [VoceAgenda]
    @Query private var noteSettimana: [NotaSettimana]

    @State private var inizioSettimana = Calendar.scolastico.inizioSettimana(per: .now)
    @State private var giornoInAggiunta: Date?
    @State private var nuovoTesto = ""
    @State private var mostraAnno = false
    @FocusState private var campoAttivo: Bool

    private let cal = Calendar.scolastico

    var body: some View {
        NavigationStack {
            List {
                sezioneNote

                ForEach(cal.giorniSettimana(da: inizioSettimana), id: \.self) { giorno in
                    sezioneGiorno(giorno)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(titoloSettimana)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button { cambiaSettimana(-1) } label: { Image(systemName: "chevron.left") }
                        .accessibilityLabel("Settimana precedente")
                    if !settimanaCorrente {
                        Button("Oggi") {
                            withAnimation { inizioSettimana = cal.inizioSettimana(per: .now) }
                        }
                        .font(.subheadline)
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { cambiaSettimana(1) } label: { Image(systemName: "chevron.right") }
                        .accessibilityLabel("Settimana successiva")
                    Button { mostraAnno = true } label: { Image(systemName: "calendar") }
                        .accessibilityLabel("Calendario dell'anno")
                }
            }
            .sheet(isPresented: $mostraAnno) {
                CalendarioAnnoView()
            }
        }
    }

    // MARK: - Note del docente

    private var sezioneNote: some View {
        Section {
            TextField("Promemoria della settimana…", text: bindingNota, axis: .vertical)
                .lineLimit(1...5)
                .font(.callout)
        } header: {
            Label("Note del docente", systemImage: "note.text")
        }
    }

    private var bindingNota: Binding<String> {
        Binding(
            get: { notaCorrente?.testo ?? "" },
            set: { nuovo in
                if let nota = notaCorrente {
                    nota.testo = nuovo
                } else if !nuovo.isEmpty {
                    context.insert(NotaSettimana(inizioSettimana: inizioSettimana, testo: nuovo))
                }
            }
        )
    }

    private var notaCorrente: NotaSettimana? {
        noteSettimana.first { cal.isDate($0.inizioSettimana, inSameDayAs: inizioSettimana) }
    }

    // MARK: - Giorni

    @ViewBuilder
    private func sezioneGiorno(_ giorno: Date) -> some View {
        let delGiorno = voci(di: giorno)
        let oggi = cal.isDateInToday(giorno)

        Section {
            ForEach(delGiorno) { voce in
                RigaVoce(voce: voce)
            }
            .onDelete { indici in
                for i in indici { context.delete(delGiorno[i]) }
            }

            if giornoInAggiunta == giorno {
                TextField("Cosa c'è da fare?", text: $nuovoTesto)
                    .focused($campoAttivo)
                    .submitLabel(.done)
                    .onSubmit { salvaVoce(giorno) }
                HStack {
                    Button("Annulla") { chiudiAggiunta() }
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Aggiungi") { salvaVoce(giorno) }
                        .disabled(nuovoTesto.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .font(.footnote)
            } else {
                Button {
                    apriAggiunta(giorno)
                } label: {
                    Label("Aggiungi", systemImage: "plus.circle.fill")
                        .font(.callout)
                }
            }
        } header: {
            HStack {
                Text(Formatters.giornoEsteso.string(from: giorno).capitalized)
                    .fontWeight(oggi ? .bold : .regular)
                    .foregroundStyle(oggi ? Palette.colore(0) : .secondary)
                if oggi {
                    Text("oggi")
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Palette.colore(0).opacity(0.15), in: Capsule())
                        .foregroundStyle(Palette.colore(0))
                }
                Spacer()
                if !delGiorno.isEmpty {
                    Text("\(delGiorno.filter { !$0.completata }.count) da fare")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .textCase(nil)
        }
    }

    private func voci(di giorno: Date) -> [VoceAgenda] {
        voci
            .filter { cal.isDate($0.giorno, inSameDayAs: giorno) }
            .sorted { $0.creataIl < $1.creataIl }
    }

    // MARK: - Azioni

    private func apriAggiunta(_ giorno: Date) {
        nuovoTesto = ""
        giornoInAggiunta = giorno
        campoAttivo = true
    }

    private func salvaVoce(_ giorno: Date) {
        let testo = nuovoTesto.trimmingCharacters(in: .whitespaces)
        guard !testo.isEmpty else { chiudiAggiunta(); return }
        context.insert(VoceAgenda(giorno: giorno, testo: testo))
        nuovoTesto = ""
        campoAttivo = true     // resta pronto per la voce successiva
    }

    private func chiudiAggiunta() {
        giornoInAggiunta = nil
        nuovoTesto = ""
        campoAttivo = false
    }

    private func cambiaSettimana(_ delta: Int) {
        guard let nuova = cal.date(byAdding: .weekOfYear, value: delta, to: inizioSettimana) else { return }
        withAnimation { inizioSettimana = nuova }
        chiudiAggiunta()
    }

    private var settimanaCorrente: Bool {
        cal.isDate(inizioSettimana, inSameDayAs: cal.inizioSettimana(per: .now))
    }

    private var titoloSettimana: String {
        let giorni = cal.giorniSettimana(da: inizioSettimana)
        guard let primo = giorni.first, let ultimo = giorni.last else { return "Agenda" }
        let settimana = cal.component(.weekOfYear, from: primo)
        return "\(Formatters.giornoMese.string(from: primo)) – \(Formatters.giornoMese.string(from: ultimo))  ·  sett. \(settimana)"
    }
}

// MARK: - Riga

private struct RigaVoce: View {
    @Bindable var voce: VoceAgenda

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Button {
                withAnimation { voce.completata.toggle() }
            } label: {
                Image(systemName: voce.completata ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(voce.completata ? Palette.colore(2) : .secondary)
            }
            .buttonStyle(.plain)

            TextField("Voce", text: $voce.testo, axis: .vertical)
                .strikethrough(voce.completata, color: .secondary)
                .foregroundStyle(voce.completata ? .secondary : .primary)
        }
    }
}
