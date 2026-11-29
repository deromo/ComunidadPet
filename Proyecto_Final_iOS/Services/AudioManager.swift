import Foundation
import AVFoundation
import AudioToolbox

enum TipoSonidoMascota: String, CaseIterable {
    case ladrido = "Ladrido"
    case maullido = "Maullido"
    case silbato = "Silbato de llamada"
    
    var nombreArchivo: String {
        switch self {
        case .ladrido: return "ladrido"
        case .maullido: return "maullido"
        case .silbato: return "silbato"
        }
    }
    
    var icono: String {
        switch self {
        case .ladrido: return "dog.fill"
        case .maullido: return "cat.fill"
        case .silbato: return "megaphone.fill"
        }
    }
}

final class AudioManager: ObservableObject {
    private var reproductor: AVAudioPlayer?
    @Published var estaReproduciendo = false
    
    func reproducirSonido(nombre: String) {
        // Busca un archivo .mp3 o .wav con ese nombre dentro del paquete de la app
        if let url = Bundle.main.url(forResource: nombre, withExtension: "mp3") ??
                     Bundle.main.url(forResource: nombre, withExtension: "wav") {
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
                try AVAudioSession.sharedInstance().setActive(true)
                
                reproductor = try AVAudioPlayer(contentsOf: url)
                reproductor?.play()
                estaReproduciendo = true
                
                DispatchQueue.main.asyncAfter(deadline: .now() + (reproductor?.duration ?? 1.5)) {
                    self.estaReproduciendo = false
                }
                return
            } catch {
                print("Error al reproducir audio: \(error.localizedDescription)")
            }
        }
        
        // Respaldo seguro: si aún no suben el .mp3 a Xcode, suena una alerta nativa de iOS
        AudioServicesPlaySystemSound(1005)
    }
    
    func reproducirConfirmacion() {
        // Sonido nativo suave de confirmación al completar una acción
        AudioServicesPlaySystemSound(1057)
    }
}