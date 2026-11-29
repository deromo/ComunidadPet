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
}

@Model
final class PublicacionMascota {
    var id: UUID
    var titulo: String          // Ej: "Cachorro mestizo en adopción" o "Max perdido"
    var nombreMascota: String
    var especie: String         // Perro, Gato, Otro
    var categoriaRaw: String    // Guarda el rawValue de CategoriaPublicacion
    var descripcion: String     // Detalles, zona de paseo, carácter, etc.
    var telefonoContacto: String
    var fechaPublicacion: Date
    var resuelto: Bool          // Ej: Adoptado, Encontrado o Paseador asignado
    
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
    
    init(
        titulo: String,
        nombreMascota: String,
        especie: String = "Perro",
        categoria: CategoriaPublicacion = .extraviado,
        descripcion: String,
        telefonoContacto: String,
        fechaPublicacion: Date = .now,
        resuelto: Bool = false,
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
        self.latitud = latitud
        self.longitud = longitud
        self.sonidoAsociado = sonidoAsociado
        self.fotoData = fotoData
    }
}