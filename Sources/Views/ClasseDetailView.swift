import SwiftUI
import SwiftData

struct ClasseDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var classe: Classe
    @State private var sezione: Sezione = .studenti
    @State private var modificaClasse = false
    @State private var confermaEliminazione = false

    enum Sezione: String, CaseIterable {
        case studenti = "Elenco studenti"
        case valutazioni = "Valutazioni"
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Sezione", selection: $sezione) {
                ForEach(Sezione.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)

            Divider()

            switch sezione {
            case .studenti: ElencoStudentiView(classe: classe)
            case .valutazioni: ValutazioniView(classe: classe)
            }
        }
        .navigationTitle(classe.nome)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Modifica classe", systemImage: "pencil") { modificaClasse = true }
                    if sezione == .studenti {
                        Button("Ordina alfabeticamente", systemImage: "textformat.abc") { ordinaAlfabeticamente() }
                    }
                    Divider()
                    Button("Elimina classe", systemImage: "trash", role: .destructive) { confermaEliminazione = true }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .confirmationDialog("Eliminare la classe \(classe.nome)?", isPresented: $confermaEliminazione, titleVisibility: .visible) {
            Button("Elimina", role: .destructive) {
                context.delete(classe)
                dismiss()
            }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("Verranno eliminati anche gli studenti e tutte le valutazioni.")
        }
        .sheet(isPresented: $modificaClasse) {
            ModificaClasseView(classe: classe)
        }
        #if DEBUG
        .onAppear { if ScorciatoiaDebug.sezioneValutazioni { sezione = .valutazioni } }
        #endif
    }

    private func ordinaAlfabeticamente() {
        let ordinati = classe.studenti.sorted {
            $0.nome.localizedCaseInsensitiveCompare($1.nome) == .orderedAscending
        }
        for (i, studente) in ordinati.enumerated() { studente.ordine = i }
    }
}
