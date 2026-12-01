import Foundation
import SwiftData

enum CategoriaPublicacion: String, Codable, CaseIterable {
    case extraviado = "Extraviados"
    case adopcion = "Adopción"
    case paseo = "Paseos"
    
    var icono: String {
        switch self {
        case .extraviado: return "exclamationmark.triangle.fill"
        case .adopcion: return "heart.fill"
        case .paseo: return "figure.walk"
        }
    }
    
    var descripcionCorta: String {
        switch self {
        case .extraviado: return "Alertas urgentes"
        case .adopcion: return "Buscan hogar"
        case .paseo: return "Rutas y paseadores"
        }
    }
    
    var etiquetaResuelto: String {
        switch self {
        case .extraviado: return "Encontrado"
        case .adopcion: return "Adoptado"
        case .paseo: return "Completado"
        }
    }
}

@Model
final class PublicacionMascota {
    var id: UUID
    var titulo: String          // Ej: "Cachorro mestizo en adopción" o "Max perdido"
    var nombreMascota: String
    var especie: String         // Perro, Gato, Ave, Otro
    var categoriaRaw: String    // Guarda el rawValue de CategoriaPublicacion
    var descripcion: String     // Detalles, zona de paseo, carácter, etc.
    var telefonoContacto: String
    var fechaPublicacion: Date
    var resuelto: Bool          // Ej: Adoptado, Encontrado o Paseador asignado
    
    // Información enriquecida (zona, edad y guardados)
    var zona: String = ""
    var edadAproximada: String = ""
    var esFavorito: Bool = false
    
    // Sensor GPS (3.2)
    var latitud: Double
    var longitud: Double
    
    // Multimedia (3.4)
    var sonidoAsociado: String  // Ej: "ladrido", "maullido", "silbato"
    
    @Attribute(.externalStorage)
    var fotoData: Data?
    
    // Propiedad calculada para manejar el enum cómodamente en SwiftUI
    var categoria: CategoriaPublicacion {
        get { CategoriaPublicacion(rawValue: categoriaRaw) ?? .extraviado }
        set { categoriaRaw = newValue.rawValue }
    }
    
    var tieneCoordenadasValidas: Bool {
        abs(latitud) > 0.0001 || abs(longitud) > 0.0001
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
        let estado = resuelto ? "[\(categoria.etiquetaResuelto.uppercased())]" : "[\(categoria.rawValue.uppercased())]"
        let zonaTexto = zona.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Sin zona especificada" : zona
        let edadTexto = edadAproximada.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "" : " • \(edadAproximada)"
        let desc = descripcion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Sin descripción adicional." : descripcion
        return """
        \(estado) \(titulo)
        Mascota: \(nombreMascota) (\(especie)\(edadTexto))
        Zona: \(zonaTexto)
        Detalles: \(desc)
        Contacto: \(telefonoFormateado)
        — Compartido desde ComunidadPet
        """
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
        self.latitud = latitud
        self.longitud = longitud
        self.sonidoAsociado = sonidoAsociado
        self.fotoData = fotoData
    }
    
    static func ejemplosDemo() -> [PublicacionMascota] {
        [
            PublicacionMascota(
                titulo: "Max perdido cerca del Parque México",
                nombreMascota: "Max",
                especie: "Perro",
                categoria: .extraviado,
                descripcion: "Mestizo dorado de tamaño mediano con collar rojo y placa amarilla. Es muy amigable y acude al silbato.",
                telefonoContacto: "5512345678",
                fechaPublicacion: .now.addingTimeInterval(-3600 * 3),
                resuelto: false,
                zona: "Hipódromo Condesa, CDMX",
                edadAproximada: "2 años",
                esFavorito: true,
                latitud: 19.4117,
                longitud: -99.1695,
                sonidoAsociado: "silbato"
            ),
            PublicacionMascota(
                titulo: "Canela busca hogar responsable",
                nombreMascota: "Canela",
                especie: "Perro",
                categoria: .adopcion,
                descripcion: "Cachorra vacunada, desparasitada y muy cariñosa. Ideal para departamento o familia con niños.",
                telefonoContacto: "5544332211",
                fechaPublicacion: .now.addingTimeInterval(-3600 * 14),
                resuelto: false,
                zona: "Roma Norte, CDMX",
                edadAproximada: "5 meses",
                esFavorito: false,
                latitud: 19.4195,
                longitud: -99.1621,
                sonidoAsociado: "ladrido"
            ),
            PublicacionMascota(
                titulo: "Paseo matutino en Parque Hundido",
                nombreMascota: "Rocky",
                especie: "Perro",
                categoria: .paseo,
                descripcion: "Paseos grupales tranquilos de 45 minutos a las 8:00 AM. Cupo para perros sociables con correa.",
                telefonoContacto: "5599887766",
                fechaPublicacion: .now.addingTimeInterval(-3600 * 26),
                resuelto: false,
                zona: "Extremadura Insurgentes, CDMX",
                edadAproximada: "3 años",
                esFavorito: false,
                latitud: 19.3788,
                longitud: -99.1774,
                sonidoAsociado: "silbato"
            ),
            PublicacionMascota(
                titulo: "Michi resguardada en portería",
                nombreMascota: "Michi",
                especie: "Gato",
                categoria: .extraviado,
                descripcion: "Gatita gris atigrada de ojos verdes encontrada sin collar. Ya fue entregada a su familia.",
                telefonoContacto: "5587654321",
                fechaPublicacion: .now.addingTimeInterval(-3600 * 48),
                resuelto: true,
                zona: "Del Valle Centro, CDMX",
                edadAproximada: "1 año",
                esFavorito: false,
                latitud: 19.3891,
                longitud: -99.1642,
                sonidoAsociado: "maullido"
            )
        ]
    }
}
