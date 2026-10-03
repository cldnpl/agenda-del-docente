import SwiftUI
import SwiftData

@main
struct AgendaDocenteApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .modelContainer(contenitore)
        }
    }

    private let contenitore: ModelContainer = {
        let modelli: [any PersistentModel.Type] = [
            Classe.self, Studente.self, Prova.self, Voto.self,
            VoceAgenda.self, NotaSettimana.self, SlotOrario.self,
            Impegno.self, Profilo.self, Colloquio.self, PuntoColloquio.self,
            Istituto.self
        ]
        let schema = Schema(modelli)

        #if DEBUG
        if DatiDemo.richiesto {
            let configurazione = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            let contenitore = try! ModelContainer(for: schema, configurations: configurazione)
            DatiDemo.popola(contenitore.mainContext)
            return contenitore
        }
        #endif

        return try! ModelContainer(for: schema)
    }()
}
