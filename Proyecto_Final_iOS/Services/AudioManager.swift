import Foundation
import AVFoundation
import AudioToolbox
import Combine

enum TipoSonidoMascota: String, CaseIterable {
    case ladrido = "Ladrido"
    case maullido = "Maullido"
    case silbato = "Silbato de llamada"

    var descripcionCorta: String {
        switch self {
        case .ladrido: return "Llama la atención con un ladrido."
        case .maullido: return "Llama a los gatos con un maullido."
        case .silbato: return "Usa un silbato para llamar a tu mascota."
        }
    }
    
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

final class AudioManager: NSObject, ObservableObject, AVAudioPlayerDelegate {
    private var reproductor: AVAudioPlayer?
    private var tokenReproduccion = UUID()
    @Published var estaReproduciendo = false
    @Published var sonidoActivo: String? = nil
    @Published var mensajeEstado: String? = nil
    
    func reproducirSonido(nombre: String) {
        detener()
        mensajeEstado = nil

        if let url = Bundle.main.url(forResource: nombre, withExtension: "mp3") ??
                     Bundle.main.url(forResource: nombre, withExtension: "wav") {
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
                try AVAudioSession.sharedInstance().setActive(true)
                
                let player = try AVAudioPlayer(contentsOf: url)
                let token = UUID()
                tokenReproduccion = token
                player.delegate = self
                reproductor = player
                guard player.play() else {
                    reproductor = nil
                    mensajeEstado = "No se pudo reproducir el sonido."
                    AudioServicesPlaySystemSound(1005)
                    return
                }
                estaReproduciendo = true
                sonidoActivo = nombre
                return
            } catch {
                mensajeEstado = "No se pudo reproducir el sonido. Se usará un tono de aviso."
            }
        } else {
            mensajeEstado = "No se encontró el archivo de sonido. Se usará un tono de aviso."
        }
        
        estaReproduciendo = false
        sonidoActivo = nil
        AudioServicesPlaySystemSound(1005)
    }

    func detener() {
        tokenReproduccion = UUID()
        reproductor?.stop()
        reproductor = nil
        estaReproduciendo = false
        sonidoActivo = nil
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let token = tokenReproduccion
        DispatchQueue.main.async {
            guard self.tokenReproduccion == token, self.reproductor === player else { return }
            self.reproductor = nil
            self.estaReproduciendo = false
            self.sonidoActivo = nil
            if !flag {
                self.mensajeEstado = "La reproducción falló. Se usará un tono de aviso."
                AudioServicesPlaySystemSound(1005)
            }
        }
    }
    
    func reproducirConfirmacion() {
        AudioServicesPlaySystemSound(1057)
    }
}