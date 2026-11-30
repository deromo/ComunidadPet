import SwiftUI
import SwiftData
import PhotosUI

struct FormularioPublicacionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @ObservedObject var locationManager: LocationManager
    var publicacionAEditar: PublicacionMascota?
    
    @State private var titulo = ""
    @State private var nombreMascota = ""
    @State private var especie = "Perro"
    @State private var categoria: CategoriaPublicacion = .extraviado
    @State private var descripcion = ""
    @State private var telefonoContacto = ""
    @State private var sonidoSeleccionado: TipoSonidoMascota = .silbato
    
    @State private var latitud: Double = 0.0
    @State private var longitud: Double = 0.0
    
    // Galería de fotos (3.4)
    @State private var itemFotoSeleccionado: PhotosPickerItem?
    @State private var fotoData: Data?
    
    // Validaciones (4)
    @State private var mostrarAlertaError = false
    @State private var mensajeValidacion = ""
    
    private let especies = ["Perro", "Gato", "Ave", "Otro"]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Sección y Datos Básicos") {
                    Picker("Categoría", selection: $categoria) {
                        ForEach(CategoriaPublicacion.allCases, id: \.self) { cat in
                            Text(cat.rawValue).tag(cat)
                        }
                    }
                    
                    TextField("Título (ej. Cachorro en adopción)", text: $titulo)
                    TextField("Nombre de la mascota", text: $nombreMascota)
                    
                    Picker("Especie", selection: $especie) {
                        ForEach(especies, id: \.self) { esp in
                            Text(esp).tag(esp)
                        }
                    }
                }
                
                Section("Detalles y Contacto") {
                    TextField("Descripción, señas o zona de paseo", text: $descripcion, axis: .vertical)
                        .lineLimit(3...6)
                    
                    TextField("Teléfono (10 dígitos)", text: $telefonoContacto)
                        .keyboardType(.numberPad)
                }
                
                Section("Fotografía de la Mascota") {
                    PhotosPicker(selection: $itemFotoSeleccionado, matching: .images) {
                        Label(fotoData == nil ? "Seleccionar foto de galería" : "Cambiar fotografía", systemImage: "photo.on.rectangle")
                    }
                    
                    if let fotoData, let uiImage = UIImage(data: fotoData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 200)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .frame(maxWidth: .infinity)
                            .padding(6)
                            .background(ComunidadPetStyle.forest.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
                    }
                }
                
                Section("Audio Interactivo Asociado") {
                    Picker("Sonido de ficha", selection: $sonidoSeleccionado) {
                        ForEach(TipoSonidoMascota.allCases, id: \.self) { sonido in
                            Label(sonido.rawValue, systemImage: sonido.icono).tag(sonido)
                        }
                    }
                }
                
                Section("Ubicación GPS") {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(latitud == 0.0 && longitud == 0.0 ? "Sin coordenadas capturadas" : String(format: "Lat: %.4f, Lon: %.4f", latitud, longitud))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Obtener GPS") {
                            locationManager.solicitarUbicacion()
                            if let coord = locationManager.ultimaUbicacion {
                                latitud = coord.latitude
                                longitud = coord.longitude
                            }
                        }
                        .buttonStyle(.bordered)
                        .tint(ComunidadPetStyle.forestText)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(ComunidadPetStyle.canvas)
            .navigationTitle(publicacionAEditar == nil ? "Nueva Publicación" : "Editar Publicación")
            .navigationBarTitleDisplayMode(.inline)
            .tint(ComunidadPetStyle.forestText)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        validarYGuardar()
                    } label: {
                        Text("Guardar")
                            .fontWeight(.semibold)
                    }
                }
            }
            .alert("Datos incompletos", isPresented: $mostrarAlertaError) {
                Button("Entendido", role: .cancel) { }
            } message: {
                Text(mensajeValidacion)
            }
            .onChange(of: itemFotoSeleccionado) { _, nuevoItem in
                Task {
                    if let data = try? await nuevoItem?.loadTransferable(type: Data.self) {
                        fotoData = data
                    }
                }
            }
            .onAppear {
                cargarDatosSiEsEdicion()
            }
        }
    }
    
    private func cargarDatosSiEsEdicion() {
        if let pub = publicacionAEditar {
            titulo = pub.titulo
            nombreMascota = pub.nombreMascota
            especie = pub.especie
            categoria = pub.categoria
            descripcion = pub.descripcion
            telefonoContacto = pub.telefonoContacto
            latitud = pub.latitud
            longitud = pub.longitud
            fotoData = pub.fotoData
            sonidoSeleccionado = TipoSonidoMascota.allCases.first { $0.nombreArchivo == pub.sonidoAsociado } ?? .silbato
        } else if let coord = locationManager.ultimaUbicacion {
            latitud = coord.latitude
            longitud = coord.longitude
        }
    }
    
    private func validarYGuardar() {
        let tituloLimpio = titulo.trimmingCharacters(in: .whitespacesAndNewlines)
        let nombreLimpio = nombreMascota.trimmingCharacters(in: .whitespacesAndNewlines)
        let telSoloNumeros = telefonoContacto.filter { $0.isNumber }
        
        guard !tituloLimpio.isEmpty, !nombreLimpio.isEmpty else {
            mensajeValidacion = "El título y el nombre de la mascota son obligatorios."
            mostrarAlertaError = true
            return
        }
        
        guard telSoloNumeros.count == 10 else {
            mensajeValidacion = "Ingresa un número de teléfono válido de 10 dígitos."
            mostrarAlertaError = true
            return
        }
        
        if let pub = publicacionAEditar {
            pub.titulo = tituloLimpio
            pub.nombreMascota = nombreLimpio
            pub.especie = especie
            pub.categoria = categoria
            pub.descripcion = descripcion
            pub.telefonoContacto = telSoloNumeros
            pub.latitud = latitud
            pub.longitud = longitud
            pub.sonidoAsociado = sonidoSeleccionado.nombreArchivo
            pub.fotoData = fotoData
        } else {
            let nueva = PublicacionMascota(
                titulo: tituloLimpio,
                nombreMascota: nombreLimpio,
                especie: especie,
                categoria: categoria,
                descripcion: descripcion,
                telefonoContacto: telSoloNumeros,
                latitud: latitud,
                longitud: longitud,
                sonidoAsociado: sonidoSeleccionado.nombreArchivo,
                fotoData: fotoData
            )
            modelContext.insert(nueva)
        }
        
        dismiss()
    }
}