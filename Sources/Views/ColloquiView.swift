import SwiftUI
import SwiftData

/// Colloqui scuola-famiglia: ogni incontro porta con sé i punti da ricordare.
struct ColloquiView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Colloquio.data) private var colloqui: [Colloquio]
    @State private var nuovoColloquio = false

    var body: some View {
        Group {
            if colloqui.isEmpty {
                VistaVuota(
                    simbolo: "person.2.wave.2",
                    titolo: "Nessun colloquio",
                    messaggio: "Segna gli incontri con le famiglie e prepara, per ciascuno, i punti da ricordare."
                )
            } else {
                List {
                    sezione("In programma", colloqui: inProgramma)
                    sezione("Già fatti", colloqui: passati)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button { nuovoColloquio = true } label: {
                Label("Aggiungi colloquio", systemImage: "plus")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal)
            .padding(.bottom, 20)
            .background(.bar)
        }
        .sheet(isPresented: $nuovoColloquio) {
            NavigationStack { ColloquioDetailView(colloquio: nil) }
        }
    }

    @ViewBuilder
    private func sezione(_ titolo: String, colloqui lista: [Colloquio]) -> some View {
        if !lista.isEmpty {
            Section(titolo) {
                ForEach(lista) { colloquio in
                    NavigationLink {
                        ColloquioDetailView(colloquio: colloquio)
                    } label: {
                        RigaColloquio(colloquio: colloquio)
                    }
                }
                .onDelete { indici in
                    for i in indici { context.delete(lista[i]) }
                }
            }
        }
    }

    private var inProgramma: [Colloquio] {
        colloqui.filter { !$0.fatto }
    }

    private var passati: [Colloquio] {
        colloqui.filter(\.fatto).reversed()
    }
}

private struct RigaColloquio: View {
    let colloquio: Colloquio

    var body: some View {
        HStack(spacing: 12) {
            VStack(spacing: 0) {
                Text(Formatters.giornoNumero.string(from: colloquio.data))
                    .font(.headline.monospacedDigit())
                Text(Formatters.mese.string(from: colloquio.data).prefix(3).lowercased())
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(colloquio.intestazione)
                    .strikethrough(colloquio.fatto, color: .secondary)
                HStack(spacing: 6) {
                    Text(Formatters.ora.string(from: colloquio.data))
                    if !colloquio.luogo.isEmpty { Text("· \(colloquio.luogo)") }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            if colloquio.puntiDaDire > 0 {
                Text("\(colloquio.puntiDaDire)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(minWidth: 20, minHeight: 20)
                    .background(Palette.colore(0), in: Circle())
                    .accessibilityLabel("\(colloquio.puntiDaDire) punti da dire")
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Scheda del colloquio

struct ColloquioDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Classe.nome) private var classi: [Classe]

    /// `nil` quando si sta creando un colloquio nuovo.
    let colloquio: Colloquio?

    @State private var bozza: Colloquio?
    @State private var nuovoPunto = ""
    @FocusState private var campoPuntoAttivo: Bool

    private var corrente: Colloquio? { colloquio ?? bozza }

    var body: some View {
        Form {
            if let corrente {
                Section("Incontro") {
                    TextField("Famiglia o genitore", text: Binding(
                        get: { corrente.nomeFamiglia }, set: { corrente.nomeFamiglia = $0 }))
                        .textInputAutocapitalization(.words)

                    DatePicker("Data e ora", selection: Binding(
                        get: { corrente.data }, set: { corrente.data = $0 }))
                        .environment(\.locale, Locale(identifier: "it_IT"))

                    TextField("Luogo (aula, a distanza…)", text: Binding(
                        get: { corrente.luogo }, set: { corrente.luogo = $0 }))

                    Picker("Studente", selection: Binding(
                        get: { corrente.studente }, set: { corrente.studente = $0 })) {
                        Text("Nessuno").tag(Studente?.none)
                        ForEach(classi) { classe in
                            ForEach(classe.studentiOrdinati) { studente in
                                Text("\(studente.nome) · \(classe.nome)").tag(Studente?.some(studente))
                            }
                        }
                    }
                }

                Section {
                    ForEach(corrente.puntiOrdinati) { punto in
                        RigaPunto(punto: punto)
                    }
                    .onDelete { indici in
                        let ordinati = corrente.puntiOrdinati
                        for i in indici { context.delete(ordinati[i]) }
                    }

                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(Palette.colore(0))
                        TextField("Cosa dire alla famiglia…", text: $nuovoPunto)
                            .focused($campoPuntoAttivo)
                            .submitLabel(.next)
                            .onSubmit { aggiungiPunto(a: corrente) }
                    }
                } header: {
                    Text("Da dire")
                } footer: {
                    Text("Spunta i punti durante il colloquio: il numero sulla riga mostra quanti ne restano.")
                }

                Section("Esito") {
                    TextField("Che cosa ci siamo detti", text: Binding(
                        get: { corrente.esito }, set: { corrente.esito = $0 }), axis: .vertical)
                        .lineLimit(3...10)

                    Toggle("Colloquio fatto", isOn: Binding(
                        get: { corrente.fatto }, set: { corrente.fatto = $0 }))
                }

                if colloquio != nil {
                    Section {
                        Button("Elimina colloquio", role: .destructive) {
                            context.delete(corrente)
                            dismiss()
                        }
                    }
                }
            }
        }
        .navigationTitle(colloquio == nil ? "Nuovo colloquio" : "Colloquio")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if colloquio == nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { annulla() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fine") { dismiss() }
                }
            }
        }
        .onAppear(perform: preparaBozza)
    }

    /// Il colloquio nuovo nasce subito nel contesto, così i punti si possono
    /// aggiungere mentre lo si compila; «Annulla» lo rimuove.
    private func preparaBozza() {
        guard colloquio == nil, bozza == nil else { return }
        let nuovo = Colloquio(nomeFamiglia: "", data: .now)
        context.insert(nuovo)
        bozza = nuovo
    }

    private func annulla() {
        if let bozza { context.delete(bozza) }
        dismiss()
    }

    private func aggiungiPunto(a colloquio: Colloquio) {
        let testo = nuovoPunto.trimmingCharacters(in: .whitespaces)
        guard !testo.isEmpty else { return }
        let punto = PuntoColloquio(testo: testo, ordine: (colloquio.punti.map(\.ordine).max() ?? -1) + 1)
        context.insert(punto)
        colloquio.punti.append(punto)
        nuovoPunto = ""
        campoPuntoAttivo = true     // pronto per il punto successivo
    }
}

private struct RigaPunto: View {
    @Bindable var punto: PuntoColloquio

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Button {
                withAnimation { punto.detto.toggle() }
            } label: {
                Image(systemName: punto.detto ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(punto.detto ? Palette.colore(2) : .secondary)
            }
            .buttonStyle(.plain)

            TextField("Punto", text: $punto.testo, axis: .vertical)
                .strikethrough(punto.detto, color: .secondary)
                .foregroundStyle(punto.detto ? .secondary : .primary)
        }
    }
}
