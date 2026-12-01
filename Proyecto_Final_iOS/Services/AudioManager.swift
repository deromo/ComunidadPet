import Foundation
import AVFoundation
import AudioToolbox
import Combine
import UIKit

enum TipoSonidoMascota: String, CaseIterable {
    case silbato = "Silbato"
    case ladrido = "Ladrido"
    case maullido = "Maullido"

    var descripcionCorta: String {
        switch self {
        case .silbato: return "El tono de siempre para llamarlo."
        case .ladrido: return "Para perros que responden a otros perros."
        case .maullido: return "Para gatos asustados o escondidos."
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
        case .ladrido: return "dog"
        case .maullido: return "cat"
        case .silbato: return "wind"
        }
    }

    static func desde(archivo: String) -> TipoSonidoMascota {
        allCases.first { $0.nombreArchivo == archivo } ?? .silbato
    }
}

final class AudioManager: NSObject, ObservableObject, AVAudioPlayerDelegate {
    private var reproductor: AVAudioPlayer?
    private var tokenReproduccion = UUID()
    @Published var estaReproduciendo = false
    @Published var sonidoActivo: String? = nil
    @Published var mensajeEstado: String? = nil

    func estaSonando(_ nombre: String) -> Bool {
        estaReproduciendo && sonidoActivo == nombre
    }

    func alternar(_ nombre: String) {
        if estaSonando(nombre) {
            detener()
        } else {
            reproducirSonido(nombre: nombre)
        }
    }

    func reproducirSonido(nombre: String) {
        detener()
        mensajeEstado = nil

        guard let url = Bundle.main.url(forResource: nombre, withExtension: "mp3")
                ?? Bundle.main.url(forResource: nombre, withExtension: "wav") else {
            mensajeEstado = "No se encontró el sonido. Se reprodujo un tono de aviso."
            AudioServicesPlaySystemSound(1005)
            return
        }

        do {
            // .playback suena aunque el iPhone esté en silencio: el silbato tiene que oírse.
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)

            let player = try AVAudioPlayer(contentsOf: url)
            player.prepareToPlay()
            tokenReproduccion = UUID()
            player.delegate = self
            reproductor = player
            guard player.play() else {
                reproductor = nil
                mensajeEstado = "No se pudo reproducir el sonido."
                AudioServicesPlaySystemSound(1005)
                return
            }
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            estaReproduciendo = true
            sonidoActivo = nombre
        } catch {
            estaReproduciendo = false
            sonidoActivo = nil
            mensajeEstado = "No se pudo reproducir el sonido. Se reprodujo un tono de aviso."
            AudioServicesPlaySystemSound(1005)
        }
    }

    func detener() {
        tokenReproduccion = UUID()
        reproductor?.stop()
        reproductor = nil
        if estaReproduciendo { estaReproduciendo = false }
        if sonidoActivo != nil { sonidoActivo = nil }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let token = tokenReproduccion
        DispatchQueue.main.async {
            guard self.tokenReproduccion == token, self.reproductor === player else { return }
            self.reproductor = nil
            self.estaReproduciendo = false
            self.sonidoActivo = nil
            if !flag {
                self.mensajeEstado = "La reproducción falló."
            }
        }
    }
}
