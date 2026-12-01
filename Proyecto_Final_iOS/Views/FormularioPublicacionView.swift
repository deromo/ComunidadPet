import SwiftUI
import SwiftData
import PhotosUI

struct FormularioPublicacionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    
    @ObservedObject var locationManager: LocationManager
    @ObservedObject var audioManager: AudioManager
    var publicacionAEditar: PublicacionMascota? = nil
    var onGuardarExito: ((String) -> Void)? = nil
    
    @State private var titulo = ""
    @State private var nombreMascota = ""
    @State private var especie = "Perro"
    @State private var edadAproximada = ""
    @State private var categoria: CategoriaPublicacion = .extraviado
    @State private var descripcion = ""
    @State private var zona = ""
    @State private var telefonoContacto = ""
    @State private var sonidoSeleccionado: TipoSonidoMascota = .silbato
    
    @State private var latitud: Double = 0.0
    @State private var longitud: Double = 0.0
    @State private var esperandoGPS = false
    
    @State private var itemFotoSeleccionado: PhotosPickerItem?
    @State private var fotoData: Data?
    @State private var errorFoto: String?
    
    // Validación inline sin alerta nativa
    @State private var mensajeValidacion: String?
    @State private var errorTrigger = false
    
    private let especies = ["Perro", "Gato", "Ave", "Otro"]
    
    private var digitosTelefono: String {
        telefonoContacto.filter { $0.isNumber }
    }
    
    private var telefonoTieneCaracteresInvalidos: Bool {
        let permitidos = CharacterSet.decimalDigits.union(CharacterSet(charactersIn: " -()+"))
        return telefonoContacto.unicodeScalars.contains { !permitidos.contains($0) }
    }
    
    private var tieneCoordenadas: Bool {
        abs(latitud) > 0.0001 || abs(longitud) > 0.0001
    }
    
    var body: some View {
        ZStack {
            AmbientMeshBackground()
            
            VStack(spacing: 0) {
                cabeceraGlass
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        if let mensajeValidacion {
                            bannerErrorGlass(mensajeValidacion)
                        }
                        
                        // 1. Categoría (Bento Picker inline sin dropdown nativo)
                        VStack(alignment: .leading, spacing: 10) {
                            tituloSeccion("Categoría", badge: "Obligatorio", obligatorio: true)
                            CategoryBentoPicker(selection: $categoria, compact: true)
                        }
                        .bentoCard(cornerRadius: 24, padding: 14)
                        
                        // 2. Datos básicos
                        VStack(alignment: .leading, spacing: 12) {
                            tituloSeccion("Datos de la mascota", badge: "Obligatorio", obligatorio: true)
                            
                            campoNeumorfico(
                                titulo: "Título de la publicación",
                                requerido: true,
                                placeholder: "Ej. Max perdido en Parque México",
                                texto: $titulo
                            )
                            
                            HStack(spacing: 10) {
                                campoNeumorfico(
                                    titulo: "Nombre",
                                    requerido: true,
                                    placeholder: "Ej. Max",
                                    texto: $nombreMascota
                                )
                                
                                campoNeumorfico(
                                    titulo: "Edad aprox.",
                                    requerido: false,
                                    placeholder: "Ej. 2 años",
                                    texto: $edadAproximada
                                )
                            }
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Especie")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(PetTheme.secondaryText(scheme))
                                
                                TactileChipSelector(
                                    options: especies,
                                    selection: $especie,
                                    accent: PetTheme.accent(for: categoria),
                                    iconForOption: { iconoEspecie($0) }
                                )
                            }
                        }
                        .bentoCard(cornerRadius: 24, padding: 14)
                        
                        // 3. Fotografía
                        VStack(alignment: .leading, spacing: 10) {
                            tituloSeccion("Fotografía", badge: "Opcional", obligatorio: false)
                            
                            if let fotoData, let uiImage = UIImage(data: fotoData) {
                                ZStack(alignment: .bottomTrailing) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(height: 190)
                                        .frame(maxWidth: .infinity)
                                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                    
                                    HStack(spacing: 8) {
                                        PhotosPicker(selection: $itemFotoSeleccionado, matching: .images) {
                                            Label("Cambiar", systemImage: "photo")
                                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                                .foregroundStyle(PetTheme.primaryText(scheme))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 7)
                                                .glassCard(cornerRadius: 999)
                                        }
                                        
                                        Button {
                                            withAnimation(.easeOut(duration: 0.2)) {
                                                self.fotoData = nil
                                                self.itemFotoSeleccionado = nil
                                            }
                                        } label: {
                                            Image(systemName: "trash.fill")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundStyle(PetTheme.danger)
                                                .frame(width: 32, height: 32)
                                                .glassCard(cornerRadius: 16)
                                        }
                                        .buttonStyle(TactileButtonStyle())
                                    }
                                    .padding(10)
                                }
                            } else {
                                PhotosPicker(selection: $itemFotoSeleccionado, matching: .images) {
                                    VStack(spacing: 8) {
                                        ZStack {
                                            Circle()
                                                .fill(PetTheme.brandAccent.opacity(0.14))
                                                .frame(width: 46, height: 46)
                                            Image(systemName: "photo.badge.plus")
                                                .font(.system(size: 20, weight: .bold))
                                                .foregroundStyle(PetTheme.brandAccent)
                                        }
                                        Text("Seleccionar foto de galería")
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .foregroundStyle(PetTheme.primaryText(scheme))
                                        Text("Ayuda a identificar rápidamente a la mascota")
                                            .font(.system(size: 12))
                                            .foregroundStyle(PetTheme.secondaryText(scheme))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 22)
                                    .neumorphicInset(cornerRadius: 18)
                                }
                            }
                            
                            if let errorFoto {
                                Text(errorFoto)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(PetTheme.danger)
                            }
                        }
                        .bentoCard(cornerRadius: 24, padding: 14)
                        
                        // 4. Detalles, Zona y Teléfono
                        VStack(alignment: .leading, spacing: 12) {
                            tituloSeccion("Detalles y contacto", badge: "Teléfono obligatorio", obligatorio: true)
                            
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Descripción o señas particulares")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(PetTheme.secondaryText(scheme))
                                    Spacer()
                                    Text("Opcional")
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                        .foregroundStyle(PetTheme.secondaryText(scheme))
                                }
                                
                                TextField("Color de collar, carácter, horario de paseo...", text: $descripcion, axis: .vertical)
                                    .lineLimit(3...6)
                                    .font(.system(size: 14))
                                    .foregroundStyle(PetTheme.primaryText(scheme))
                                    .padding(12)
                                    .neumorphicInset(cornerRadius: 14)
                            }
                            
                            campoNeumorfico(
                                titulo: "Zona / Colonia",
                                requerido: false,
                                placeholder: "Se autocompleta con GPS o escríbela",
                                texto: $zona
                            )
                            
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Teléfono de contacto (10 dígitos)")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(PetTheme.secondaryText(scheme))
                                    Spacer()
                                    Text("\(digitosTelefono.count)/10 dígitos")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(
                                            !telefonoTieneCaracteresInvalidos && digitosTelefono.count == 10
                                            ? PetTheme.success
                                            : PetTheme.secondaryText(scheme)
                                        )
                                }
                                
                                TextField("Ej. 55 1234 5678", text: $telefonoContacto)
                                    .keyboardType(.phonePad)
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundStyle(PetTheme.primaryText(scheme))
                                    .padding(12)
                                    .neumorphicInset(cornerRadius: 14)
                                
                                if telefonoTieneCaracteresInvalidos {
                                    Text("Usa únicamente números (sin letras ni símbolos extraños).")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(PetTheme.danger)
                                }
                            }
                        }
                        .bentoCard(cornerRadius: 24, padding: 14)
                        
                        // 5. Audio Interactivo (Inline Bento Cards)
                        VStack(alignment: .leading, spacing: 10) {
                            tituloSeccion("Sonido de ficha", badge: "Toca ▶ para probar", obligatorio: false)
                            SoundBentoSelector(
                                selection: $sonidoSeleccionado,
                                audioManager: audioManager,
                                accent: PetTheme.accent(for: categoria)
                            )
                        }
                        .bentoCard(cornerRadius: 24, padding: 14)
                        
                        // 6. Ubicación GPS Reactiva
                        VStack(alignment: .leading, spacing: 10) {
                            tituloSeccion("Ubicación GPS", badge: "Opcional", obligatorio: false)
                            
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    if locationManager.estaBuscandoUbicacion && esperandoGPS {
                                        HStack(spacing: 6) {
                                            ProgressView()
                                                .controlSize(.small)
                                            Text("Obteniendo coordenadas...")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(PetTheme.brandAccent)
                                        }
                                    } else if tieneCoordenadas {
                                        Label("Coordenadas listas", systemImage: "checkmark.circle.fill")
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .foregroundStyle(PetTheme.success)
                                        Text(String(format: "Lat: %.4f, Lon: %.4f", latitud, longitud))
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(PetTheme.secondaryText(scheme))
                                    } else {
                                        Text("Sin coordenadas capturadas")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(PetTheme.secondaryText(scheme))
                                        Text("Útil para mostrar la mascota en el mapa vecinal")
                                            .font(.system(size: 11))
                                            .foregroundStyle(PetTheme.secondaryText(scheme))
                                    }
                                }
                                
                                Spacer()
                                
                                if tieneCoordenadas {
                                    Button {
                                        withAnimation(.easeOut(duration: 0.2)) {
                                            latitud = 0.0
                                            longitud = 0.0
                                        }
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(PetTheme.secondaryText(scheme))
                                            .frame(width: 32, height: 32)
                                            .neumorphicInset(cornerRadius: 12)
                                    }
                                    .buttonStyle(TactileButtonStyle())
                                }
                                
                                Button {
                                    capturarGPSReactivo()
                                } label: {
                                    Label("Obtener GPS", systemImage: "location.fill")
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 9)
                                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(PetTheme.brandAccent))
                                }
                                .buttonStyle(TactileButtonStyle())
                            }
                            
                            if let errorGPS = locationManager.mensajeError, !errorGPS.isEmpty {
                                Text(errorGPS)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(PetTheme.warning)
                            }
                        }
                        .bentoCard(cornerRadius: 24, padding: 14)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
            }
        }
        .sensoryFeedback(.error, trigger: errorTrigger)
        .onChange(of: itemFotoSeleccionado) { _, nuevoItem in
            Task {
                errorFoto = nil
                guard let nuevoItem else { return }
                do {
                    if let data = try await nuevoItem.loadTransferable(type: Data.self) {
                        await MainActor.run {
                            fotoData = data
                        }
                    } else {
                        await MainActor.run {
                            errorFoto = "No se pudo leer la imagen seleccionada."
                        }
                    }
                } catch {
                    await MainActor.run {
                        errorFoto = "Error al cargar foto: \(error.localizedDescription)"
                    }
                }
            }
        }
        .onChange(of: locationManager.ultimaActualizacionGPS) { _, _ in
            if esperandoGPS, let coord = locationManager.ultimaUbicacion {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    latitud = coord.latitude
                    longitud = coord.longitude
                    esperandoGPS = false
                    if zona.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                       let zonaDetectada = locationManager.ultimaZonaDetectada {
                        zona = zonaDetectada
                    }
                }
            }
        }
        .onChange(of: locationManager.ultimaZonaDetectada) { _, nuevaZona in
            if esperandoGPS || zona.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let nuevaZona, !nuevaZona.isEmpty, tieneCoordenadas {
                zona = nuevaZona
            }
        }
        .onAppear {
            cargarDatosSiEsEdicion()
        }
    }
    
    // MARK: - Subcomponentes de Formulario
    private var cabeceraGlass: some View {
        HStack {
            Button {
                audioManager.detener()
                dismiss()
            } label: {
                Text("Cancelar")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(PetTheme.secondaryText(scheme))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .neumorphicInset(cornerRadius: 14)
            }
            .buttonStyle(TactileButtonStyle())
            
            Spacer()
            
            Text(publicacionAEditar == nil ? "Nueva Ficha" : "Editar Ficha")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(PetTheme.primaryText(scheme))
            
            Spacer()
            
            Button {
                validarYGuardar()
            } label: {
                Text("Guardar")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(PetTheme.accent(for: categoria)))
            }
            .buttonStyle(TactileButtonStyle())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassCard(cornerRadius: 0)
    }
    
    private func bannerErrorGlass(_ mensaje: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(PetTheme.danger)
            Text(mensaje)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(PetTheme.primaryText(scheme))
            Spacer()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(PetTheme.danger.opacity(0.14))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(PetTheme.danger.opacity(0.45), lineWidth: 1)
                )
        )
    }
    
    private func tituloSeccion(_ titulo: String, badge: String, obligatorio: Bool) -> some View {
        HStack {
            Text(titulo)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(PetTheme.primaryText(scheme))
            Spacer()
            Text(badge)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(obligatorio ? PetTheme.accent(for: categoria) : PetTheme.secondaryText(scheme))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(obligatorio ? PetTheme.accent(for: categoria).opacity(0.14) : PetTheme.insetSurface(scheme))
                )
        }
    }
    
    private func campoNeumorfico(titulo: String, requerido: Bool, placeholder: String, texto: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
                Text(titulo)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(PetTheme.secondaryText(scheme))
                if requerido {
                    Text("*")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(PetTheme.accent(for: categoria))
                }
            }
            
            TextField(placeholder, text: texto)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(PetTheme.primaryText(scheme))
                .padding(12)
                .neumorphicInset(cornerRadius: 14)
        }
    }
    
    private func iconoEspecie(_ especie: String) -> String {
        switch especie {
        case "Perro": return "dog.fill"
        case "Gato": return "cat.fill"
        case "Ave": return "bird.fill"
        default: return "pawprint.fill"
        }
    }
    
    // MARK: - Lógica
    private func capturarGPSReactivo() {
        esperandoGPS = true
        locationManager.solicitarUbicacion()
        if let coord = locationManager.ultimaUbicacion {
            latitud = coord.latitude
            longitud = coord.longitude
            if zona.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let zonaDetectada = locationManager.ultimaZonaDetectada {
                zona = zonaDetectada
            }
        }
    }
    
    private func cargarDatosSiEsEdicion() {
        if let pub = publicacionAEditar {
            titulo = pub.titulo
            nombreMascota = pub.nombreMascota
            especie = pub.especie
            edadAproximada = pub.edadAproximada
            categoria = pub.categoria
            descripcion = pub.descripcion
            zona = pub.zona
            telefonoContacto = pub.telefonoContacto
            latitud = pub.latitud
            longitud = pub.longitud
            fotoData = pub.fotoData
            sonidoSeleccionado = TipoSonidoMascota.allCases.first { $0.nombreArchivo == pub.sonidoAsociado } ?? .silbato
        } else if let coord = locationManager.ultimaUbicacion {
            latitud = coord.latitude
            longitud = coord.longitude
            if let zonaDetectada = locationManager.ultimaZonaDetectada {
                zona = zonaDetectada
            }
        }
    }
    
    private func validarYGuardar() {
        let tituloLimpio = titulo.trimmingCharacters(in: .whitespacesAndNewlines)
        let nombreLimpio = nombreMascota.trimmingCharacters(in: .whitespacesAndNewlines)
        let zonaLimpia = zona.trimmingCharacters(in: .whitespacesAndNewlines)
        let edadLimpia = edadAproximada.trimmingCharacters(in: .whitespacesAndNewlines)
        let telSoloNumeros = digitosTelefono
        
        guard !tituloLimpio.isEmpty, !nombreLimpio.isEmpty else {
            mostrarError("El título y el nombre de la mascota son obligatorios.")
            return
        }
        
        guard !telefonoTieneCaracteresInvalidos, telSoloNumeros.count == 10 else {
            mostrarError("Ingresa un número de teléfono válido de exactamente 10 dígitos numéricos.")
            return
        }
        
        audioManager.detener()
        
        if let pub = publicacionAEditar {
            pub.titulo = tituloLimpio
            pub.nombreMascota = nombreLimpio
            pub.especie = especie
            pub.edadAproximada = edadLimpia
            pub.categoria = categoria
            pub.descripcion = descripcion.trimmingCharacters(in: .whitespacesAndNewlines)
            pub.zona = zonaLimpia
            pub.telefonoContacto = telSoloNumeros
            pub.latitud = latitud
            pub.longitud = longitud
            pub.sonidoAsociado = sonidoSeleccionado.nombreArchivo
            pub.fotoData = fotoData
            onGuardarExito?("Ficha actualizada")
        } else {
            let nueva = PublicacionMascota(
                titulo: tituloLimpio,
                nombreMascota: nombreLimpio,
                especie: especie,
                categoria: categoria,
                descripcion: descripcion.trimmingCharacters(in: .whitespacesAndNewlines),
                telefonoContacto: telSoloNumeros,
                zona: zonaLimpia,
                edadAproximada: edadLimpia,
                latitud: latitud,
                longitud: longitud,
                sonidoAsociado: sonidoSeleccionado.nombreArchivo,
                fotoData: fotoData
            )
            modelContext.insert(nueva)
            onGuardarExito?("Publicación creada")
        }
        
        audioManager.reproducirConfirmacion()
        dismiss()
    }
    
    private func mostrarError(_ mensaje: String) {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            mensajeValidacion = mensaje
        }
        errorTrigger.toggle()
    }
}
