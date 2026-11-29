import Foundation
import CoreLocation
import Combine

final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    
    @Published var ultimaUbicacion: CLLocationCoordinate2D?
    @Published var estadoAutorizacion: CLAuthorizationStatus = .notDetermined
    @Published var mensajeError: String?
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func solicitarUbicacion() {
        let estado = manager.authorizationStatus
        switch estado {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            mensajeError = "Permiso de ubicación denegado. Actívalo en Ajustes."
        @unknown default:
            break
        }
    }
    
    // Calcula la distancia legible entre tu posición actual y la publicación
    func distanciaTexto(haciaLatitud lat: Double, longitud lon: Double) -> String {
        guard let actual = ultimaUbicacion, (lat != 0.0 || lon != 0.0) else {
            return "Ubicación registrada"
        }
        
        let puntoActual = CLLocation(latitude: actual.latitude, longitude: actual.longitude)
        let puntoDestino = CLLocation(latitude: lat, longitude: lon)
        let metros = puntoActual.distance(from: puntoDestino)
        
        if metros < 1000 {
            return String(format: "A %.0f m de ti", metros)
        } else {
            return String(format: "A %.1f km de ti", metros / 1000.0)
        }
    }
    
    // MARK: - Delegados de CLLocationManager
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        estadoAutorizacion = manager.authorizationStatus
        if estadoAutorizacion == .authorizedWhenInUse || estadoAutorizacion == .authorizedAlways {
            manager.requestLocation()
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let ubicacion = locations.last {
            DispatchQueue.main.async {
                self.ultimaUbicacion = ubicacion.coordinate
                self.mensajeError = nil
            }
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.mensajeError = "No se pudo obtener el GPS: \(error.localizedDescription)"
        }
    }
}