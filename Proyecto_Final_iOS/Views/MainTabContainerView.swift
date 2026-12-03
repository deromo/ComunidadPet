import SwiftUI
import SwiftData
import UIKit

enum FiltroEstado: String, CaseIterable, Identifiable {
    case todas = "Todas"
    case activas = "Activas"
    case guardadas = "Guardadas"
    case resueltas = "Resueltas"

    var id: Self { self }

    var icono: String {
        switch self {
        case .todas: return "tray.full"
        case .activas: return "circle"
        case .guardadas: return "bookmark"
        case .resueltas: return "checkmark.circle"
        }
    }

    func incluye(_ p: PublicacionMascota) -> Bool {
        switch self {
        case .todas: return true
        case .activas: return !p.resuelto
        case .guardadas: return p.esFavorito
        case .resueltas: return p.resuelto
        }
    }
}

enum OrdenPublicaciones: String, CaseIterable, Identifiable {
    case recientes = "Más recientes"
    case cercanas = "Más cercanas"

    var id: Self { self }

    var icono: String {
        switch self {
        case .recientes: return "clock"
        case .cercanas: return "location.north.line"
        }
    }
}

enum FiltroEspecie: String, CaseIterable, Identifiable {
    case todas = "Todas"
    case perros = "Perros"
    case gatos = "Gatos"
    case otras = "Otras"

    var id: Self { self }

    var icono: String {
        switch self {
        case .todas: return "pawprint"
        case .perros: return "dog.fill"
        case .gatos: return "cat.fill"
        case .otras: return "bird.fill"
        }
    }

    func incluye(_ p: PublicacionMascota) -> Bool {
        switch self {
        case .todas: return true
        case .perros: return p.especie == "Perro"
        case .gatos: return p.especie == "Gato"
        case .otras: return p.especie != "Perro" && p.especie != "Gato"
        }
    }
}

enum RadioDistancia: String, CaseIterable, Identifiable {
    case sinLimite = "Sin límite"
    case dosKm = "Hasta 2 km"
    case cincoKm = "Hasta 5 km"
    case diezKm = "Hasta 10 km"

    var id: Self { self }

    var icono: String {
        switch self {
        case .sinLimite: return "globe.americas"
        case .dosKm, .cincoKm, .diezKm: return "dot.radiowaves.left.and.right"
        }
    }

    var metrosMaximos: Double? {
        switch self {
        case .sinLimite: return nil
        case .dosKm: return 2_000
        case .cincoKm: return 5_000
        case .diezKm: return 10_000
        }
    }

    func incluye(_ p: PublicacionMascota, ubicacion: LocationManager?) -> Bool {
        guard let limite = metrosMaximos, let ubicacion, ubicacion.ultimaUbicacion != nil else {
            return true
        }
        guard let d = ubicacion.distancia(hastaLatitud: p.latitud, longitud: p.longitud) else {
            return false
        }
        return d <= limite
    }
}

extension PresentationDetent {
    /// Altura del panel cuando se quiere ver el mapa: solo el encabezado.
    static let minimo = PresentationDetent.height(232)
}

/// Estado compartido entre el mapa y el panel: qué se filtra, qué publicación
/// está abierta y qué tan arriba está el panel.
final class EstadoApp: ObservableObject {
    @Published var categoria: CategoriaPublicacion? = nil
    @Published var filtro: FiltroEstado = .todas
    @Published var especieFiltro: FiltroEspecie = .todas
    @Published var radioDistancia: RadioDistancia = .sinLimite
    @Published var orden: OrdenPublicaciones = .recientes
    @Published var mostrarNuevaPublicacion = false
    @Published var mostrarResumenColonia = false
    @Published var modalDetalleAbierto = false
    @Published var ruta: [PublicacionMascota] = []
    @Published var detente: PresentationDetent = .medium

    var tieneModalAbierto: Bool {
        mostrarNuevaPublicacion || mostrarResumenColonia || modalDetalleAbierto
    }

    var hayFiltrosActivos: Bool {
        filtro != .todas || especieFiltro != .todas || radioDistancia != .sinLimite || orden != .recientes
    }

    func incluye(_ p: PublicacionMascota, ubicacion: LocationManager? = nil) -> Bool {
        (categoria == nil || p.categoria == categoria)
            && filtro.incluye(p)
            && especieFiltro.incluye(p)
            && radioDistancia.incluye(p, ubicacion: ubicacion)
    }

    func abrir(_ p: PublicacionMascota) {
        ruta = [p]
        if detente == .minimo { detente = .medium }
    }

    func restablecerFiltros() {
        filtro = .todas
        especieFiltro = .todas
        radioDistancia = .sinLimite
        orden = .recientes
    }

    /// Después de publicar o editar, quita los filtros que ocultarían la publicación.
    func revelar(_ p: PublicacionMascota, ubicacion: LocationManager? = nil) {
        if let categoria, categoria != p.categoria { self.categoria = nil }
        if !filtro.incluye(p) { filtro = .todas }
        if !especieFiltro.incluye(p) { especieFiltro = .todas }
        if !radioDistancia.incluye(p, ubicacion: ubicacion) { radioDistancia = .sinLimite }
    }
}

/// Acciones que se repiten en la lista, el mapa y el detalle.
struct AccionesPublicacion {
    let contexto: ModelContext
    let avisos: CentroAvisos

    func alternarFavorito(_ p: PublicacionMascota) {
        withAnimation(.snappy) { p.esFavorito.toggle() }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        avisos.mostrar(
            p.esFavorito ? "Guardada" : "Se quitó de Guardadas",
            icono: p.esFavorito ? "bookmark.fill" : "bookmark.slash"
        )
    }

    func alternarResuelto(_ p: PublicacionMascota) {
        withAnimation(.snappy) { p.resuelto.toggle() }
        if p.resuelto {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            avisos.mostrar(
                "Marcada como \(p.categoria.etiquetaResuelto.lowercased())",
                icono: "checkmark",
                accion: "Deshacer"
            ) {
                withAnimation(.snappy) { p.resuelto = false }
            }
        } else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            avisos.mostrar("Publicación reabierta", icono: "arrow.uturn.backward")
        }
    }

    func eliminar(_ p: PublicacionMascota) {
        let copia = CopiaPublicacion(p)
        withAnimation(.snappy) { contexto.delete(p) }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        avisos.mostrar("Publicación eliminada", icono: "trash", accion: "Deshacer") { [contexto] in
            withAnimation(.snappy) { contexto.insert(copia.restaurar()) }
        }
    }

    func copiarTelefono(_ p: PublicacionMascota) {
        UIPasteboard.general.string = p.telefonoContacto
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        avisos.mostrar("Teléfono copiado", icono: "doc.on.doc")
    }

    func copiarEnlaceMapa(_ p: PublicacionMascota) {
        guard let url = p.enlaceMapas else {
            avisos.mostrar("Esta publicación no tiene ubicación en mapa", icono: "mappin.slash")
            return
        }
        UIPasteboard.general.string = url.absoluteString
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        avisos.mostrar("Enlace del mapa copiado", icono: "mappin.and.ellipse")
    }

    @MainActor
    func compartirCartel(_ p: PublicacionMascota) {
        guard let imagen = GeneradorCartel.renderizar(p) else {
            avisos.mostrar("No se pudo crear el cartel", icono: "exclamationmark.triangle")
            return
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let actividad = UIActivityViewController(activityItems: [imagen, p.textoParaCompartir], applicationActivities: nil)
        guard let escena = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              var cima = escena.windows.first(where: \.isKeyWindow)?.rootViewController else { return }
        while let presentado = cima.presentedViewController { cima = presentado }
        if let pop = actividad.popoverPresentationController {
            pop.sourceView = cima.view
            pop.sourceRect = CGRect(x: cima.view.bounds.midX, y: cima.view.bounds.midY, width: 1, height: 1)
            pop.permittedArrowDirections = []
        }
        cima.present(actividad, animated: true)
    }
}

/// Pantalla adaptativa: en vertical funciona como Encontrar de Apple (mapa de fondo y
/// panel deslizable), y en horizontal pasa a un split lateral (panel izquierdo + mapa).
struct MainTabContainerView: View {
    @StateObject private var ubicacion = LocationManager()
    @StateObject private var audio = AudioManager()
    @StateObject private var avisos = CentroAvisos()
    @StateObject private var estado = EstadoApp()

    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @AppStorage("bienvenidaVista") private var bienvenidaVista = false
    @State private var mostrarBienvenida = false
    @State private var enHorizontal = false

    private var panelSheetVisible: Binding<Bool> {
        Binding(get: { bienvenidaVista && !mostrarBienvenida && !enHorizontal }, set: { _ in })
    }

    var body: some View {
        GeometryReader { geo in
            let horizontal = verticalSizeClass == .compact || geo.size.width > geo.size.height
            Group {
                if enHorizontal {
                    HStack(spacing: 0) {
                        if bienvenidaVista && !mostrarBienvenida {
                            MuroPrincipalView(enHorizontal: true)
                                .frame(width: min(max(geo.size.width * 0.44, 320), 420))
                                .background(Paleta.papel)
                                .overlay(alignment: .trailing) {
                                    Rectangle().fill(Paleta.tinta).frame(width: 2)
                                }
                        }
                        MapaComunidadView(enPanelLateral: true)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .ignoresSafeArea(edges: [.vertical, .trailing])
                    }
                    .ignoresSafeArea(.keyboard)
                } else {
                    MapaComunidadView(enPanelLateral: false)
                        .ignoresSafeArea()
                }
            }
            .onAppear { enHorizontal = horizontal }
            .onChange(of: horizontal) { _, nuevo in
                if !estado.tieneModalAbierto { enHorizontal = nuevo }
            }
            .onChange(of: estado.tieneModalAbierto) { _, abierto in
                if !abierto { enHorizontal = horizontal }
            }
        }
        .sheet(isPresented: panelSheetVisible) {
            MuroPrincipalView(enHorizontal: false)
                .presentationDetents([.minimo, .medium, .large], selection: $estado.detente)
                .presentationBackgroundInteraction(.enabled(upThrough: .medium))
                .presentationBackground(Paleta.papel)
                .presentationCornerRadius(28)
                .presentationDragIndicator(.visible)
                .interactiveDismissDisabled()
        }
        .fullScreenCover(isPresented: $mostrarBienvenida, onDismiss: {
            // El panel aparece cuando la bienvenida terminó de cerrarse,
            // y el permiso se pide después de haber explicado para qué es.
            bienvenidaVista = true
            ubicacion.solicitarUbicacion()
        }) {
            BienvenidaView {
                mostrarBienvenida = false
            }
        }
        .onAppear {
            if bienvenidaVista {
                ubicacion.solicitarUbicacion()
            } else {
                mostrarBienvenida = true
            }
        }
        .tint(Paleta.tinta)
        .environmentObject(ubicacion)
        .environmentObject(audio)
        .environmentObject(avisos)
        .environmentObject(estado)
    }
}

// MARK: - Bienvenida

struct BienvenidaView: View {
    var alContinuar: () -> Void
    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private let puntos: [(icono: String, color: Color, titulo: String, texto: String)] = [
        ("magnifyingglass", CategoriaPublicacion.extraviado.color, "Avisa cuando se pierda",
         "Publica una foto, la zona y tu teléfono. Tus vecinos la verán en el mapa."),
        ("location.fill", CategoriaPublicacion.paseo.color, "Mira qué pasa cerca",
         "Cada publicación dice a qué distancia está de ti."),
        ("house.fill", CategoriaPublicacion.adopcion.color, "Adopta o sal a pasear",
         "También hay mascotas buscando hogar y paseos en grupo por la colonia.")
    ]

    var body: some View {
        Group {
            if verticalSizeClass == .compact {
                HStack(alignment: .center, spacing: 28) {
                    VStack(alignment: .leading, spacing: 14) {
                        encabezado
                        Spacer(minLength: 0)
                        pie
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    ScrollView(showsIndicators: false) {
                        listaPuntos
                            .padding(.vertical, 8)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 20)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 32) {
                            encabezado
                                .padding(.top, 48)
                            listaPuntos
                        }
                        .padding(.horizontal, 28)
                    }

                    pie
                        .padding(.horizontal, 28)
                        .padding(.top, 12)
                        .padding(.bottom, 20)
                }
            }
        }
        .background(Paleta.papel)
        .onAppear { visible = true }
    }

    private var encabezado: some View {
        VStack(alignment: .leading, spacing: 10) {
            Sello(texto: "ComunidadPet", relleno: Paleta.amarillo)
            Text("Para que ninguna mascota se quede sin volver a casa")
                .font(.nombreFicha)
                .foregroundStyle(Paleta.tinta)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var listaPuntos: some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(Array(puntos.enumerated()), id: \.offset) { indice, punto in
                HStack(alignment: .top, spacing: 16) {
                    Image(systemName: punto.icono)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Paleta.tintaFija)
                        .frame(width: 46, height: 46)
                        .caraBrutal(punto.color, radio: 12)
                        .sombraBrutal(radio: 12, distancia: 3)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(punto.titulo)
                            .font(.tituloSeccion)
                            .foregroundStyle(Paleta.tinta)
                        Text(punto.texto)
                            .font(.subheadline)
                            .foregroundStyle(Paleta.tintaSecundaria)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .opacity(visible ? 1 : 0)
                .offset(y: visible ? 0 : 16)
                .animation(
                    reducirMovimiento ? nil : .spring(response: 0.5, dampingFraction: 0.75).delay(0.15 + Double(indice) * 0.1),
                    value: visible
                )
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var pie: some View {
        VStack(spacing: 12) {
            Text("Tu ubicación solo se usa para calcular distancias y marcar dónde se vio a una mascota.")
                .font(.footnote)
                .foregroundStyle(Paleta.tintaSecundaria)
                .multilineTextAlignment(verticalSizeClass == .compact ? .leading : .center)
                .frame(maxWidth: .infinity, alignment: verticalSizeClass == .compact ? .leading : .center)
            Button("Continuar", action: alContinuar)
                .buttonStyle(BotonBrutal())
        }
    }
}
