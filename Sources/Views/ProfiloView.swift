import SwiftUI
import SwiftData

/// La pagina "Dati personali", più il riepilogo dell'anno.
struct ProfiloView: View {
    @Environment(\.modelContext) private var context
    @Query private var profili: [Profilo]
    @Query private var classi: [Classe]
    @Query private var impegni: [Impegno]
    @Query(sort: \Istituto.ordine) private var istituti: [Istituto]

    @State private var nuovaScuola = ""
    @State private var inAggiuntaScuola = false
    @FocusState private var campoScuolaAttivo: Bool

    var body: some View {
        NavigationStack {
            Form {
                if let profilo {
                    Section("Dati personali") {
                        campo("Nome", testo: Binding(get: { profilo.nome }, set: { profilo.nome = $0 }))
                        campo("Cognome", testo: Binding(get: { profilo.cognome }, set: { profilo.cognome = $0 }))
                        campo("Indirizzo", testo: Binding(get: { profilo.indirizzo }, set: { profilo.indirizzo = $0 }))
                        campo("Codice fiscale", testo: Binding(get: { profilo.codiceFiscale }, set: { profilo.codiceFiscale = $0 }), maiuscole: true)
                    }

                    Section("Contatti") {
                        campo("Cellulare", testo: Binding(get: { profilo.cellulare }, set: { profilo.cellulare = $0 }), tastiera: .phonePad)
                        campo("E-mail", testo: Binding(get: { profilo.email }, set: { profilo.email = $0 }), tastiera: .emailAddress)
                        campo("N. emergenza", testo: Binding(get: { profilo.numeroEmergenza }, set: { profilo.numeroEmergenza = $0 }), tastiera: .phonePad)
                    }

                    Section {
                        ForEach(istituti) { istituto in
                            TextField("Nome della scuola", text: Binding(
                                get: { istituto.nome }, set: { istituto.nome = $0 }))
                                .font(.callout)
                        }
                        .onDelete(perform: eliminaScuole)

                        if inAggiuntaScuola {
                            HStack(spacing: 10) {
                                TextField("Nome della scuola", text: $nuovaScuola)
                                    .focused($campoScuolaAttivo)
                                    .submitLabel(.done)
                                    .onSubmit(salvaScuola)
                                    .accessibilityIdentifier("campoNuovaScuola")
                                Button("Aggiungi") { salvaScuola() }
                                    .font(.subheadline)
                                    .disabled(nuovaScuola.trimmingCharacters(in: .whitespaces).isEmpty)
                                    .accessibilityIdentifier("confermaScuola")
                            }
                        } else {
                            Button {
                                inAggiuntaScuola = true
                                campoScuolaAttivo = true
                            } label: {
                                Label(istituti.isEmpty ? "Aggiungi scuola" : "Aggiungi un'altra scuola",
                                      systemImage: "plus.circle.fill")
                                    .font(.callout)
                            }
                            .accessibilityIdentifier("aggiungiScuola")
                        }

                        campo("Anno scolastico", testo: Binding(get: { profilo.annoScolastico }, set: { profilo.annoScolastico = $0 }))
                    } header: {
                        Text(istituti.count > 1 ? "Scuole" : "Scuola")
                    } footer: {
                        if istituti.count > 1 {
                            Text("Con più scuole, ogni classe può dire a quale appartiene: lo si sceglie nella scheda della classe.")
                        }
                    }

                    Section("Altro") {
                        campo("Patente", testo: Binding(get: { profilo.patente }, set: { profilo.patente = $0 }), maiuscole: true)
                        campo("Targa", testo: Binding(get: { profilo.targa }, set: { profilo.targa = $0 }), maiuscole: true)
                    }

                    Section("Note") {
                        TextField("Classi di concorso, sedi, promemoria…",
                                  text: Binding(get: { profilo.note }, set: { profilo.note = $0 }),
                                  axis: .vertical)
                            .lineLimit(3...10)
                    }
                }

                Section("Anno in corso") {
                    if istituti.count > 1 {
                        ForEach(istituti) { istituto in
                            riga(istituto.nome, valore: "\(istituto.classi.count) classi")
                        }
                    }
                    riga("Classi", valore: "\(classi.count)")
                    riga("Studenti", valore: "\(classi.reduce(0) { $0 + $1.studenti.count })")
                    riga("Valutazioni registrate", valore: "\(classi.reduce(0) { $0 + $1.prove.reduce(0) { $0 + $1.voti.count } })")
                    riga("Impegni in calendario", valore: "\(impegni.count)")
                }
            }
            .navigationTitle("Profilo")
            .onAppear(perform: creaProfiloSeManca)
        }
    }

    private var profilo: Profilo? { profili.first }

    private func creaProfiloSeManca() {
        guard let profilo = profili.first else {
            context.insert(Profilo(annoScolastico: AnnoScolastico.etichetta()))
            return
        }
        // La scuola scritta nella vecchia versione diventa la prima dell'elenco.
        Istituto.migraDalProfilo(profilo, istitutiEsistenti: istituti, context: context)
    }

    private func salvaScuola() {
        let nome = nuovaScuola.trimmingCharacters(in: .whitespaces)
        guard !nome.isEmpty else { chiudiAggiuntaScuola(); return }
        context.insert(Istituto(nome: nome, ordine: (istituti.map(\.ordine).max() ?? -1) + 1))
        chiudiAggiuntaScuola()
    }

    private func chiudiAggiuntaScuola() {
        nuovaScuola = ""
        inAggiuntaScuola = false
        campoScuolaAttivo = false
    }

    private func eliminaScuole(_ indici: IndexSet) {
        for i in indici { context.delete(istituti[i]) }
    }

    private func campo(_ etichetta: String,
                       testo: Binding<String>,
                       tastiera: UIKeyboardType = .default,
                       maiuscole: Bool = false) -> some View {
        HStack {
            Text(etichetta)
                .foregroundStyle(.secondary)
                .frame(width: 130, alignment: .leading)
            TextField("", text: testo)
                .keyboardType(tastiera)
                .textInputAutocapitalization(maiuscole ? .characters : .sentences)
                .autocorrectionDisabled(maiuscole || tastiera == .emailAddress)
                .multilineTextAlignment(.trailing)
        }
        .font(.callout)
    }

    private func riga(_ etichetta: String, valore: String) -> some View {
        HStack {
            Text(etichetta)
            Spacer()
            Text(valore)
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }
}
