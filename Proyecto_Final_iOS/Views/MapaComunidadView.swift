import SwiftUI
import SwiftData
import MapKit

/// Mapa de fondo. Muestra las mismas publicaciones que la lista del panel
/// (comparten categoría y filtro) y se centra en la que esté abierta.
struct MapaComunidadView: View {
    var enPanelLateral: Bool = false

    @EnvironmentObject private var estado: EstadoApp
    @EnvironmentObject private var ubicacion: LocationManager

    @Query(sort: \PublicacionMascota.fechaPublicacion, order: .reverse)
    private var publicaciones: [PublicacionMascota]

    @State private var camara: MapCameraPosition = .userLocation(fallback: .automatic)

    private var visibles: [PublicacionMascota] {
        publicaciones.filter { $0.tieneCoordenadasValidas && estado.incluye($0, ubicacion: ubicacion) }
    }

    private var abierta: PublicacionMascota? {
        estado.ruta.last
    }

    var body: some View {
        Map(position: $camara) {
            UserAnnotation()
            ForEach(visibles) { p in
                Annotation(p.nombreMascota, coordinate: p.coordenada, anchor: .bottom) {
                    Button {
                        estado.abrir(p)
                    } label: {
                        PinMascota(publicacion: p, seleccionado: abierta?.id == p.id)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(p.nombreMascota), \(p.categoria.textoSello)")
                }
            }
        }
        .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
        .mapControls {
            MapUserLocationButton()
            MapCompass()
        }
        .overlay(alignment: .topLeading) {
            Sello(texto: "ComunidadPet", relleno: Paleta.amarillo, inclinacion: -3)
                .padding(.leading, 16)
                .padding(.top, 8)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .onChange(of: estado.ruta) { _, ruta in
            if let p = ruta.last, p.tieneCoordenadasValidas {
                enfocar(p)
            } else if ruta.isEmpty {
                encuadrarTodo()
            }
        }
        .onChange(of: estado.detente) { _, nuevo in
            if nuevo == .minimo, let p = abierta, p.tieneCoordenadasValidas {
                enfocarCompleto(p)
            } else if nuevo == .medium, let p = abierta, p.tieneCoordenadasValidas {
                enfocar(p)
            }
        }
        .onChange(of: estado.categoria) { _, _ in encuadrarTodo() }
        .onChange(of: estado.filtro) { _, _ in encuadrarTodo() }
        .onChange(of: estado.especieFiltro) { _, _ in encuadrarTodo() }
        .onChange(of: estado.radioDistancia) { _, _ in encuadrarTodo() }
        .onAppear {
            reajustarCamara()
        }
        .onChange(of: enPanelLateral) { _, _ in
            reajustarCamara()
        }
        .sensoryFeedback(.selection, trigger: abierta?.id)
    }

    private func reajustarCamara() {
        guard let p = abierta, p.tieneCoordenadasValidas else { return }
        if !enPanelLateral && estado.detente == .minimo {
            enfocarCompleto(p)
        } else {
            enfocar(p)
        }
    }

    /// Centra la publicación en el área libre del mapa (toda la mitad derecha en
    /// horizontal, o la mitad superior en vertical cuando el panel está a media altura).
    private func enfocar(_ p: PublicacionMascota) {
        let ajusteLatitud = enPanelLateral ? 0 : -0.0032
        let centro = CLLocationCoordinate2D(latitude: p.latitud + ajusteLatitud, longitude: p.longitud)
        withAnimation(.smooth(duration: 0.7)) {
            camara = .region(MKCoordinateRegion(
                center: centro,
                span: MKCoordinateSpan(latitudeDelta: enPanelLateral ? 0.014 : 0.016, longitudeDelta: enPanelLateral ? 0.014 : 0.016)
            ))
        }
    }

    /// Cuando el panel está abajo (.minimo), centra el pin en toda el área libre del mapa.
    private func enfocarCompleto(_ p: PublicacionMascota) {
        let ajusteLatitud = enPanelLateral ? 0 : -0.0012
        let centro = CLLocationCoordinate2D(latitude: p.latitud + ajusteLatitud, longitude: p.longitud)
        withAnimation(.smooth(duration: 0.6)) {
            camara = .region(MKCoordinateRegion(
                center: centro,
                span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
            ))
        }
    }

    private func encuadrarTodo() {
        guard estado.ruta.isEmpty else { return }
        withAnimation(.smooth(duration: 0.7)) { camara = .automatic }
    }
}
