import SwiftUI
import SwiftData

/// La pagina "Valutazioni": studenti in riga, prove in colonna, come sul registro cartaceo.
struct ValutazioniView: View {
    @Environment(\.modelContext) private var context
    @Bindable var classe: Classe

    @State private var nuovaProva = false
    @State private var cellaSelezionata: Cella?
    @State private var provaDaModificare: Prova?

    private let larghezzaNome: CGFloat = 150
    private let larghezzaCella: CGFloat = 62
    private let altezzaRiga: CGFloat = 44

    struct Cella: Identifiable {
        let studente: Studente
        let prova: Prova
        var id: String { "\(studente.persistentModelID)-\(prova.persistentModelID)" }
    }

    var body: some View {
        Group {
            if classe.studenti.isEmpty {
                VistaVuota(
                    simbolo: "person.badge.plus",
                    titolo: "Prima gli studenti",
                    messaggio: "La griglia si costruisce sull'elenco: aggiungi gli studenti nella scheda «Elenco studenti»."
                )
            } else if classe.prove.isEmpty {
                VistaVuota(
                    simbolo: "square.grid.3x3",
                    titolo: "Nessuna valutazione",
                    messaggio: "Ogni prova è una colonna della griglia. Aggiungi la prima e poi compila i voti toccando le celle.",
                    testoAzione: "Aggiungi prova",
                    azione: { nuovaProva = true }
                )
            } else {
                griglia
            }
        }
        .safeAreaInset(edge: .bottom) {
            if !classe.studenti.isEmpty && !classe.prove.isEmpty {
                Button {
                    nuovaProva = true
                } label: {
                    Label("Aggiungi prova", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 20)
                .background(.bar)
            }
        }
        .sheet(isPresented: $nuovaProva) {
            ModificaProvaView(classe: classe, prova: nil)
        }
        .sheet(item: $provaDaModificare) { prova in
            ModificaProvaView(classe: classe, prova: prova)
        }
        .sheet(item: $cellaSelezionata) { cella in
            InserisciVotoView(studente: cella.studente, prova: cella.prova)
                .presentationDetents([.height(320)])
        }
    }

    // MARK: - Griglia

    private var griglia: some View {
        ScrollView(.vertical) {
            HStack(alignment: .top, spacing: 0) {
                // Colonna fissa con i nomi
                VStack(spacing: 0) {
                    intestazioneNomi
                    ForEach(Array(classe.studentiOrdinati.enumerated()), id: \.element.persistentModelID) { indice, studente in
                        cellaNome(indice: indice, studente: studente)
                    }
                }
                .frame(width: larghezzaNome)
                .background(Color(.systemBackground))
                .overlay(alignment: .trailing) {
                    Rectangle().fill(Color(.separator)).frame(width: 1)
                }

                // Colonne delle prove, scorrevoli
                ScrollView(.horizontal, showsIndicators: true) {
                    VStack(spacing: 0) {
                        HStack(spacing: 0) {
                            ForEach(classe.proveOrdinate) { prova in
                                intestazioneProva(prova)
                            }
                        }
                        ForEach(Array(classe.studentiOrdinati.enumerated()), id: \.element.persistentModelID) { indice, studente in
                            HStack(spacing: 0) {
                                ForEach(classe.proveOrdinate) { prova in
                                    cellaVoto(studente: studente, prova: prova, indice: indice)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var intestazioneNomi: some View {
        Text("Alunno")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .frame(height: 64)
            .background(Color(.secondarySystemBackground))
            .overlay(alignment: .bottom) {
                Rectangle().fill(Color(.separator)).frame(height: 1)
            }
    }

    private func cellaNome(indice: Int, studente: Studente) -> some View {
        HStack(spacing: 6) {
            Text("\(indice + 1)")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.tertiary)
                .frame(width: 18, alignment: .trailing)
            Text(studente.nome)
                .font(.footnote)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .frame(height: altezzaRiga)
        .background(indice.isMultiple(of: 2) ? Color.clear : Color(.secondarySystemBackground).opacity(0.5))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color(.separator).opacity(0.5)).frame(height: 0.5)
        }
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
            .frame(width: larghezzaCella, height: 64)
            .background(Color(.secondarySystemBackground))
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color(.separator)).frame(height: 1)
        }
        .overlay(alignment: .trailing) {
            Rectangle().fill(Color(.separator).opacity(0.5)).frame(width: 0.5)
        }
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
                .background(indice.isMultiple(of: 2) ? Color.clear : Color(.secondarySystemBackground).opacity(0.5))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color(.separator).opacity(0.5)).frame(height: 0.5)
        }
        .overlay(alignment: .trailing) {
            Rectangle().fill(Color(.separator).opacity(0.5)).frame(width: 0.5)
        }
    }
}

// MARK: - Nuova prova (una colonna)

struct ModificaProvaView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let classe: Classe
    let prova: Prova?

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
            .navigationTitle(prova == nil ? "Nuova prova" : "Modifica prova")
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
            let nuova = Prova(titolo: titolo, data: data, tipo: tipo.rawValue)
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
    @FocusState private var campoAttivo: Bool

    private let rapidi = ["4", "5", "5½", "6", "6½", "7", "7½", "8", "8½", "9", "10", "NC"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(spacing: 2) {
                    Text(studente.nome).font(.headline)
                    Text("\(prova.etichettaBreve) · \(Formatters.dataBreve.string(from: prova.data))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 8)

                TextField("Voto", text: $valore)
                    .font(.system(size: 34, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .focused($campoAttivo)
                    .frame(height: 60)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 60)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 54))], spacing: 8) {
                    ForEach(rapidi, id: \.self) { v in
                        Button(v) { valore = v }
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                            .foregroundStyle(Palette.coloreVoto(Voto.numero(da: v)))
                    }
                }
                .padding(.horizontal)

                TextField("Nota (facoltativa)", text: $nota)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)

                Spacer(minLength: 0)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annulla") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Salva") { salva() } }
            }
            .onAppear {
                if let voto = studente.voto(perProva: prova) {
                    valore = voto.valore
                    nota = voto.nota
                }
                campoAttivo = true
            }
        }
    }

    private func salva() {
        let pulito = valore.trimmingCharacters(in: .whitespaces)
        let esistente = studente.voto(perProva: prova)

        if pulito.isEmpty {
            if let esistente { context.delete(esistente) }   // svuotare la cella cancella il voto
        } else if let esistente {
            esistente.valore = pulito
            esistente.nota = nota
        } else {
            let voto = Voto(valore: pulito, nota: nota)
            context.insert(voto)
            studente.voti.append(voto)
            prova.voti.append(voto)
        }
        dismiss()
    }
}
