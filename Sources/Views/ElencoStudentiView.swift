import SwiftUI
import SwiftData

/// La pagina "Elenco studenti": nome e cognome, cellulare, e-mail.
struct ElencoStudentiView: View {
    @Environment(\.modelContext) private var context
    @Bindable var classe: Classe

    @State private var nuovoNome = ""
    @State private var inAggiunta = false
    @FocusState private var campoAttivo: Bool

    var body: some View {
        List {
            if classe.studenti.isEmpty && !inAggiunta {
                Section {
                    VistaVuota(
                        simbolo: "person.text.rectangle",
                        titolo: "Elenco vuoto",
                        messaggio: "Usa il tasto qui sotto: il campo resta aperto per inserire tutta la classe di seguito."
                    )
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }
            } else {
                Section {
                    ForEach(Array(classe.studentiOrdinati.enumerated()), id: \.element.persistentModelID) { indice, studente in
                        NavigationLink {
                            StudenteDetailView(studente: studente)
                        } label: {
                            HStack(spacing: 12) {
                                Text("\(indice + 1)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.tertiary)
                                    .frame(width: 22, alignment: .trailing)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(studente.nome)
                                    if !studente.cellulare.isEmpty || !studente.email.isEmpty {
                                        Text([studente.cellulare, studente.email].filter { !$0.isEmpty }.joined(separator: " · "))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }

                                Spacer()

                                if let media = studente.media {
                                    Text(String(format: "%.1f", media))
                                        .font(.caption.monospacedDigit().weight(.semibold))
                                        .foregroundStyle(Palette.coloreVoto(media))
                                }
                            }
                        }
                    }
                    .onDelete(perform: elimina)
                    .onMove(perform: sposta)
                } header: {
                    Text("\(classe.studenti.count) studenti")
                }
            }

        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { EditButton() }
        }
        .safeAreaInset(edge: .bottom) { barraAggiunta }
    }

    /// Barra fissa in fondo: diventa campo di testo e resta aperta
    /// per inserire tutta la classe una riga dopo l'altra.
    private var barraAggiunta: some View {
        VStack(spacing: 8) {
            if inAggiunta {
                HStack(spacing: 10) {
                    Button { chiudi() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityLabel("Chiudi")

                    TextField("Cognome e nome", text: $nuovoNome)
                        .textFieldStyle(.roundedBorder)
                        .focused($campoAttivo)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.next)
                        .onSubmit(salva)
                        .accessibilityIdentifier("campoNuovoStudente")

                    Button("Aggiungi") { salva() }
                        .buttonStyle(.borderedProminent)
                        .disabled(nuovoNome.trimmingCharacters(in: .whitespaces).isEmpty)
                        .accessibilityIdentifier("confermaStudente")
                }
            } else {
                Button(action: apriAggiunta) {
                    Label("Aggiungi studente", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("aggiungiStudente")
            }
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .padding(.bottom, 20)
        .background(.bar)
    }

    private func apriAggiunta() {
        inAggiunta = true
        campoAttivo = true
    }

    private func salva() {
        let nome = nuovoNome.trimmingCharacters(in: .whitespaces)
        guard !nome.isEmpty else { chiudi(); return }
        inserisci(nome: nome)
        nuovoNome = ""
        campoAttivo = true     // pronto per il prossimo
    }

    private func inserisci(nome: String) {
        let studente = Studente(nome: nome, ordine: (classe.studenti.map(\.ordine).max() ?? 0) + 1)
        // L'oggetto va inserito nel contesto prima di legarlo alla classe.
        context.insert(studente)
        classe.studenti.append(studente)
    }

    private func chiudi() {
        // Se è rimasto un nome scritto a metà lo si salva invece di buttarlo via.
        let rimasto = nuovoNome.trimmingCharacters(in: .whitespaces)
        if !rimasto.isEmpty { inserisci(nome: rimasto) }
        inAggiunta = false
        nuovoNome = ""
        campoAttivo = false
    }

    private func elimina(_ indici: IndexSet) {
        let ordinati = classe.studentiOrdinati
        for i in indici { context.delete(ordinati[i]) }
    }

    private func sposta(_ indici: IndexSet, _ destinazione: Int) {
        var ordinati = classe.studentiOrdinati
        ordinati.move(fromOffsets: indici, toOffset: destinazione)
        for (i, studente) in ordinati.enumerated() { studente.ordine = i }
    }
}

// MARK: - Scheda studente

struct StudenteDetailView: View {
    @Bindable var studente: Studente

    var body: some View {
        Form {
            Section("Anagrafica") {
                TextField("Cognome e nome", text: $studente.nome)
                    .textInputAutocapitalization(.words)
                TextField("Cellulare", text: $studente.cellulare)
                    .keyboardType(.phonePad)
                TextField("E-mail", text: $studente.email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            Section("Note") {
                TextField("Osservazioni, BES, colloqui…", text: $studente.note, axis: .vertical)
                    .lineLimit(3...10)
            }

            if !studente.voti.isEmpty {
                Section("Valutazioni") {
                    ForEach(studente.voti.sorted { ($0.prova?.data ?? .distantPast) < ($1.prova?.data ?? .distantPast) }) { voto in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(voto.prova?.etichettaBreve ?? "Prova")
                                if let data = voto.prova?.data {
                                    Text(Formatters.dataBreve.string(from: data))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Text(voto.valore)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Palette.coloreVoto(voto.numero))
                        }
                    }

                    if let media = studente.media {
                        HStack {
                            Text("Media").fontWeight(.semibold)
                            Spacer()
                            Text(String(format: "%.2f", media))
                                .font(.body.monospacedDigit().weight(.semibold))
                                .foregroundStyle(Palette.coloreVoto(media))
                        }
                    }
                }
            }
        }
        .navigationTitle(studente.nome)
        .navigationBarTitleDisplayMode(.inline)
    }
}
