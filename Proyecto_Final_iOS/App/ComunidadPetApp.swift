import SwiftUI
import SwiftData

@main
struct ComunidadPetApp: App {
    var body: some Scene {
        WindowGroup {
            MuroPrincipalView()
        }
        .modelContainer(for: PublicacionMascota.self)
    }
}