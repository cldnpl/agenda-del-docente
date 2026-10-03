import SwiftUI
import SwiftData

struct RootView: View {
    @State private var selezione = 0

    var body: some View {
        TabView(selection: $selezione) {
            AgendaView()
                .tabItem { Label("Agenda", systemImage: "calendar") }
                .tag(0)

            ClassiView()
                .tabItem { Label("Classi", systemImage: "person.3") }
                .tag(1)

            OrarioView()
                .tabItem { Label("Orario", systemImage: "tablecells") }
                .tag(2)

            RiunioniView()
                .tabItem { Label("Riunioni", systemImage: "person.2.badge.gearshape") }
                .tag(3)

            ProfiloView()
                .tabItem { Label("Profilo", systemImage: "person.crop.circle") }
                .tag(4)
        }
        .tint(Palette.colore(0))
        #if DEBUG
        .onAppear { if let tab = ScorciatoiaDebug.tab { selezione = tab } }
        #endif
    }
}
