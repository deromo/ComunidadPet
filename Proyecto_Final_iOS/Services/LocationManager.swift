import Foundation
import CoreLocation
import Combine

final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    
    @Published var ultimaUbicacion: CLLocationCoordinate2D?
    @Published var ultimaActualizacionGPS: UUID = UUID()
    @Published var ultimaZonaDetectada: String?
    @Published var estadoAutorizacion: CLAuthorizationStatus = .notDetermined
    @Published var estaBuscandoUbicacion: Bool = false
    @Published var mensajeError: String?

    var permisoDenegado: Bool {
        estadoAutorizacion == .denied || estadoAutorizacion == .restricted
    }
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        estadoAutorizacion = manager.authorizationStatus
    }
    
    func solicitarUbicacion() {
        let estado = manager.authorizationStatus
        estadoAutorizacion = estado
        switch estado {
        case .notDetermined:
            estaBuscandoUbicacion = true
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            mensajeError = nil
            estaBuscandoUbicacion = true
            manager.requestLocation()
        case .denied, .restricted:
            estaBuscandoUbicacion = false
            mensajeError = "Permiso de ubicación denegado. Actívalo en Ajustes."
        @unknown default:
            estaBuscandoUbicacion = false
            mensajeError = "El estado del permiso de ubicación no es válido."
        }
    }
    
    // Calcula la distancia legible entre tu posición actual y la publicación
    func distanciaTexto(haciaLatitud lat: Double, longitud lon: Double) -> String {
        guard abs(lat) >= 0.0001 || abs(lon) >= 0.0001 else {
            return "Sin ubicacion GPS"
        }
        guard let actual = ultimaUbicacion else {
            return "Ubicacion guardada"
        }
        
        let puntoActual = CLLocation(latitude: actual.latitude, longitude: actual.longitude)
        let puntoDestino = CLLocation(latitude: lat, longitude: lon)
        let metros = puntoActual.distance(from: puntoDestino)
        
        if metros < 1000 {
            return String(format: "A %.0f m de ti", locale: Locale(identifier: "en_US_POSIX"), metros)
        } else {
            return String(format: "A %.1f km de ti", locale: Locale(identifier: "en_US_POSIX"), metros / 1000.0)
        }
    }
    
    // MARK: - Delegados de CLLocationManager
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let estado = manager.authorizationStatus
        DispatchQueue.main.async {
            self.estadoAutorizacion = estado
            if estado == .authorizedWhenInUse || estado == .authorizedAlways {
                self.estaBuscandoUbicacion = true
                self.mensajeError = nil
                manager.requestLocation()
            } else if estado == .denied || estado == .restricted {
                self.estaBuscandoUbicacion = false
                self.mensajeError = "Permiso de ubicación denegado. Actívalo en Ajustes."
            }
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let ubicacion = locations.last {
            DispatchQueue.main.async {
                self.ultimaUbicacion = ubicacion.coordinate
                self.ultimaActualizacionGPS = UUID()
                self.estaBuscandoUbicacion = false
                self.mensajeError = nil
            }
            CLGeocoder().reverseGeocodeLocation(ubicacion) { lugares, _ in
                let zona = lugares?.first.flatMap { lugar -> String? in
                    let partes = [lugar.subLocality, lugar.locality]
                        .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                        .filter { !$0.isEmpty }
                    return partes.isEmpty ? nil : partes.joined(separator: ", ")
                }
                DispatchQueue.main.async {
                    self.ultimaZonaDetectada = zona
                }
            }
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.estaBuscandoUbicacion = false
            self.mensajeError = "No se pudo obtener la ubicación GPS. Inténtalo de nuevo."
        }
    }
}