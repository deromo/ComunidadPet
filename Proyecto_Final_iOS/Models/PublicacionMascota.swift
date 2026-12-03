import Foundation
import SwiftData
import CoreLocation

enum CategoriaPublicacion: String, Codable, CaseIterable {
    // El rawValue es lo que se guarda en SwiftData. Si se cambia, las publicaciones
    // existentes dejan de reconocer su categoría.
    case extraviado = "Extraviados"
    case adopcion = "Adopción"
    case paseo = "Paseos"

    var icono: String {
        switch self {
        case .extraviado: return "magnifyingglass"
        case .adopcion: return "house.fill"
        case .paseo: return "figure.walk"
        }
    }

    var etiquetaActivo: String {
        switch self {
        case .extraviado: return "Se busca"
        case .adopcion: return "En adopción"
        case .paseo: return "Abierto"
        }
    }

    var etiquetaResuelto: String {
        switch self {
        case .extraviado: return "Encontrado"
        case .adopcion: return "Adoptado"
        case .paseo: return "Completado"
        }
    }

    var accionResolver: String {
        "Marcar como \(etiquetaResuelto.lowercased())"
    }

    var mensajeResuelto: String {
        switch self {
        case .extraviado: return "Esta mascota ya volvió a casa."
        case .adopcion: return "Esta mascota ya encontró familia."
        case .paseo: return "Este paseo ya se realizó."
        }
    }

    var ayudaFormulario: String {
        switch self {
        case .extraviado: return "Para mascotas perdidas o que encontraste solas en la calle."
        case .adopcion: return "Para mascotas que necesitan un hogar."
        case .paseo: return "Para organizar paseos en grupo por la colonia."
        }
    }

    var ejemploTitulo: String {
        switch self {
        case .extraviado: return "Ej. Se busca a Max en Parque México"
        case .adopcion: return "Ej. Canela busca hogar"
        case .paseo: return "Ej. Paseo matutino en Parque Hundido"
        }
    }

    var tituloUbicacion: String {
        switch self {
        case .extraviado: return "Dónde se vio por última vez"
        case .adopcion: return "Ubicación"
        case .paseo: return "Punto de encuentro"
        }
    }

    var etiquetaZona: String {
        self == .paseo ? "Punto" : "Zona"
    }

    func sugerenciaTitulo(nombre: String, zona: String) -> String {
        let lugar = zona.components(separatedBy: ",").first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        switch self {
        case .extraviado:
            return lugar.isEmpty ? "Se busca a \(nombre)" : "Se busca a \(nombre) en \(lugar)"
        case .adopcion:
            return "\(nombre) busca hogar"
        case .paseo:
            return lugar.isEmpty ? "Paseo con \(nombre)" : "Paseo con \(nombre) en \(lugar)"
        }
    }

    func resumen(activas: Int, resueltas: Int) -> String {
        let base: String
        switch self {
        case .extraviado:
            base = activas == 0 ? "Ninguna alerta activa" : contar(activas, "alerta activa", "alertas activas")
        case .adopcion:
            base = activas == 0 ? "Nadie busca hogar ahora" : contar(activas, "busca hogar", "buscan hogar")
        case .paseo:
            base = activas == 0 ? "Sin paseos abiertos" : contar(activas, "paseo abierto", "paseos abiertos")
        }
        guard resueltas > 0 else { return base }

        let extra: String
        switch self {
        case .extraviado: extra = contar(resueltas, "ya volvió a casa", "ya volvieron a casa")
        case .adopcion: extra = contar(resueltas, "adoptada", "adoptadas")
        case .paseo: extra = contar(resueltas, "completado", "completados")
        }
        return "\(base) · \(extra)"
    }

    private func contar(_ n: Int, _ singular: String, _ plural: String) -> String {
        "\(n) \(n == 1 ? singular : plural)"
    }
}

struct NotaSeguimiento: Identifiable, Hashable {
    let id: String
    let indiceLinea: Int
    let fecha: Date
    let texto: String
}

extension String {
    /// Codifica un valor de parámetro URL escapando `&`, `+`, `=`, `?` y `#`.
    var codificadoQuery: String {
        let permitidos = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "&+=?#"))
        return addingPercentEncoding(withAllowedCharacters: permitidos) ?? self
    }
}

@Model
final class PublicacionMascota {
    var id: UUID
    var titulo: String
    var nombreMascota: String
    var especie: String         // Perro, Gato, Ave, Otro
    var categoriaRaw: String
    var descripcion: String
    var telefonoContacto: String   // Solo dígitos
    var fechaPublicacion: Date
    var resuelto: Bool

    var zona: String = ""
    var edadAproximada: String = ""
    var esFavorito: Bool = false
    var bitacoraNotas: String = ""

    // Sensor GPS (3.2)
    var latitud: Double
    var longitud: Double

    // Multimedia (3.4)
    var sonidoAsociado: String  // "ladrido", "maullido" o "silbato"

    @Attribute(.externalStorage)
    var fotoData: Data?

    var categoria: CategoriaPublicacion {
        get { CategoriaPublicacion(rawValue: categoriaRaw) ?? .extraviado }
        set { categoriaRaw = newValue.rawValue }
    }

    var tieneCoordenadasValidas: Bool {
        abs(latitud) > 0.0001 || abs(longitud) > 0.0001
    }

    var coordenada: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitud, longitude: longitud)
    }

    var inicial: String {
        let limpio = nombreMascota.trimmingCharacters(in: .whitespacesAndNewlines)
        return limpio.first.map { String($0).uppercased() } ?? "?"
    }

    var resumenMascota: String {
        [especie, edadAproximada]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    var telefonoFormateado: String {
        let digitos = telefonoContacto.filter { $0.isNumber }
        guard digitos.count == 10 else { return telefonoContacto }
        let p1 = digitos.prefix(2)
        let p2 = digitos.dropFirst(2).prefix(4)
        let p3 = digitos.suffix(4)
        return "\(p1) \(p2) \(p3)"
    }

    var textoParaCompartir: String {
        var lineas: [String] = []
        if resuelto {
            lineas.append("Actualización: \(categoria.mensajeResuelto)")
        }
        lineas.append(titulo)

        var datos = resumenMascota
        let lugar = zona.trimmingCharacters(in: .whitespacesAndNewlines)
        if !lugar.isEmpty { datos += datos.isEmpty ? lugar : " · \(lugar)" }
        if !datos.isEmpty { lineas.append(datos) }

        let desc = descripcion.trimmingCharacters(in: .whitespacesAndNewlines)
        if !desc.isEmpty { lineas += ["", desc] }

        if !resuelto {
            lineas.append("")
            switch categoria {
            case .extraviado: lineas.append("Si lo ves, llama al \(telefonoFormateado).")
            case .adopcion: lineas.append("Si te interesa adoptar, escribe al \(telefonoFormateado).")
            case .paseo: lineas.append("Para apartar lugar: \(telefonoFormateado).")
            }
        }
        return lineas.joined(separator: "\n")
    }

    var mensajeSMS: String {
        switch categoria {
        case .extraviado: return "Hola, vi tu publicación sobre \(nombreMascota) en ComunidadPet."
        case .adopcion: return "Hola, me interesa adoptar a \(nombreMascota). Vi tu publicación en ComunidadPet."
        case .paseo: return "Hola, quiero sumarme al paseo con \(nombreMascota) que vi en ComunidadPet."
        }
    }

    var urlWhatsApp: URL? {
        let digitos = telefonoContacto.filter { $0.isASCII && $0.isNumber }
        guard !digitos.isEmpty else { return nil }
        let numero = digitos.count == 10 ? "52\(digitos)" : digitos
        let texto = mensajeSMS.codificadoQuery
        return URL(string: "https://wa.me/\(numero)?text=\(texto)")
    }

    var enlaceMapas: URL? {
        guard tieneCoordenadasValidas else { return nil }
        let nombre = nombreMascota.codificadoQuery
        return URL(string: "https://maps.apple.com/?ll=\(latitud),\(longitud)&q=\(nombre)")
    }

    var notasSeguimiento: [NotaSeguimiento] {
        bitacoraNotas
            .split(separator: "\n", omittingEmptySubsequences: true)
            .enumerated()
            .compactMap { indice, linea in
                let partes = linea.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
                guard partes.count == 2,
                      let marcaTiempo = TimeInterval(partes[0]) else { return nil }
                let texto = String(partes[1]).trimmingCharacters(in: .whitespacesAndNewlines)
                guard !texto.isEmpty else { return nil }
                return NotaSeguimiento(
                    id: "\(Int(marcaTiempo))|\(indice)|\(texto)",
                    indiceLinea: indice,
                    fecha: Date(timeIntervalSince1970: marcaTiempo),
                    texto: texto
                )
            }
            .sorted { $0.fecha > $1.fecha }
    }

    func agregarNota(_ texto: String, fecha: Date = .now) {
        let limpio = texto
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "|", with: "·")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }
        let linea = "\(Int(fecha.timeIntervalSince1970))|\(limpio)"
        bitacoraNotas = bitacoraNotas.isEmpty ? linea : "\(bitacoraNotas)\n\(linea)"
    }

    func eliminarNota(_ nota: NotaSeguimiento) {
        let objetivo = "\(Int(nota.fecha.timeIntervalSince1970))|\(nota.texto)"
        var lineas = bitacoraNotas.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
        if lineas.indices.contains(nota.indiceLinea), lineas[nota.indiceLinea] == objetivo {
            lineas.remove(at: nota.indiceLinea)
        } else if let i = lineas.firstIndex(of: objetivo) {
            lineas.remove(at: i)
        }
        bitacoraNotas = lineas.joined(separator: "\n")
    }

    init(
        titulo: String,
        nombreMascota: String,
        especie: String = "Perro",
        categoria: CategoriaPublicacion = .extraviado,
        descripcion: String,
        telefonoContacto: String,
        fechaPublicacion: Date = .now,
        resuelto: Bool = false,
        zona: String = "",
        edadAproximada: String = "",
        esFavorito: Bool = false,
        bitacoraNotas: String = "",
        latitud: Double = 0.0,
        longitud: Double = 0.0,
        sonidoAsociado: String = "silbato",
        fotoData: Data? = nil
    ) {
        self.id = UUID()
        self.titulo = titulo
        self.nombreMascota = nombreMascota
        self.especie = especie
        self.categoriaRaw = categoria.rawValue
        self.descripcion = descripcion
        self.telefonoContacto = telefonoContacto
        self.fechaPublicacion = fechaPublicacion
        self.resuelto = resuelto
        self.zona = zona
        self.edadAproximada = edadAproximada
        self.esFavorito = esFavorito
        self.bitacoraNotas = bitacoraNotas
        self.latitud = latitud
        self.longitud = longitud
        self.sonidoAsociado = sonidoAsociado
        self.fotoData = fotoData
    }

    static func ejemplosDemo() -> [PublicacionMascota] {
        [
            PublicacionMascota(
                titulo: "Se busca a Max cerca del Parque México",
                nombreMascota: "Max",
                especie: "Perro",
                categoria: .extraviado,
                descripcion: "Mestizo dorado de tamaño mediano, collar rojo con placa amarilla. Es muy amigable y viene cuando escucha el silbato. Se soltó de la correa el domingo por la tarde.",
                telefonoContacto: "5512345678",
                fechaPublicacion: .now.addingTimeInterval(-3600 * 3),
                zona: "Hipódromo Condesa, CDMX",
                edadAproximada: "2 años",
                esFavorito: true,
                latitud: 19.4117,
                longitud: -99.1695,
                sonidoAsociado: "silbato"
            ),
            PublicacionMascota(
                titulo: "Canela busca hogar",
                nombreMascota: "Canela",
                especie: "Perro",
                categoria: .adopcion,
                descripcion: "Cachorra vacunada y desparasitada. Le encanta dormir en las piernas de quien esté cerca. Ideal para departamento o familia con niños.",
                telefonoContacto: "5544332211",
                fechaPublicacion: .now.addingTimeInterval(-3600 * 14),
                zona: "Roma Norte, CDMX",
                edadAproximada: "5 meses",
                latitud: 19.4195,
                longitud: -99.1621,
                sonidoAsociado: "ladrido"
            ),
            PublicacionMascota(
                titulo: "Paseo matutino en Parque Hundido",
                nombreMascota: "Rocky",
                especie: "Perro",
                categoria: .paseo,
                descripcion: "Paseos tranquilos de 45 minutos, de lunes a viernes a las 8:00. Hay lugar para tres perros sociables. Trae correa y bolsitas.",
                telefonoContacto: "5599887766",
                fechaPublicacion: .now.addingTimeInterval(-3600 * 26),
                zona: "Extremadura Insurgentes, CDMX",
                edadAproximada: "3 años",
                latitud: 19.3788,
                longitud: -99.1774,
                sonidoAsociado: "silbato"
            ),
            PublicacionMascota(
                titulo: "Gata gris resguardada en portería",
                nombreMascota: "Michi",
                especie: "Gato",
                categoria: .extraviado,
                descripcion: "Gata gris atigrada de ojos verdes, sin collar. La cuidó el portero del edificio hasta que su familia vino por ella.",
                telefonoContacto: "5587654321",
                fechaPublicacion: .now.addingTimeInterval(-3600 * 48),
                resuelto: true,
                zona: "Del Valle Centro, CDMX",
                edadAproximada: "1 año",
                latitud: 19.3891,
                longitud: -99.1642,
                sonidoAsociado: "maullido"
            )
        ]
    }
}

/// Copia en memoria de una publicación. Se usa para poder deshacer un borrado.
struct CopiaPublicacion {
    let id: UUID
    let titulo: String
    let nombreMascota: String
    let especie: String
    let categoria: CategoriaPublicacion
    let descripcion: String
    let telefonoContacto: String
    let fechaPublicacion: Date
    let resuelto: Bool
    let zona: String
    let edadAproximada: String
    let esFavorito: Bool
    let bitacoraNotas: String
    let latitud: Double
    let longitud: Double
    let sonidoAsociado: String
    let fotoData: Data?

    init(_ p: PublicacionMascota) {
        id = p.id
        titulo = p.titulo
        nombreMascota = p.nombreMascota
        especie = p.especie
        categoria = p.categoria
        descripcion = p.descripcion
        telefonoContacto = p.telefonoContacto
        fechaPublicacion = p.fechaPublicacion
        resuelto = p.resuelto
        zona = p.zona
        edadAproximada = p.edadAproximada
        esFavorito = p.esFavorito
        bitacoraNotas = p.bitacoraNotas
        latitud = p.latitud
        longitud = p.longitud
        sonidoAsociado = p.sonidoAsociado
        fotoData = p.fotoData
    }

    func restaurar() -> PublicacionMascota {
        let p = PublicacionMascota(
            titulo: titulo,
            nombreMascota: nombreMascota,
            especie: especie,
            categoria: categoria,
            descripcion: descripcion,
            telefonoContacto: telefonoContacto,
            fechaPublicacion: fechaPublicacion,
            resuelto: resuelto,
            zona: zona,
            edadAproximada: edadAproximada,
            esFavorito: esFavorito,
            bitacoraNotas: bitacoraNotas,
            latitud: latitud,
            longitud: longitud,
            sonidoAsociado: sonidoAsociado,
            fotoData: fotoData
        )
        p.id = id
        return p
    }
}
