import SwiftUI
import SwiftData

/// La pagina "Dati personali", più il riepilogo dell'anno.
struct ProfiloView: View {
    @Environment(\.modelContext) private var context
    @Query private var profili: [Profilo]
    @Query private var classi: [Classe]
    @Query private var impegni: [Impegno]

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

                    Section("Scuola") {
                        campo("Istituto scolastico", testo: Binding(get: { profilo.istituto }, set: { profilo.istituto = $0 }))
                        campo("Anno scolastico", testo: Binding(get: { profilo.annoScolastico }, set: { profilo.annoScolastico = $0 }))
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
        guard profili.isEmpty else { return }
        context.insert(Profilo(annoScolastico: AnnoScolastico.etichetta()))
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
