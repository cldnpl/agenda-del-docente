import SwiftUI
import SwiftData

/// Le pagine "Orario provvisorio" e "Orario definitivo": giorni in colonna, ore in riga.
struct OrarioView: View {
    @Environment(\.modelContext) private var context
    @Query private var slot: [SlotOrario]
    @Query(sort: \Classe.nome) private var classi: [Classe]

    @State private var definitivo = true
    @State private var slotSelezionato: Posizione?

    struct Posizione: Identifiable {
        let giorno: Int
        let ora: Int
        var id: String { "\(giorno)-\(ora)" }
    }

    private let larghezzaOra: CGFloat = 38
    private let altezzaRiga: CGFloat = 48

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Orario", selection: $definitivo) {
                    Text("Provvisorio").tag(false)
                    Text("Definitivo").tag(true)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)

                Divider()

                GeometryReader { geo in
                    let larghezzaCella = max(52, (geo.size.width - larghezzaOra) / CGFloat(GiorniScuola.sigle.count))

                    ScrollView(.vertical) {
                        Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                            GridRow {
                                Color.clear.frame(width: larghezzaOra, height: 34)
                                ForEach(GiorniScuola.sigle.indices, id: \.self) { g in
                                    Text(GiorniScuola.sigle[g])
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                        .frame(width: larghezzaCella, height: 34)
                                        .background(Color(.secondarySystemBackground))
                                }
                            }

                            ForEach(GiorniScuola.ore, id: \.self) { ora in
                                GridRow {
                                    Text("\(ora)")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                        .frame(width: larghezzaOra, height: altezzaRiga)
                                        .background(Color(.secondarySystemBackground))

                                    ForEach(GiorniScuola.sigle.indices, id: \.self) { giorno in
                                        cella(giorno: giorno, ora: ora, larghezza: larghezzaCella)
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.bottom, 24)
                    }
                }
            }
            .navigationTitle("Orario")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Copia dal provvisorio", systemImage: "doc.on.doc") { copia(da: false, a: true) }
                            .disabled(definitivo == false)
                        Button("Copia dal definitivo", systemImage: "doc.on.doc") { copia(da: true, a: false) }
                            .disabled(definitivo == true)
                        Button("Svuota questo orario", systemImage: "trash", role: .destructive) { svuota() }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(item: $slotSelezionato) { posizione in
                ModificaSlotView(
                    giorno: posizione.giorno,
                    ora: posizione.ora,
                    definitivo: definitivo,
                    slotEsistente: slotFor(giorno: posizione.giorno, ora: posizione.ora),
                    classi: classi
                )
                .presentationDetents([.height(300)])
            }
        }
    }

    private func cella(giorno: Int, ora: Int, larghezza: CGFloat) -> some View {
        let s = slotFor(giorno: giorno, ora: ora)
        let classe = classi.first { $0.nome.caseInsensitiveCompare(s?.testo ?? "") == .orderedSame }

        return Button {
            slotSelezionato = Posizione(giorno: giorno, ora: ora)
        } label: {
            Text(s?.testo ?? "")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(classe != nil ? .white : Color.primary)
                .frame(width: larghezza, height: altezzaRiga)
                .background(classe.map { Palette.colore($0.coloreIndice) } ?? Color.clear)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay {
            Rectangle().stroke(Color(.separator).opacity(0.6), lineWidth: 0.5)
        }
    }

    private func slotFor(giorno: Int, ora: Int) -> SlotOrario? {
        slot.first { $0.giorno == giorno && $0.ora == ora && $0.definitivo == definitivo }
    }

    private func copia(da origine: Bool, a destinazione: Bool) {
        for s in slot where s.definitivo == destinazione { context.delete(s) }
        for s in slot where s.definitivo == origine {
            context.insert(SlotOrario(giorno: s.giorno, ora: s.ora, testo: s.testo, definitivo: destinazione))
        }
    }

    private func svuota() {
        for s in slot where s.definitivo == definitivo { context.delete(s) }
    }
}

// MARK: - Modifica di un'ora

struct ModificaSlotView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let giorno: Int
    let ora: Int
    let definitivo: Bool
    let slotEsistente: SlotOrario?
    let classi: [Classe]

    @State private var testo = ""
    @FocusState private var campoAttivo: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("\(GiorniScuola.nomi[giorno]) · \(ora)ª ora")
                    .font(.headline)
                    .padding(.top, 8)

                TextField("Classe o attività", text: $testo)
                    .font(.title2.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .textInputAutocapitalization(.characters)
                    .focused($campoAttivo)
                    .frame(height: 54)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 40)

                if !classi.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(classi) { classe in
                                Button(classe.nome) { testo = classe.nome }
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(Palette.colore(classe.coloreIndice), in: Capsule())
                            }
                            Button("D") { testo = "D" }
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Color(.secondarySystemBackground), in: Capsule())
                        }
                        .padding(.horizontal)
                    }
                }

                Spacer(minLength: 0)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annulla") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Salva") { salva() } }
            }
            .onAppear {
                testo = slotEsistente?.testo ?? ""
                campoAttivo = true
            }
        }
    }

    private func salva() {
        let pulito = testo.trimmingCharacters(in: .whitespaces)
        if pulito.isEmpty {
            if let slotEsistente { context.delete(slotEsistente) }
        } else if let slotEsistente {
            slotEsistente.testo = pulito
        } else {
            context.insert(SlotOrario(giorno: giorno, ora: ora, testo: pulito, definitivo: definitivo))
        }
        dismiss()
    }
}
