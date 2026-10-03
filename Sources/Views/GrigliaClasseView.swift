import SwiftUI
import SwiftData

/// La pagina del registro: gli alunni in riga, le prove in colonna.
/// Elenco e valutazioni sono la stessa griglia, come sul foglio di carta.
struct GrigliaClasseView: View {
    @Environment(\.modelContext) private var context
    @Bindable var classe: Classe
    /// Quale delle due materie si sta guardando.
    var secondaria = false

    @State private var nuovaProva = false
    @State private var cellaSelezionata: Cella?
    @State private var provaDaModificare: Prova?
    @State private var nuovoNome = ""
    @State private var inAggiunta = false
    @FocusState private var campoAttivo: Bool

    private let larghezzaNome: CGFloat = 188
    private let larghezzaCella: CGFloat = 62
    private let altezzaRiga: CGFloat = 44
    private let altezzaIntestazione: CGFloat = 64

    private var prove: [Prova] { classe.prove(secondaria: secondaria) }

    struct Cella: Identifiable {
        let studente: Studente
        let prova: Prova
        var id: String { "\(studente.persistentModelID)-\(prova.persistentModelID)" }
    }

    var body: some View {
        Group {
            if classe.studenti.isEmpty {
                VistaVuota(
                    simbolo: "person.text.rectangle",
                    titolo: "Registro vuoto",
                    messaggio: "Aggiungi gli studenti dal tasto qui sotto: il campo resta aperto per inserire tutta la classe di seguito. Ogni prova diventa una colonna."
                )
            } else {
                griglia
            }
        }
        .safeAreaInset(edge: .bottom) { barraInferiore }
        .sheet(isPresented: $nuovaProva) {
            ModificaProvaView(classe: classe, prova: nil, secondaria: secondaria)
        }
        .sheet(item: $provaDaModificare) { prova in
            ModificaProvaView(classe: classe, prova: prova, secondaria: prova.secondaria)
        }
        .sheet(item: $cellaSelezionata) { cella in
            InserisciVotoView(studente: cella.studente, prova: cella.prova)
                .presentationDetents([.medium, .large])
        }
    }

    // MARK: - Griglia

    private var griglia: some View {
        ScrollView(.vertical) {
            HStack(alignment: .top, spacing: 0) {
                colonnaNomi
                colonneProve
            }
        }
    }

    /// Colonna fissa: numero, nome (porta alla scheda) e media.
    private var colonnaNomi: some View {
        VStack(spacing: 0) {
            Text("Alunno")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .frame(height: altezzaIntestazione)
                .background(Color(.secondarySystemBackground))
                .overlay(alignment: .bottom) { linea() }

            ForEach(Array(classe.studentiOrdinati.enumerated()), id: \.element.persistentModelID) { indice, studente in
                NavigationLink {
                    StudenteDetailView(studente: studente)
                } label: {
                    HStack(spacing: 6) {
                        Text("\(indice + 1)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.tertiary)
                            .frame(width: 18, alignment: .trailing)

                        Text(studente.nome)
                            .font(.footnote)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .truncationMode(.tail)

                        Spacer(minLength: 2)

                        if let media = studente.media(secondaria: secondaria) {
                            Text(String(format: "%.1f", media))
                                .font(.caption2.monospacedDigit().weight(.semibold))
                                .foregroundStyle(Palette.coloreVoto(media))
                        }
                    }
                    .padding(.horizontal, 8)
                    .frame(height: altezzaRiga)
                    .background(sfondoRiga(indice))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .bottom) { linea(sottile: true) }
            }
        }
        .frame(width: larghezzaNome)
        .background(Color(.systemBackground))
        .overlay(alignment: .trailing) {
            Rectangle().fill(Color(.separator)).frame(width: 1)
        }
    }

    /// Colonne scorrevoli: una per prova, più quella per aggiungerne una.
    private var colonneProve: some View {
        ScrollView(.horizontal, showsIndicators: true) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    ForEach(prove) { prova in
                        intestazioneProva(prova)
                    }
                    colonnaNuovaProva
                }

                ForEach(Array(classe.studentiOrdinati.enumerated()), id: \.element.persistentModelID) { indice, studente in
                    HStack(spacing: 0) {
                        ForEach(prove) { prova in
                            cellaVoto(studente: studente, prova: prova, indice: indice)
                        }
                        Color.clear
                            .frame(width: larghezzaCella, height: altezzaRiga)
                            .background(sfondoRiga(indice))
                    }
                }
            }
        }
    }

    private var colonnaNuovaProva: some View {
        Button {
            nuovaProva = true
        } label: {
            VStack(spacing: 3) {
                Image(systemName: "plus")
                    .font(.body.weight(.semibold))
                Text("Prova")
                    .font(.system(size: 10))
            }
            .foregroundStyle(Palette.colore(classe.coloreIndice))
            .frame(width: larghezzaCella, height: altezzaIntestazione)
            .background(Color(.secondarySystemBackground))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Aggiungi prova")
        .accessibilityIdentifier("aggiungiProva")
        .overlay(alignment: .bottom) { linea() }
    }

    private func intestazioneProva(_ prova: Prova) -> some View {
        Button {
            provaDaModificare = prova
        } label: {
            VStack(spacing: 2) {
                Image(systemName: (TipoProva(rawValue: prova.tipo) ?? .altro).simbolo)
                    .font(.caption2)
                    .foregroundStyle(Palette.colore(classe.coloreIndice))
                Text(prova.titolo.isEmpty ? "—" : prova.titolo)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                Text(Formatters.giornoMese.string(from: prova.data))
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 3)
            .frame(width: larghezzaCella, height: altezzaIntestazione)
            .background(Color(.secondarySystemBackground))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { linea() }
        .overlay(alignment: .trailing) { linea(verticale: true, sottile: true) }
    }

    private func cellaVoto(studente: Studente, prova: Prova, indice: Int) -> some View {
        let voto = studente.voto(perProva: prova)
        return Button {
            cellaSelezionata = Cella(studente: studente, prova: prova)
        } label: {
            Text(voto?.valore ?? "")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.coloreVoto(voto?.numero))
                .frame(width: larghezzaCella, height: altezzaRiga)
                .background(sfondoRiga(indice))
                .overlay(alignment: .topTrailing) {
                    // Angolino piegato: questo voto ha una nota.
                    if let voto, !voto.nota.isEmpty {
                        Image(systemName: "text.quote")
                            .font(.system(size: 7))
                            .foregroundStyle(.secondary)
                            .padding(3)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(studente.nome), \(prova.etichettaBreve): \(voto?.valore ?? "nessun voto")")
        .overlay(alignment: .bottom) { linea(sottile: true) }
        .overlay(alignment: .trailing) { linea(verticale: true, sottile: true) }
    }

    // MARK: - Aggiunta degli studenti

    private var barraInferiore: some View {
        VStack(spacing: 8) {
            if inAggiunta {
                HStack(spacing: 10) {
                    Button { chiudiAggiunta() } label: {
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
                        .onSubmit(salvaStudente)
                        .accessibilityIdentifier("campoNuovoStudente")

                    Button("Aggiungi") { salvaStudente() }
                        .buttonStyle(.borderedProminent)
                        .disabled(nuovoNome.trimmingCharacters(in: .whitespaces).isEmpty)
                        .accessibilityIdentifier("confermaStudente")
                }
            } else {
                HStack(spacing: 10) {
                    Button(action: apriAggiunta) {
                        Label("Studente", systemImage: "plus")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("aggiungiStudente")

                    Button { nuovaProva = true } label: {
                        Label("Prova", systemImage: "plus")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.bordered)
                    .disabled(classe.studenti.isEmpty)
                }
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

    private func salvaStudente() {
        let nome = nuovoNome.trimmingCharacters(in: .whitespaces)
        guard !nome.isEmpty else { chiudiAggiunta(); return }
        inserisci(nome: nome)
        nuovoNome = ""
        campoAttivo = true     // pronto per il prossimo
    }

    private func chiudiAggiunta() {
        // Un nome scritto a metà si salva invece di buttarlo via.
        let rimasto = nuovoNome.trimmingCharacters(in: .whitespaces)
        if !rimasto.isEmpty { inserisci(nome: rimasto) }
        inAggiunta = false
        nuovoNome = ""
        campoAttivo = false
    }

    private func inserisci(nome: String) {
        let studente = Studente(nome: nome, ordine: (classe.studenti.map(\.ordine).max() ?? 0) + 1)
        // L'oggetto va inserito nel contesto prima di legarlo alla classe.
        context.insert(studente)
        classe.studenti.append(studente)
    }

    // MARK: - Pezzi di disegno

    private func sfondoRiga(_ indice: Int) -> Color {
        indice.isMultiple(of: 2) ? .clear : Color(.secondarySystemBackground).opacity(0.5)
    }

    private func linea(verticale: Bool = false, sottile: Bool = false) -> some View {
        Rectangle()
            .fill(Color(.separator).opacity(sottile ? 0.5 : 1))
            .frame(width: verticale ? (sottile ? 0.5 : 1) : nil,
                   height: verticale ? nil : (sottile ? 0.5 : 1))
    }
}

// MARK: - Nuova prova (una colonna)

struct ModificaProvaView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let classe: Classe
    let prova: Prova?
    var secondaria = false

    @State private var titolo = ""
    @State private var data = Date.now
    @State private var tipo = TipoProva.orale
    @State private var confermaEliminazione = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Prova") {
                    TextField("Titolo (es. Verifica unità 1)", text: $titolo)
                    DatePicker("Data", selection: $data, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "it_IT"))
                    Picker("Tipo", selection: $tipo) {
                        ForEach(TipoProva.allCases) { t in
                            Label(t.rawValue, systemImage: t.simbolo).tag(t)
                        }
                    }
                }

                if prova != nil {
                    Section {
                        Button("Elimina prova", role: .destructive) { confermaEliminazione = true }
                    } footer: {
                        Text("Elimina la colonna e tutti i voti che contiene.")
                    }
                }
            }
            .navigationTitle(prova == nil ? "Nuova prova di \(classe.nomeMateria(secondaria: secondaria).lowercased())" : "Modifica prova")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annulla") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Salva") { salva() } }
            }
            .onAppear {
                if let prova {
                    titolo = prova.titolo
                    data = prova.data
                    tipo = TipoProva(rawValue: prova.tipo) ?? .orale
                }
            }
            .confirmationDialog("Eliminare la prova?", isPresented: $confermaEliminazione, titleVisibility: .visible) {
                Button("Elimina", role: .destructive) {
                    if let prova { context.delete(prova) }
                    dismiss()
                }
                Button("Annulla", role: .cancel) {}
            }
        }
    }

    private func salva() {
        if let prova {
            prova.titolo = titolo
            prova.data = data
            prova.tipo = tipo.rawValue
        } else {
            let nuova = Prova(titolo: titolo, data: data, tipo: tipo.rawValue, secondaria: secondaria)
            context.insert(nuova)
            classe.prove.append(nuova)
        }
        dismiss()
    }
}

// MARK: - Inserimento voto

struct InserisciVotoView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let studente: Studente
    let prova: Prova

    @State private var valore = ""
    @State private var nota = ""
    @FocusState private var campoVotoAttivo: Bool

    private let rapidi = ["4", "5", "5½", "6", "6½", "7", "7½", "8", "8½", "9", "10", "NC"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Voto", text: $valore)
                        .font(.system(size: 30, weight: .semibold, design: .rounded))
                        .multilineTextAlignment(.center)
                        .focused($campoVotoAttivo)
                        .accessibilityIdentifier("campoVoto")

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 54))], spacing: 8) {
                        ForEach(rapidi, id: \.self) { v in
                            Button(v) { valore = v }
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity, minHeight: 36)
                                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                                .foregroundStyle(Palette.coloreVoto(Voto.numero(da: v)))
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, 4)
                } header: {
                    Text("Voto")
                } footer: {
                    Text("Si può scrivere anche 7+, 6/7 o NC. Lasciare vuoto cancella il voto.")
                }

                Section {
                    TextField("Com'è andata questa prova per \(primoNome)…", text: $nota, axis: .vertical)
                        .lineLimit(4...12)
                        .accessibilityIdentifier("campoNotaVoto")
                } header: {
                    Text("Note")
                } footer: {
                    Text("Vale solo per questo voto: che cosa sapeva, dove ha sbagliato, che cosa riprendere.")
                }
            }
            .navigationTitle(studente.nome)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 1) {
                        Text(studente.nome)
                            .font(.headline)
                        Text("\(prova.etichettaBreve) · \(Formatters.dataBreve.string(from: prova.data))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                ToolbarItem(placement: .cancellationAction) { Button("Annulla") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Salva") { salva() } }
            }
            .onAppear {
                if let voto = studente.voto(perProva: prova) {
                    valore = voto.valore
                    nota = voto.nota
                }
                campoVotoAttivo = true
            }
        }
    }

    private var primoNome: String {
        studente.nome.split(separator: " ").last.map(String.init) ?? studente.nome
    }

    private func salva() {
        let pulito = valore.trimmingCharacters(in: .whitespaces)
        let notaPulita = nota.trimmingCharacters(in: .whitespaces)
        let esistente = studente.voto(perProva: prova)

        if pulito.isEmpty && notaPulita.isEmpty {
            // Cella svuotata del tutto: il voto sparisce.
            if let esistente { context.delete(esistente) }
        } else if let esistente {
            esistente.valore = pulito
            esistente.nota = notaPulita
        } else {
            let voto = Voto(valore: pulito, nota: notaPulita)
            context.insert(voto)
            studente.voti.append(voto)
            prova.voti.append(voto)
        }
        dismiss()
    }
}
