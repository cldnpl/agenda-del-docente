import SwiftUI
import SwiftData

struct ClassiView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Classe.nome) private var classi: [Classe]
    @State private var nuovaClasse = false
    @State private var percorso: [Classe] = []

    var body: some View {
        NavigationStack(path: $percorso) {
            Group {
                if classi.isEmpty {
                    VistaVuota(
                        simbolo: "person.3",
                        titolo: "Nessuna classe",
                        messaggio: "Aggiungi le tue classi: dentro ciascuna troverai l'elenco degli studenti e la griglia delle valutazioni.",
                        testoAzione: "Aggiungi classe",
                        azione: { nuovaClasse = true }
                    )
                } else {
                    List {
                        ForEach(classi) { classe in
                            NavigationLink(value: classe) {
                                RigaClasse(classe: classe)
                            }
                        }
                        .onDelete { indici in
                            for i in indici { context.delete(classi[i]) }
                        }
                    }
                }
            }
            .navigationTitle("Classi")
            .navigationDestination(for: Classe.self) { ClasseDetailView(classe: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { nuovaClasse = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Aggiungi classe")
                }
            }
            .sheet(isPresented: $nuovaClasse) {
                ModificaClasseView(classe: nil)
            }
            #if DEBUG
            .onAppear {
                if ScorciatoiaDebug.apriPrimaClasse, percorso.isEmpty, let prima = classi.first {
                    percorso = [prima]
                }
            }
            #endif
        }
    }
}

private struct RigaClasse: View {
    let classe: Classe

    var body: some View {
        HStack(spacing: 14) {
            Text(classe.nome)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(Palette.colore(classe.coloreIndice), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 2) {
                if !classe.materia.isEmpty {
                    Text(classe.materia).font(.body)
                }
                Text("\(classe.studenti.count) studenti · \(classe.prove.count) valutazioni")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Nuova / modifica classe

struct ModificaClasseView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let classe: Classe?

    @State private var nome = ""
    @State private var materia = ""
    @State private var coloreIndice = 0

    var body: some View {
        NavigationStack {
            Form {
                Section("Classe") {
                    TextField("Nome (es. 1A)", text: $nome)
                        .textInputAutocapitalization(.characters)
                    TextField("Materia", text: $materia)
                }

                Section("Colore") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: 12) {
                        ForEach(Palette.coloriClasse.indices, id: \.self) { i in
                            Circle()
                                .fill(Palette.colore(i))
                                .frame(height: 34)
                                .overlay {
                                    if i == coloreIndice {
                                        Image(systemName: "checkmark")
                                            .font(.caption.bold())
                                            .foregroundStyle(.white)
                                    }
                                }
                                .onTapGesture { coloreIndice = i }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle(classe == nil ? "Nuova classe" : "Modifica classe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salva") { salva() }
                        .disabled(nome.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let classe {
                    nome = classe.nome
                    materia = classe.materia
                    coloreIndice = classe.coloreIndice
                }
            }
        }
    }

    private func salva() {
        let nomePulito = nome.trimmingCharacters(in: .whitespaces)
        if let classe {
            classe.nome = nomePulito
            classe.materia = materia
            classe.coloreIndice = coloreIndice
        } else {
            context.insert(Classe(nome: nomePulito, materia: materia, coloreIndice: coloreIndice))
        }
        dismiss()
    }
}
