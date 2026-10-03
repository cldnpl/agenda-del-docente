import SwiftUI
import SwiftData
import UniformTypeIdentifiers

/// Importa l'elenco di una classe: si incollano i nomi oppure si apre
/// il file CSV esportato dal registro elettronico.
struct ImportaElencoView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var classe: Classe

    @State private var testo = ""
    @State private var saltaDuplicati = true
    @State private var apriFile = false
    @State private var errore: String?
    @State private var inLettura = false
    @FocusState private var campoAttivo: Bool

    private var voci: [ElencoCSV.Voce] { ElencoCSV.analizza(testo) }

    private var giaPresenti: Set<String> {
        Set(classe.studenti.map { $0.nome.lowercased() })
    }

    private var daImportare: [ElencoCSV.Voce] {
        saltaDuplicati ? voci.filter { !giaPresenti.contains($0.nome.lowercased()) } : voci
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextEditor(text: $testo)
                        .frame(minHeight: 140)
                        .font(.callout)
                        .focused($campoAttivo)
                        .overlay(alignment: .topLeading) {
                            if testo.isEmpty {
                                Text("Alterio Andrea\nAnnunziata Fabio\nAsile Aurora…")
                                    .font(.callout)
                                    .foregroundStyle(.tertiary)
                                    .padding(.top, 8)
                                    .allowsHitTesting(false)
                            }
                        }
                        .accessibilityIdentifier("campoElenco")
                } header: {
                    Text("Incolla l'elenco")
                } footer: {
                    Text("Un alunno per riga. Numerazione, intestazioni e punti e virgola in testa o in coda vengono tolti da sé; se la riga contiene anche cellulare ed e-mail finiscono nella scheda.")
                }

                Section {
                    Button("Apri un file…", systemImage: "doc.badge.plus") { apriFile = true }
                        .accessibilityIdentifier("apriFile")
                    if inLettura {
                        HStack {
                            ProgressView()
                            Text("Leggo il file…").foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Da un file")
                } footer: {
                    Text("Si possono aprire: \(LettoreFile.formatiDescritti). Il contenuto finisce qui sopra, dove si può ancora correggere prima di importare.")
                }

                if !voci.isEmpty {
                    Section {
                        Toggle("Salta chi è già in elenco", isOn: $saltaDuplicati)

                        ForEach(voci) { voce in
                            let duplicato = giaPresenti.contains(voce.nome.lowercased())
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(voce.nome)
                                        .foregroundStyle(duplicato && saltaDuplicati ? .secondary : .primary)
                                    if !voce.cellulare.isEmpty || !voce.email.isEmpty {
                                        Text([voce.cellulare, voce.email].filter { !$0.isEmpty }.joined(separator: " · "))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if duplicato {
                                    Text("già in elenco")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                    } header: {
                        Text("\(voci.count) alunni riconosciuti")
                    }
                }
            }
            .navigationTitle("Importa elenco")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annulla") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Importa \(daImportare.count)") { importa() }
                        .disabled(daImportare.isEmpty)
                        .accessibilityIdentifier("confermaImporta")
                }
            }
            .fileImporter(isPresented: $apriFile,
                          allowedContentTypes: LettoreFile.tipiAccettati) { esito in
                leggi(esito)
            }
            .alert("Non riesco a leggere il file", isPresented: .constant(errore != nil)) {
                Button("Va bene") { errore = nil }
            } message: {
                Text(errore ?? "")
            }
        }
    }

    private func leggi(_ esito: Result<URL, Error>) {
        switch esito {
        case .success(let url):
            inLettura = true
            // Excel, Word e PDF richiedono un po' di lavoro: meglio fuori dal filo principale.
            Task.detached {
                do {
                    let letto = try LettoreFile.testo(da: url)
                    await MainActor.run {
                        testo = letto
                        inLettura = false
                        if letto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            errore = "Il file sembra vuoto."
                        }
                    }
                } catch {
                    await MainActor.run {
                        errore = error.localizedDescription
                        inLettura = false
                    }
                }
            }
        case .failure(let error):
            errore = error.localizedDescription
        }
    }

    private func importa() {
        var ordine = (classe.studenti.map(\.ordine).max() ?? 0) + 1
        for voce in daImportare {
            let studente = Studente(nome: voce.nome,
                                    cellulare: voce.cellulare,
                                    email: voce.email,
                                    ordine: ordine)
            context.insert(studente)
            classe.studenti.append(studente)
            ordine += 1
        }
        dismiss()
    }
}

// MARK: - Esportazione

/// Il CSV dei voti, pronto per essere salvato o inviato.
struct DocumentoCSV: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }

    var testo: String

    init(testo: String) { self.testo = testo }

    init(configuration: ReadConfiguration) throws {
        let dati = configuration.file.regularFileContents ?? Data()
        testo = String(data: dati, encoding: .utf8) ?? ""
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        // Il BOM serve a Excel per riconoscere l'UTF-8 e non storpiare gli accenti.
        var dati = Data([0xEF, 0xBB, 0xBF])
        dati.append(testo.data(using: .utf8) ?? Data())
        return FileWrapper(regularFileWithContents: dati)
    }
}
