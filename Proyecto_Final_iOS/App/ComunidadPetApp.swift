import SwiftUI
import SwiftData

@main
struct ComunidadPetApp: App {
    init() {
        Apariencia.configurar()
    }

    var body: some Scene {
        WindowGroup {
            MainTabContainerView()
        }
        .modelContainer(for: PublicacionMascota.self)
    }
}
