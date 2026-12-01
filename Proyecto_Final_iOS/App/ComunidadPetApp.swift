import SwiftUI
import SwiftData

@main
struct ComunidadPetApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabContainerView()
        }
        .modelContainer(for: PublicacionMascota.self)
    }
}
