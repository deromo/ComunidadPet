import SwiftUI
import UIKit
import ImageIO

// MARK: - Colores
// Base crema y tinta casi negra. El color vivo se reserva para las categorías
// y para la acción principal (amarillo). Sobre colores vivos el texto siempre
// es tinta oscura, también en modo oscuro, para que se lea igual de bien.

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    static func dinamico(claro: UInt32, oscuro: UInt32) -> UIColor {
        UIColor { rasgos in
            rasgos.userInterfaceStyle == .dark ? UIColor(hex: oscuro) : UIColor(hex: claro)
        }
    }
}

enum Paleta {
    static let uiPapel = UIColor.dinamico(claro: 0xFFF7EA, oscuro: 0x16140F)
    static let uiTinta = UIColor.dinamico(claro: 0x17150F, oscuro: 0xF3EDE1)

    static let papel = Color(uiColor: uiPapel)
    static let hoja = Color(uiColor: .dinamico(claro: 0xFFFFFF, oscuro: 0x24211B))
    /// Texto principal, bordes y sombras.
    static let tinta = Color(uiColor: uiTinta)
    /// Texto sobre amarillo o colores de categoría.
    static let tintaFija = Color(uiColor: UIColor(hex: 0x17150F))
    static let tintaSecundaria = Color(uiColor: .dinamico(claro: 0x5F5A50, oscuro: 0xB0A99B))
    static let tintaTenue = Color(uiColor: .dinamico(claro: 0x9C968A, oscuro: 0x726B5F))
    static let relleno = Color(uiColor: .dinamico(claro: 0xF4ECDD, oscuro: 0x2E2A23))
    static let amarillo = Color(uiColor: UIColor(hex: 0xFFD23F))
    static let exito = Color(uiColor: UIColor(hex: 0x4CC27E))
    static let error = Color(uiColor: .dinamico(claro: 0xC9381F, oscuro: 0xFF7A63))
}

extension CategoriaPublicacion {
    /// Color de relleno. Nunca se usa como color de texto sobre la crema.
    var color: Color {
        switch self {
        case .extraviado: return Color(uiColor: UIColor(hex: 0xFF7A5C))
        case .adopcion: return Color(uiColor: UIColor(hex: 0x6CD49A))
        case .paseo: return Color(uiColor: UIColor(hex: 0x7CC2FF))
        }
    }

    var textoSello: String {
        switch self {
        case .extraviado: return "Se busca"
        case .adopcion: return "En adopción"
        case .paseo: return "Paseo"
        }
    }
}

enum Especies {
    static let todas = ["Perro", "Gato", "Ave", "Otro"]

    static func icono(_ especie: String) -> String {
        switch especie {
        case "Perro": return "dog.fill"
        case "Gato": return "cat.fill"
        case "Ave": return "bird.fill"
        default: return "pawprint.fill"
        }
    }
}

// MARK: - Tipografía
// SF Rounded en negritas para nombres y títulos; SF normal para leer.

extension Font {
    static let tituloPanel = Font.system(.title, design: .rounded, weight: .black)
    static let nombreFicha = Font.system(.largeTitle, design: .rounded, weight: .black)
    static let nombreTarjeta = Font.system(.title3, design: .rounded, weight: .heavy)
    static let tituloSeccion = Font.system(.headline, design: .rounded, weight: .bold)
}

enum Apariencia {
    static func configurar() {
        let base = UIFont.systemFont(ofSize: 17, weight: .bold)
        let redonda = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 17) } ?? base
        let titulo = UIFontMetrics(forTextStyle: .headline).scaledFont(for: redonda)

        let barra = UINavigationBarAppearance()
        barra.configureWithOpaqueBackground()
        barra.backgroundColor = Paleta.uiPapel
        barra.shadowColor = .clear
        barra.titleTextAttributes = [.foregroundColor: Paleta.uiTinta, .font: titulo]

        let apariencia = UINavigationBar.appearance()
        apariencia.standardAppearance = barra
        apariencia.compactAppearance = barra
        apariencia.scrollEdgeAppearance = barra
    }
}

// MARK: - Neubrutalismo
// Una superficie "brutal" es: relleno plano + borde de tinta + sombra dura
// desplazada, sin desenfoque. Al tocarla, la superficie baja y tapa su sombra.

extension View {
    func caraBrutal(_ relleno: Color = Paleta.hoja, radio: CGFloat = 14, borde: CGFloat = 2) -> some View {
        let forma = RoundedRectangle(cornerRadius: radio, style: .continuous)
        return self
            .background(relleno, in: forma)
            .clipShape(forma)
            .overlay(forma.strokeBorder(Paleta.tinta, lineWidth: borde))
    }

    func sombraBrutal(radio: CGFloat = 14, distancia: CGFloat = 4) -> some View {
        background(
            RoundedRectangle(cornerRadius: radio, style: .continuous)
                .fill(Paleta.tinta)
                .offset(x: distancia, y: distancia)
        )
    }
}

struct EfectoPresion: ViewModifier {
    let presionado: Bool
    var radio: CGFloat = 14
    var distancia: CGFloat = 4
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radio, style: .continuous)
                    .fill(Paleta.tinta)
                    .offset(x: presionado ? 0 : distancia, y: presionado ? 0 : distancia)
            )
            .offset(x: presionado ? distancia : 0, y: presionado ? distancia : 0)
            .animation(reducirMovimiento ? nil : .spring(response: 0.22, dampingFraction: 0.5), value: presionado)
            .animation(reducirMovimiento ? nil : .spring(response: 0.3, dampingFraction: 0.6), value: distancia)
    }
}

/// Para tarjetas y botones que ya traen su propia `caraBrutal`.
struct PresionBrutal: ButtonStyle {
    var radio: CGFloat = 14
    var distancia: CGFloat = 4

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(EfectoPresion(presionado: configuration.isPressed, radio: radio, distancia: distancia))
    }
}

/// Botón completo: relleno plano, borde, sombra y hundimiento al tocar.
struct BotonBrutal: ButtonStyle {
    var relleno: Color = Paleta.amarillo
    var texto: Color = Paleta.tintaFija
    var compacto = false
    var anchoCompleto = true
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        let radio: CGFloat = compacto ? 10 : 14
        configuration.label
            .font(compacto ? .subheadline.weight(.bold) : .body.weight(.bold))
            .foregroundStyle(texto)
            .padding(.horizontal, compacto ? 14 : 20)
            .frame(minHeight: compacto ? 38 : 52)
            .frame(maxWidth: anchoCompleto ? .infinity : nil)
            .caraBrutal(relleno, radio: radio)
            .modifier(EfectoPresion(presionado: configuration.isPressed, radio: radio, distancia: compacto ? 3 : 4))
            .opacity(habilitado ? 1 : 0.45)
    }
}

/// Botón redondo de 40 pt para las acciones del encabezado.
struct BotonCircular: View {
    let icono: String
    var destacado = false
    let etiqueta: String
    var accion: () -> Void

    var body: some View {
        Button(action: accion) {
            Image(systemName: icono)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(destacado ? Paleta.tintaFija : Paleta.tinta)
                .frame(width: 40, height: 40)
                .caraBrutal(destacado ? Paleta.amarillo : Paleta.hoja, radio: 20)
        }
        .buttonStyle(PresionBrutal(radio: 20, distancia: 3))
        .accessibilityLabel(etiqueta)
    }
}

// MARK: - Sellos

/// Sello rectangular inclinado, como los de un cartel de "Se busca".
struct Sello: View {
    let texto: String
    let relleno: Color
    var inclinacion: Double = -4

    var body: some View {
        Text(texto.uppercased())
            .font(.system(.caption, design: .rounded, weight: .black))
            .kerning(0.6)
            .foregroundStyle(Paleta.tintaFija)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(relleno, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(Paleta.tintaFija, lineWidth: 1.5)
            )
            .rotationEffect(.degrees(inclinacion))
            .fixedSize()
    }

    static func de(_ p: PublicacionMascota) -> Sello {
        p.resuelto
            ? Sello(texto: p.categoria.etiquetaResuelto, relleno: Paleta.exito, inclinacion: 3)
            : Sello(texto: p.categoria.textoSello, relleno: p.categoria.color)
    }
}

/// El mismo sello, pero "se estampa" al aparecer. Solo se usa en el detalle
/// para no animar cada tarjeta de la lista mientras se hace scroll.
struct SelloEstampado: View {
    let publicacion: PublicacionMascota
    @State private var estampado = false
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    var body: some View {
        Sello.de(publicacion)
            .scaleEffect(estampado ? 1 : 1.9)
            .rotationEffect(.degrees(estampado ? 0 : -10))
            .opacity(estampado ? 1 : 0)
            .onAppear(perform: estampar)
            .onChange(of: publicacion.resuelto) { _, _ in
                estampado = false
                estampar()
            }
    }

    private func estampar() {
        guard !reducirMovimiento else {
            estampado = true
            return
        }
        withAnimation(.spring(response: 0.34, dampingFraction: 0.52).delay(0.12)) {
            estampado = true
        }
    }
}

// MARK: - Fotos

enum CacheImagenes {
    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 120
        return c
    }()

    /// Decodificar la foto completa en cada fila traba el scroll; se reduce una vez y se guarda.
    static func imagen(de publicacion: PublicacionMascota, maxPixeles: Int) -> UIImage? {
        guard let data = publicacion.fotoData else { return nil }
        let muestra = data.prefix(16).reduce(0) { ($0 &* 31) &+ Int($1) }
        let clave = "\(publicacion.id.uuidString)-\(data.count)-\(muestra)-\(maxPixeles)" as NSString
        if let guardada = cache.object(forKey: clave) { return guardada }
        guard let imagen = reducir(data, maxPixeles: maxPixeles) else { return nil }
        cache.setObject(imagen, forKey: clave)
        return imagen
    }

    static func reducir(_ data: Data, maxPixeles: Int) -> UIImage? {
        let opcionesFuente = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let fuente = CGImageSourceCreateWithData(data as CFData, opcionesFuente) else { return nil }
        let opciones = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixeles
        ] as CFDictionary
        guard let cg = CGImageSourceCreateThumbnailAtIndex(fuente, 0, opciones) else { return nil }
        return UIImage(cgImage: cg)
    }

    static func limpiar(de id: UUID) {
        for pixeles in [168, 1000, 1200, 1400, 1800, 2400] {
            cache.removeObject(forKey: "\(id.uuidString)-\(pixeles)" as NSString)
        }
    }

    /// Las fotos de la cámara pesan varios MB. Se guardan a 1800 px en JPEG.
    static func prepararParaGuardar(_ data: Data) -> Data? {
        reducir(data, maxPixeles: 1800)?.jpegData(compressionQuality: 0.82)
    }
}

/// Foto de la mascota o, si no hay, un bloque de su color con el ícono de la especie.
struct FotoMascota: View {
    let publicacion: PublicacionMascota
    var alto: CGFloat
    var maxPixeles: Int = 1000

    var body: some View {
        ZStack {
            if let imagen = CacheImagenes.imagen(de: publicacion, maxPixeles: maxPixeles) {
                Image(uiImage: imagen)
                    .resizable()
                    .scaledToFill()
            } else {
                publicacion.categoria.color
                Image(systemName: Especies.icono(publicacion.especie))
                    .font(.system(size: alto * 0.36, weight: .bold))
                    .foregroundStyle(Paleta.tintaFija.opacity(0.85))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: alto)
        .clipped()
        .grayscale(publicacion.resuelto ? 0.9 : 0)
        .accessibilityHidden(true)
    }
}

struct MiniaturaMascota: View {
    let publicacion: PublicacionMascota
    var lado: CGFloat = 56

    var body: some View {
        FotoMascota(publicacion: publicacion, alto: lado, maxPixeles: Int(lado * 3))
            .frame(width: lado, height: lado)
            .caraBrutal(radio: 10, borde: 1.5)
    }
}

// MARK: - Filas de ficha

struct FilaPropiedad<Contenido: View>: View {
    let icono: String
    let etiqueta: String
    @ViewBuilder var contenido: Contenido
    @ScaledMetric(relativeTo: .subheadline) private var anchoEtiqueta: CGFloat = 104

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: icono)
                    .frame(width: 18)
                Text(etiqueta)
            }
            .font(.subheadline)
            .foregroundStyle(Paleta.tintaSecundaria)
            .frame(width: anchoEtiqueta, alignment: .leading)

            contenido
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Paleta.tinta)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 9)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Chips de categoría

struct ChipsCategoria: View {
    @Binding var seleccion: CategoriaPublicacion?
    var conteos: [CategoriaPublicacion: Int]
    var total: Int

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(titulo: "Todas", conteo: total, valor: nil)
                ForEach(CategoriaPublicacion.allCases, id: \.self) { categoria in
                    chip(titulo: categoria.rawValue, conteo: conteos[categoria] ?? 0, valor: categoria)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 8)
        }
        .sensoryFeedback(.selection, trigger: seleccion)
    }

    private func chip(titulo: String, conteo: Int, valor: CategoriaPublicacion?) -> some View {
        let activo = seleccion == valor
        let relleno = activo ? (valor?.color ?? Paleta.amarillo) : Paleta.hoja
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { seleccion = valor }
        } label: {
            HStack(spacing: 6) {
                if let valor {
                    Circle()
                        .fill(valor.color)
                        .overlay(Circle().strokeBorder(Paleta.tintaFija, lineWidth: 1.5))
                        .frame(width: 11, height: 11)
                }
                Text(titulo)
                    .font(.subheadline.weight(.bold))
                Text("\(conteo)")
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                    .opacity(0.55)
                    .contentTransition(.numericText())
            }
            .foregroundStyle(activo ? Paleta.tintaFija : Paleta.tinta)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .caraBrutal(relleno, radio: 17, borde: activo ? 2 : 1.5)
        }
        // El chip elegido "sube" con su sombra; los demás quedan planos.
        .buttonStyle(PresionBrutal(radio: 17, distancia: activo ? 3 : 0))
        .accessibilityAddTraits(activo ? .isSelected : [])
    }
}

// MARK: - Pin del mapa

struct PinMascota: View {
    let publicacion: PublicacionMascota
    var seleccionado = false
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    private var relleno: Color {
        publicacion.resuelto ? Paleta.relleno : publicacion.categoria.color
    }

    var body: some View {
        VStack(spacing: -2) {
            Image(systemName: Especies.icono(publicacion.especie))
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Paleta.tintaFija)
                .frame(width: 34, height: 34)
                .background(relleno, in: Circle())
                .overlay(Circle().strokeBorder(Paleta.tintaFija, lineWidth: 2))
                .background(Circle().fill(Paleta.tintaFija).offset(x: 2, y: 2))
            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 10))
                .foregroundStyle(Paleta.tintaFija)
        }
        .scaleEffect(seleccionado ? 1.3 : 1, anchor: .bottom)
        .offset(y: seleccionado ? -4 : 0)
        .animation(reducirMovimiento ? nil : .spring(response: 0.32, dampingFraction: 0.45), value: seleccionado)
    }
}

// MARK: - Estado vacío

struct EstadoVacio: View {
    let icono: String
    let titulo: String
    let detalle: String
    var boton: String? = nil
    var relleno: Color = Paleta.amarillo
    var accion: () -> Void = {}
    var secundario: String? = nil
    var accionSecundaria: () -> Void = {}

    @State private var rebote = 0

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icono)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Paleta.tintaFija)
                .frame(width: 64, height: 64)
                .caraBrutal(relleno, radio: 18)
                .sombraBrutal(radio: 18, distancia: 4)
                .rotationEffect(.degrees(-4))
                .symbolEffect(.bounce, value: rebote)
                .padding(.bottom, 4)

            Text(titulo)
                .font(.tituloSeccion)
                .foregroundStyle(Paleta.tinta)
                .multilineTextAlignment(.center)
            Text(detalle)
                .font(.subheadline)
                .foregroundStyle(Paleta.tintaSecundaria)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if let boton {
                Button(boton, action: accion)
                    .buttonStyle(BotonBrutal(compacto: true, anchoCompleto: false))
                    .padding(.top, 6)
            }
            if let secundario {
                Button(secundario, action: accionSecundaria)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Paleta.tintaSecundaria)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 28)
        .padding(.vertical, 28)
        .onAppear { rebote += 1 }
    }
}

// MARK: - Avisos

struct Aviso: Identifiable {
    let id = UUID()
    let mensaje: String
    var icono: String = "checkmark"
    var accion: String? = nil
    var alTocar: (() -> Void)? = nil
}

final class CentroAvisos: ObservableObject {
    @Published private(set) var actual: Aviso?
    private var tarea: Task<Void, Never>?

    func mostrar(_ mensaje: String, icono: String = "checkmark", accion: String? = nil, alTocar: (() -> Void)? = nil) {
        tarea?.cancel()
        let aviso = Aviso(mensaje: mensaje, icono: icono, accion: accion, alTocar: alTocar)
        withAnimation(.spring(response: 0.38, dampingFraction: 0.68)) { actual = aviso }

        // Con un botón de deshacer se deja más tiempo para alcanzar a tocarlo.
        let espera: UInt64 = accion == nil ? 2_200_000_000 : 4_500_000_000
        tarea = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: espera)
            guard !Task.isCancelled, self?.actual?.id == aviso.id else { return }
            withAnimation(.easeIn(duration: 0.2)) { self?.actual = nil }
        }
    }

    func cerrar() {
        tarea?.cancel()
        withAnimation(.easeIn(duration: 0.2)) { actual = nil }
    }
}

struct VistaAviso: View {
    let aviso: Aviso
    var alTocarAccion: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: aviso.icono)
                .font(.footnote.weight(.bold))
                .foregroundStyle(Paleta.tintaFija)
                .frame(width: 26, height: 26)
                .background(Paleta.amarillo, in: Circle())
                .overlay(Circle().strokeBorder(Paleta.tintaFija, lineWidth: 1.5))
            Text(aviso.mensaje)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Paleta.tinta)
                .lineLimit(2)
            if let accion = aviso.accion {
                Spacer(minLength: 4)
                Button(action: alTocarAccion) {
                    Text(accion)
                        .font(.subheadline.weight(.bold))
                        .underline()
                        .foregroundStyle(Paleta.tinta)
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .caraBrutal(radio: 16)
        .sombraBrutal(radio: 16, distancia: 4)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Ondas de audio y Cartel compartible

/// Indicador animado de barras ecualizadoras cuando suena el llamado de la mascota.
struct OndasAudio: View {
    var activo: Bool
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12, paused: !activo || reducirMovimiento)) { contexto in
            let t = contexto.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 2.5) {
                ForEach(0..<3, id: \.self) { i in
                    let altura: CGFloat = (!activo || reducirMovimiento)
                        ? 8
                        : 4 + CGFloat(abs(sin(t * 6.5 + Double(i) * 1.1))) * 10
                    Capsule()
                        .fill(Paleta.tintaFija)
                        .frame(width: 2.5, height: altura)
                }
            }
            .frame(height: 14)
        }
        .accessibilityHidden(true)
    }
}

/// Genera una imagen tipo cartel neubrutalista de "Se busca / En adopción / Paseo"
/// lista para compartir en WhatsApp, redes o imprimir.
enum GeneradorCartel {
    @MainActor
    static func renderizar(_ publicacion: PublicacionMascota) -> UIImage? {
        let vista = CartelMascotaView(
            publicacion: publicacion,
            foto: CacheImagenes.imagen(de: publicacion, maxPixeles: 1400)
        )
        let renderer = ImageRenderer(content: vista)
        renderer.scale = 3.0
        return renderer.uiImage
    }
}

private struct CartelMascotaView: View {
    let publicacion: PublicacionMascota
    let foto: UIImage?

    private let papelClaro = Color(uiColor: UIColor(hex: 0xFFF7EA))
    private let hojaClara = Color.white
    private let tintaFija = Paleta.tintaFija

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                Text((publicacion.resuelto ? publicacion.categoria.etiquetaResuelto : publicacion.categoria.textoSello).uppercased())
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .kerning(1.0)
                    .foregroundStyle(tintaFija)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        publicacion.resuelto ? Paleta.exito : publicacion.categoria.color,
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(tintaFija, lineWidth: 2)
                    )
                    .rotationEffect(.degrees(-2))

                Spacer()

                Text("ComunidadPet")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundStyle(tintaFija)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Paleta.amarillo, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(tintaFija, lineWidth: 1.5)
                    )
            }

            ZStack {
                if let foto {
                    Image(uiImage: foto)
                        .resizable()
                        .scaledToFill()
                } else {
                    publicacion.categoria.color
                    Image(systemName: Especies.icono(publicacion.especie))
                        .font(.system(size: 76, weight: .bold))
                        .foregroundStyle(tintaFija.opacity(0.85))
                }
            }
            .frame(width: 324, height: 230)
            .clipped()
            .background(hojaClara)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(tintaFija, lineWidth: 2.5)
            )
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(tintaFija)
                    .offset(x: 4, y: 4)
            )

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline) {
                    Text(publicacion.nombreMascota)
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .foregroundStyle(tintaFija)
                        .lineLimit(1)
                    Spacer()
                    if !publicacion.resumenMascota.isEmpty {
                        Text(publicacion.resumenMascota)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(uiColor: UIColor(hex: 0x5F5A50)))
                    }
                }

                Text(publicacion.titulo)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(tintaFija)
                    .lineLimit(2)

                if !publicacion.descripcion.isEmpty {
                    Text(publicacion.descripcion)
                        .font(.system(size: 13))
                        .foregroundStyle(Color(uiColor: UIColor(hex: 0x5F5A50)))
                        .lineLimit(3)
                        .padding(.top, 2)
                }
            }
            .padding(.top, 2)

            VStack(alignment: .leading, spacing: 6) {
                if !publicacion.zona.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 13, weight: .bold))
                        Text(publicacion.zona)
                            .font(.system(size: 13, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(tintaFija)
                }

                HStack(spacing: 8) {
                    Image(systemName: "phone.fill")
                        .font(.system(size: 15, weight: .bold))
                    Text(publicacion.telefonoFormateado)
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .monospacedDigit()
                    Spacer()
                    Text(publicacion.resuelto ? "¡Resuelto!" : "Llama o escribe")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(tintaFija)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Paleta.amarillo, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(tintaFija, lineWidth: 2)
                )
            }
        }
        .padding(22)
        .frame(width: 368)
        .background(papelClaro)
        .overlay(
            Rectangle()
                .strokeBorder(tintaFija, lineWidth: 3)
        )
        .environment(\.colorScheme, .light)
    }
}
