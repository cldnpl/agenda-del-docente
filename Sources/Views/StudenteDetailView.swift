import SwiftUI
import SwiftData

struct StudenteDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var studente: Studente
    @State private var confermaEliminazione = false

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
                let classe = studente.classe
                ForEach([false, true], id: \.self) { secondaria in
                    let voti = studente.voti
                        .filter { $0.prova?.secondaria == secondaria }
                        .sorted { ($0.prova?.data ?? .distantPast) < ($1.prova?.data ?? .distantPast) }

                    if !voti.isEmpty {
                        Section(classe?.nomeMateria(secondaria: secondaria) ?? "Valutazioni") {
                            ForEach(voti) { voto in
                                VStack(alignment: .leading, spacing: 4) {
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
                                    if !voto.nota.isEmpty {
                                        Text(voto.nota)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }

                            if let media = studente.media(secondaria: secondaria) {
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
            }
        }
        .navigationTitle(studente.nome)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Elimina", role: .destructive) { confermaEliminazione = true }
            }
        }
        .confirmationDialog("Eliminare \(studente.nome)?", isPresented: $confermaEliminazione, titleVisibility: .visible) {
            Button("Elimina", role: .destructive) {
                context.delete(studente)
                dismiss()
            }
            Button("Annulla", role: .cancel) {}
        } message: {
            Text("Verranno eliminate anche le sue valutazioni.")
        }
    }
}

// MARK: - Riordino dell'elenco

/// Il registro vuole un ordine preciso: qui si trascinano le righe della griglia.
struct RiordinaStudentiView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var classe: Classe

    var body: some View {
        NavigationStack {
            List {
                ForEach(classe.studentiOrdinati) { studente in
                    HStack {
                        Text(studente.nome)
                        Spacer()
                    }
                }
                .onMove(perform: sposta)
                .onDelete(perform: elimina)
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Ordine dell'elenco")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fine") { dismiss() }
                }
            }
        }
    }

    private func sposta(_ indici: IndexSet, _ destinazione: Int) {
        var ordinati = classe.studentiOrdinati
        ordinati.move(fromOffsets: indici, toOffset: destinazione)
        for (i, studente) in ordinati.enumerated() { studente.ordine = i }
    }

    private func elimina(_ indici: IndexSet) {
        let ordinati = classe.studentiOrdinati
        for i in indici { context.delete(ordinati[i]) }
    }
}
