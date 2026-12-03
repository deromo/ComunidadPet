import Foundation
import CoreLocation
import Combine

final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private let geocoderManual = CLGeocoder()

    @Published var ultimaUbicacion: CLLocationCoordinate2D?
    @Published var ultimaActualizacionGPS: UUID = UUID()
    @Published var ultimaZonaDetectada: String?
    @Published var estadoAutorizacion: CLAuthorizationStatus = .notDetermined
    @Published var estaBuscandoUbicacion: Bool = false
    @Published var mensajeError: String?

    var permisoDenegado: Bool {
        estadoAutorizacion == .denied || estadoAutorizacion == .restricted
    }

    var permisoPendiente: Bool {
        estadoAutorizacion == .notDetermined
    }

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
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
            mensajeError = "La ubicación está desactivada para ComunidadPet."
        @unknown default:
            estaBuscandoUbicacion = false
        }
    }

    func distancia(hastaLatitud lat: Double, longitud lon: Double) -> CLLocationDistance? {
        guard abs(lat) > 0.0001 || abs(lon) > 0.0001, let actual = ultimaUbicacion else { return nil }
        let origen = CLLocation(latitude: actual.latitude, longitude: actual.longitude)
        return origen.distance(from: CLLocation(latitude: lat, longitude: lon))
    }

    /// "a 350 m", "a 1.2 km" o nil si no hay datos suficientes para calcularla.
    func textoDistancia(latitud lat: Double, longitud lon: Double) -> String? {
        guard let metros = distancia(hastaLatitud: lat, longitud: lon) else { return nil }
        if metros < 60 { return "Muy cerca de ti" }
        let medida = Measurement(value: metros, unit: UnitLength.meters)
        let texto = medida.formatted(
            .measurement(width: .abbreviated, usage: .road, numberFormatStyle: .number.precision(.fractionLength(0...1)))
        )
        return "a \(texto)"
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let estado = manager.authorizationStatus
        DispatchQueue.main.async {
            self.estadoAutorizacion = estado
            switch estado {
            case .authorizedWhenInUse, .authorizedAlways:
                self.estaBuscandoUbicacion = true
                self.mensajeError = nil
                manager.requestLocation()
            case .denied, .restricted:
                self.estaBuscandoUbicacion = false
                self.mensajeError = "La ubicación está desactivada para ComunidadPet."
            default:
                break
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let ubicacion = locations.last else { return }
        DispatchQueue.main.async {
            self.ultimaUbicacion = ubicacion.coordinate
            self.ultimaActualizacionGPS = UUID()
            self.estaBuscandoUbicacion = false
            self.mensajeError = nil
        }

        geocoder.cancelGeocode()
        geocoder.reverseGeocodeLocation(ubicacion) { [weak self] lugares, _ in
            let zona = Self.formatearZona(lugares?.first)
            DispatchQueue.main.async {
                if let zona { self?.ultimaZonaDetectada = zona }
            }
        }
    }

    func geocodificar(coordenada: CLLocationCoordinate2D, alTerminar: @escaping (String?) -> Void) {
        let loc = CLLocation(latitude: coordenada.latitude, longitude: coordenada.longitude)
        geocoderManual.cancelGeocode()
        geocoderManual.reverseGeocodeLocation(loc) { lugares, _ in
            let zona = Self.formatearZona(lugares?.first)
            DispatchQueue.main.async {
                alTerminar(zona)
            }
        }
    }

    private static func formatearZona(_ lugar: CLPlacemark?) -> String? {
        guard let lugar else { return nil }
        let partes = [lugar.subLocality, lugar.locality]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if !partes.isEmpty { return partes.joined(separator: ", ") }
        let respaldo = [lugar.thoroughfare, lugar.administrativeArea]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return respaldo.isEmpty ? nil : respaldo.joined(separator: ", ")
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.estaBuscandoUbicacion = false
            if (error as? CLError)?.code == .denied {
                self.mensajeError = "La ubicación está desactivada para ComunidadPet."
            } else {
                self.mensajeError = "No pudimos obtener tu ubicación. Inténtalo de nuevo en un lugar abierto."
            }
        }
    }
}
