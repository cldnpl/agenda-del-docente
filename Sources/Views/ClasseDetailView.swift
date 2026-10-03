import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ClasseDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var classe: Classe

    @State private var modificaClasse = false
    @State private var riordina = false
    @State private var importa = false
    @State private var esporta = false
    @State private var confermaEliminazione = false

    var body: some View {
        GrigliaClasseView(classe: classe)
            .navigationTitle(classe.nome)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Modifica classe", systemImage: "pencil") { modificaClasse = true }
                        if !classe.studenti.isEmpty {
                            Button("Ordina alfabeticamente", systemImage: "textformat.abc") { ordinaAlfabeticamente() }
                            Button("Riordina elenco", systemImage: "arrow.up.arrow.down") { riordina = true }
                        }
                        Divider()
                        Button("Importa elenco…", systemImage: "square.and.arrow.down") { importa = true }
                        Button("Esporta voti in CSV…", systemImage: "square.and.arrow.up") { esporta = true }
                            .disabled(classe.studenti.isEmpty)
                        Divider()
                        Button("Elimina classe", systemImage: "trash", role: .destructive) { confermaEliminazione = true }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel("Altro")
                    .accessibilityIdentifier("menuClasse")
                }
            }
            .sheet(isPresented: $modificaClasse) {
                ModificaClasseView(classe: classe)
            }
            .sheet(isPresented: $riordina) {
                RiordinaStudentiView(classe: classe)
            }
            .sheet(isPresented: $importa) {
                ImportaElencoView(classe: classe)
            }
            .fileExporter(isPresented: $esporta,
                          document: DocumentoCSV(testo: ElencoCSV.csvVoti(di: classe)),
                          contentType: .commaSeparatedText,
                          defaultFilename: "\(classe.nome) voti") { _ in }
            .confirmationDialog("Eliminare la classe \(classe.nome)?", isPresented: $confermaEliminazione, titleVisibility: .visible) {
                Button("Elimina", role: .destructive) {
                    context.delete(classe)
                    dismiss()
                }
                Button("Annulla", role: .cancel) {}
            } message: {
                Text("Verranno eliminati anche gli studenti e tutte le valutazioni.")
            }
    }

    private func ordinaAlfabeticamente() {
        let ordinati = classe.studenti.sorted {
            $0.nome.localizedCaseInsensitiveCompare($1.nome) == .orderedAscending
        }
        for (i, studente) in ordinati.enumerated() { studente.ordine = i }
    }
}
