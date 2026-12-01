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

extension PresentationDetent {
    /// Altura del panel cuando se quiere ver el mapa: solo el encabezado.
    static let minimo = PresentationDetent.height(232)
}

/// Estado compartido entre el mapa y el panel: qué se filtra, qué publicación
/// está abierta y qué tan arriba está el panel.
final class EstadoApp: ObservableObject {
    @Published var categoria: CategoriaPublicacion? = nil
    @Published var filtro: FiltroEstado = .todas
    @Published var orden: OrdenPublicaciones = .recientes
    @Published var mostrarNuevaPublicacion = false
    @Published var ruta: [PublicacionMascota] = []
    @Published var detente: PresentationDetent = .medium

    func incluye(_ p: PublicacionMascota) -> Bool {
        (categoria == nil || p.categoria == categoria) && filtro.incluye(p)
    }

    func abrir(_ p: PublicacionMascota) {
        ruta = [p]
        if detente == .minimo { detente = .medium }
    }

    /// Después de publicar o editar, quita los filtros que ocultarían la publicación.
    func revelar(_ p: PublicacionMascota) {
        if let categoria, categoria != p.categoria { self.categoria = nil }
        if !filtro.incluye(p) { filtro = .todas }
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

/// Pantalla única, como Encontrar de Apple: el mapa de fondo y un panel
/// deslizable encima con la lista y el detalle.
struct MainTabContainerView: View {
    @StateObject private var ubicacion = LocationManager()
    @StateObject private var audio = AudioManager()
    @StateObject private var avisos = CentroAvisos()
    @StateObject private var estado = EstadoApp()

    @AppStorage("bienvenidaVista") private var bienvenidaVista = false
    @State private var mostrarBienvenida = false

    private var panelVisible: Binding<Bool> {
        Binding(get: { bienvenidaVista && !mostrarBienvenida }, set: { _ in })
    }

    var body: some View {
        MapaComunidadView()
            .sheet(isPresented: panelVisible) {
                MuroPrincipalView()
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

    private let puntos: [(icono: String, color: Color, titulo: String, texto: String)] = [
        ("magnifyingglass", CategoriaPublicacion.extraviado.color, "Avisa cuando se pierda",
         "Publica una foto, la zona y tu teléfono. Tus vecinos la verán en el mapa."),
        ("location.fill", CategoriaPublicacion.paseo.color, "Mira qué pasa cerca",
         "Cada publicación dice a qué distancia está de ti."),
        ("house.fill", CategoriaPublicacion.adopcion.color, "Adopta o sal a pasear",
         "También hay mascotas buscando hogar y paseos en grupo por la colonia.")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    VStack(alignment: .leading, spacing: 10) {
                        Sello(texto: "ComunidadPet", relleno: Paleta.amarillo)
                        Text("Para que ninguna mascota se quede sin volver a casa")
                            .font(.nombreFicha)
                            .foregroundStyle(Paleta.tinta)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 48)

                    VStack(alignment: .leading, spacing: 24) {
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
                .padding(.horizontal, 28)
            }

            VStack(spacing: 14) {
                Text("Tu ubicación solo se usa para calcular distancias y marcar dónde se vio a una mascota.")
                    .font(.footnote)
                    .foregroundStyle(Paleta.tintaSecundaria)
                    .multilineTextAlignment(.center)
                Button("Continuar", action: alContinuar)
                    .buttonStyle(BotonBrutal())
            }
            .padding(.horizontal, 28)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .background(Paleta.papel)
        .onAppear { visible = true }
    }
}
