import SwiftUI
import SwiftData
import PhotosUI
import MapKit
import UIKit

struct FormularioPublicacionView: View {
    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @EnvironmentObject private var ubicacion: LocationManager
    @EnvironmentObject private var audio: AudioManager
    @EnvironmentObject private var avisos: CentroAvisos
    @EnvironmentObject private var estado: EstadoApp

    var publicacionAEditar: PublicacionMascota? = nil
    var categoriaInicial: CategoriaPublicacion = .extraviado

    @State private var borrador = Borrador()
    @State private var original = Borrador()
    @State private var cargado = false

    @State private var itemFoto: PhotosPickerItem?
    @State private var vistaPrevia: UIImage?
    @State private var cargandoFoto = false
    @State private var errorFoto: String?

    @State private var esperandoGPS = false
    @State private var elegirEnMapa = false
    @State private var intentoGuardar = false
    @State private var confirmarDescartar = false
    @State private var intentosFallidos = 0
    @FocusState private var campo: Campo?

    private enum Campo: Hashable {
        case nombre, edad, titulo, descripcion, zona, telefono
    }

    struct Borrador: Equatable {
        var categoria: CategoriaPublicacion = .extraviado
        var nombre = ""
        var especie = "Perro"
        var edad = ""
        var titulo = ""
        var descripcion = ""
        var zona = ""
        var telefono = ""
        var latitud = 0.0
        var longitud = 0.0
        var sonido: TipoSonidoMascota = .silbato
        var fotoData: Data?

        var digitos: String { telefono.filter { $0.isASCII && $0.isNumber } }
        var tieneCoordenadas: Bool { abs(latitud) > 0.0001 || abs(longitud) > 0.0001 }
    }

    private var esEdicion: Bool { publicacionAEditar != nil }
    private var hayCambios: Bool { borrador != original }

    private var errores: [Campo: String] {
        var e: [Campo: String] = [:]
        if borrador.nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            e[.nombre] = "Escribe el nombre de la mascota."
        }
        if borrador.titulo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            e[.titulo] = "Agrega un título corto."
        }
        let n = borrador.digitos.count
        if n == 0 {
            e[.telefono] = "Agrega un teléfono para que puedan contactarte."
        } else if n < 10 {
            e[.telefono] = n == 9 ? "Falta 1 dígito." : "Faltan \(10 - n) dígitos."
        }
        return e
    }

    private func error(_ c: Campo) -> String? {
        intentoGuardar ? errores[c] : nil
    }

    private var sugerenciaTitulo: String? {
        let nombre = borrador.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard borrador.titulo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !nombre.isEmpty else { return nil }
        return borrador.categoria.sugerenciaTitulo(nombre: nombre, zona: borrador.zona)
    }

    var body: some View {
        NavigationStack {
            Form {
                seccionCategoria
                seccionFoto
                seccionMascota
                seccionPublicacion
                seccionUbicacion
                seccionContacto
                seccionSonido
            }
            .scrollContentBackground(.hidden)
            .background(Paleta.papel)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(esEdicion ? "Editar publicación" : "Nueva publicación")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { cancelar() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(esEdicion ? "Guardar" : "Publicar") { guardar() }
                        .fontWeight(.semibold)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Listo") { campo = nil }
                }
            }
        }
        .tint(Paleta.tinta)
        .interactiveDismissDisabled(hayCambios)
        .confirmationDialog(
            esEdicion ? "¿Descartar los cambios?" : "¿Descartar esta publicación?",
            isPresented: $confirmarDescartar,
            titleVisibility: .visible
        ) {
            Button("Descartar", role: .destructive) {
                audio.detener()
                dismiss()
            }
            Button("Seguir editando", role: .cancel) {}
        }
        .sensoryFeedback(.error, trigger: intentosFallidos)
        .sheet(isPresented: $elegirEnMapa) {
            SelectorMapaView(
                coordenadaInicial: borrador.tieneCoordenadas
                    ? CLLocationCoordinate2D(latitude: borrador.latitud, longitude: borrador.longitud)
                    : ubicacion.ultimaUbicacion,
                color: borrador.categoria.color,
                icono: borrador.categoria.icono
            ) { elegida in
                withAnimation(.snappy) {
                    borrador.latitud = elegida.latitude
                    borrador.longitud = elegida.longitude
                }
                ubicacion.geocodificar(coordenada: elegida) { zona in
                    if let zona { borrador.zona = zona }
                }
            }
        }
        .onAppear(perform: cargarDatos)
        .onDisappear { audio.detener() }
        .onChange(of: itemFoto) { _, nuevo in
            if let nuevo { cargarFoto(nuevo) }
        }
        .onChange(of: borrador.telefono) { _, nuevo in
            let formateado = Self.formatearTelefono(nuevo)
            if formateado != nuevo { borrador.telefono = formateado }
        }
        .onChange(of: ubicacion.ultimaActualizacionGPS) { _, _ in
            guard esperandoGPS, let coord = ubicacion.ultimaUbicacion else { return }
            aplicarUbicacion(coord)
        }
        .onChange(of: ubicacion.ultimaZonaDetectada) { _, zona in
            if let zona, esperandoGPS || borrador.zona.isEmpty, borrador.tieneCoordenadas {
                borrador.zona = zona
            }
        }
        .onChange(of: ubicacion.mensajeError) { _, mensaje in
            if mensaje != nil { esperandoGPS = false }
        }
    }

    // MARK: - Secciones

    private var seccionCategoria: some View {
        Section {
            HStack(spacing: 8) {
                ForEach(CategoriaPublicacion.allCases, id: \.self) { categoria in
                    let activa = borrador.categoria == categoria
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { borrador.categoria = categoria }
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: categoria.icono)
                                .font(.system(size: 17, weight: .bold))
                            Text(categoria.rawValue)
                                .font(.footnote.weight(.bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(activa ? Paleta.tintaFija : Paleta.tinta)
                        .frame(maxWidth: .infinity)
                        .frame(height: 64)
                        .caraBrutal(activa ? categoria.color : Paleta.hoja, radio: 14, borde: activa ? 2 : 1.5)
                    }
                    .buttonStyle(PresionBrutal(radio: 14, distancia: activa ? 3 : 0))
                    .accessibilityAddTraits(activa ? .isSelected : [])
                }
            }
            .padding(.trailing, 3)
            .padding(.bottom, 3)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            .sensoryFeedback(.selection, trigger: borrador.categoria)
        } footer: {
            Text(borrador.categoria.ayudaFormulario)
                .contentTransition(.opacity)
        }
    }

    @ViewBuilder
    private var seccionFoto: some View {
        Section {
            if let vistaPrevia {
                Image(uiImage: vistaPrevia)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 220)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Paleta.hoja)
                    .accessibilityLabel("Foto seleccionada")

                PhotosPicker(selection: $itemFoto, matching: .images) {
                    Label("Cambiar foto", systemImage: "photo.on.rectangle")
                }
                .listRowBackground(Paleta.hoja)
                Button(role: .destructive) {
                    withAnimation(.snappy) {
                        borrador.fotoData = nil
                        self.vistaPrevia = nil
                    }
                } label: {
                    Label("Quitar foto", systemImage: "trash")
                }
                .foregroundStyle(Paleta.error)
                .listRowBackground(Paleta.hoja)
            } else {
                PhotosPicker(selection: $itemFoto, matching: .images) {
                    VStack(spacing: 8) {
                        if cargandoFoto {
                            ProgressView()
                                .frame(width: 48, height: 48)
                        } else {
                            Image(systemName: "photo.badge.plus")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(Paleta.tintaFija)
                                .frame(width: 48, height: 48)
                                .caraBrutal(Paleta.amarillo, radio: 14)
                                .sombraBrutal(radio: 14, distancia: 3)
                                .rotationEffect(.degrees(-4))
                        }
                        Text(cargandoFoto ? "Cargando foto…" : "Agregar foto")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Paleta.tinta)
                        Text("Una foto clara de la cara ayuda a reconocerla.")
                            .font(.footnote)
                            .foregroundStyle(Paleta.tintaSecundaria)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 22)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Paleta.tinta, style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                    )
                }
                .buttonStyle(.plain)
                .disabled(cargandoFoto)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
        } header: {
            Text("Foto")
        } footer: {
            if let errorFoto {
                Text(errorFoto).foregroundStyle(Paleta.error)
            }
        }
    }

    private var seccionMascota: some View {
        Section {
            LabeledContent {
                TextField("Ej. Max", text: $borrador.nombre)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.words)
                    .focused($campo, equals: .nombre)
                    .submitLabel(.next)
                    .onSubmit { campo = .edad }
            } label: {
                etiquetaCampo("Nombre", error: error(.nombre) != nil)
            }

            Picker("Especie", selection: $borrador.especie) {
                ForEach(Especies.todas, id: \.self) { especie in
                    Label(especie, systemImage: Especies.icono(especie)).tag(especie)
                }
            }

            LabeledContent("Edad") {
                TextField("Opcional", text: $borrador.edad)
                    .multilineTextAlignment(.trailing)
                    .focused($campo, equals: .edad)
                    .submitLabel(.next)
                    .onSubmit { campo = .titulo }
            }
        } header: {
            Text("Mascota")
        } footer: {
            if let mensaje = error(.nombre) {
                Text(mensaje).foregroundStyle(Paleta.error)
            } else if borrador.categoria == .extraviado {
                Text("Si no sabes su nombre, escribe cómo la reconocerías, por ejemplo «Perro café».")
            }
        }
        .listRowBackground(Paleta.hoja)
    }

    private var seccionPublicacion: some View {
        Section {
            TextField(borrador.categoria.ejemploTitulo, text: $borrador.titulo, axis: .vertical)
                .lineLimit(1...3)
                .font(.body.weight(.medium))
                .focused($campo, equals: .titulo)
                .submitLabel(.next)
                .onSubmit { campo = .descripcion }

            TextField("Señas particulares, carácter, horarios…", text: $borrador.descripcion, axis: .vertical)
                .lineLimit(3...8)
                .focused($campo, equals: .descripcion)
        } header: {
            etiquetaCampo("Título y descripción", error: error(.titulo) != nil)
        } footer: {
            if let sugerencia = sugerenciaTitulo {
                Button {
                    withAnimation(.snappy) { borrador.titulo = sugerencia }
                } label: {
                    Text("Usar «\(sugerencia)»")
                        .underline()
                }
                .buttonStyle(.plain)
                .foregroundStyle(Paleta.tinta)
            } else if let mensaje = error(.titulo) {
                Text(mensaje).foregroundStyle(Paleta.error)
            }
        }
        .listRowBackground(Paleta.hoja)
    }

    @ViewBuilder
    private var seccionUbicacion: some View {
        Section {
            if borrador.tieneCoordenadas {
                let coord = CLLocationCoordinate2D(latitude: borrador.latitud, longitude: borrador.longitud)
                Map(
                    initialPosition: .region(MKCoordinateRegion(center: coord, latitudinalMeters: 700, longitudinalMeters: 700)),
                    interactionModes: []
                ) {
                    Marker(borrador.nombre.isEmpty ? "Aquí" : borrador.nombre, systemImage: borrador.categoria.icono, coordinate: coord)
                        .tint(borrador.categoria.color)
                }
                .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
                .frame(height: 150)
                .id("\(borrador.latitud),\(borrador.longitud)")
                .listRowInsets(EdgeInsets())
                .accessibilityLabel("Ubicación guardada en el mapa")

                Button {
                    elegirEnMapa = true
                } label: {
                    Label("Ajustar punto en el mapa", systemImage: "hand.point.up.left")
                }

                Button {
                    capturarUbicacion()
                } label: {
                    HStack {
                        Label("Actualizar con mi ubicación", systemImage: "location")
                        Spacer()
                        if esperandoGPS { ProgressView() }
                    }
                }
                .disabled(esperandoGPS)

                Button(role: .destructive) {
                    withAnimation(.snappy) {
                        borrador.latitud = 0
                        borrador.longitud = 0
                    }
                } label: {
                    Label("Quitar ubicación", systemImage: "location.slash")
                }
                .foregroundStyle(Paleta.error)
            } else if ubicacion.permisoDenegado {
                HStack(spacing: 12) {
                    Text("La ubicación está desactivada para ComunidadPet.")
                        .font(.subheadline)
                        .foregroundStyle(Paleta.tintaSecundaria)
                    Spacer(minLength: 4)
                    Button("Ajustes") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .buttonStyle(BotonBrutal(relleno: Paleta.hoja, texto: Paleta.tinta, compacto: true, anchoCompleto: false))
                }
                Button {
                    elegirEnMapa = true
                } label: {
                    Label("Elegir punto en el mapa", systemImage: "map")
                }
            } else {
                Button {
                    capturarUbicacion()
                } label: {
                    HStack {
                        Label("Usar mi ubicación actual", systemImage: "location.fill")
                        Spacer()
                        if esperandoGPS { ProgressView() }
                    }
                }
                .disabled(esperandoGPS)

                Button {
                    elegirEnMapa = true
                } label: {
                    Label("Elegir otro punto en el mapa", systemImage: "map")
                }
            }

            LabeledContent(borrador.categoria.etiquetaZona) {
                TextField("Colonia o calle", text: $borrador.zona)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.words)
                    .focused($campo, equals: .zona)
                    .submitLabel(.next)
                    .onSubmit { campo = .telefono }
            }
        } header: {
            Text(borrador.categoria.tituloUbicacion)
        } footer: {
            if let mensaje = ubicacion.mensajeError, !ubicacion.permisoDenegado {
                Text(mensaje).foregroundStyle(Paleta.error)
            } else {
                Text("Con la ubicación, la publicación aparece en el mapa y tus vecinos ven a qué distancia está.")
            }
        }
        .listRowBackground(Paleta.hoja)
    }

    private var seccionContacto: some View {
        Section {
            LabeledContent {
                TextField("55 1234 5678", text: $borrador.telefono)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .focused($campo, equals: .telefono)
            } label: {
                etiquetaCampo("Teléfono", error: error(.telefono) != nil)
            }
        } header: {
            Text("Contacto")
        } footer: {
            HStack(spacing: 4) {
                if let mensaje = error(.telefono) {
                    Text(mensaje).foregroundStyle(Paleta.error)
                } else if borrador.digitos.count == 10 {
                    Image(systemName: "checkmark")
                    Text("Número completo")
                } else {
                    Text("10 dígitos. Se muestra a quien abra la publicación.")
                }
            }
            .contentTransition(.opacity)
        }
        .listRowBackground(Paleta.hoja)
    }

    private var seccionSonido: some View {
        Section {
            ForEach(TipoSonidoMascota.allCases, id: \.self) { sonido in
                let elegido = borrador.sonido == sonido
                let sonando = audio.estaSonando(sonido.nombreArchivo)
                HStack(spacing: 12) {
                    Button {
                        withAnimation(.snappy) { borrador.sonido = sonido }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: sonido.icono)
                                .foregroundStyle(Paleta.tintaSecundaria)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(sonido.rawValue)
                                    .foregroundStyle(Paleta.tinta)
                                Text(sonido.descripcionCorta)
                                    .font(.footnote)
                                    .foregroundStyle(Paleta.tintaSecundaria)
                            }
                            Spacer(minLength: 4)
                            if elegido {
                                Image(systemName: "checkmark")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Paleta.tinta)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(elegido ? .isSelected : [])

                    Button {
                        audio.alternar(sonido.nombreArchivo)
                    } label: {
                        Image(systemName: sonando ? "stop.circle.fill" : "play.circle")
                            .font(.title2)
                            .foregroundStyle(Paleta.tinta)
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(sonando ? "Detener \(sonido.rawValue)" : "Escuchar \(sonido.rawValue)")
                }
            }
        } header: {
            Text("Sonido para llamarla")
        } footer: {
            Text("Se puede reproducir desde la publicación para llamar a la mascota.")
        }
        .listRowBackground(Paleta.hoja)
    }

    private func etiquetaCampo(_ texto: String, error: Bool) -> some View {
        HStack(spacing: 4) {
            Text(texto)
            if error {
                Image(systemName: "exclamationmark.circle.fill")
                    .imageScale(.small)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .foregroundStyle(error ? Paleta.error : Paleta.tinta)
        .animation(.snappy, value: error)
    }

    // MARK: - Lógica

    static func formatearTelefono(_ texto: String) -> String {
        var digitos = texto.filter { $0.isASCII && $0.isNumber }
        // Si pegan el número con lada de país (+52 55 ...), se quita el 52.
        if digitos.count > 10 && digitos.hasPrefix("52") {
            digitos.removeFirst(2)
        }
        var resultado = ""
        for (i, c) in digitos.prefix(10).enumerated() {
            if i == 2 || i == 6 { resultado.append(" ") }
            resultado.append(c)
        }
        return resultado
    }

    private func cargarDatos() {
        guard !cargado else { return }
        cargado = true

        if let p = publicacionAEditar {
            borrador = Borrador(
                categoria: p.categoria,
                nombre: p.nombreMascota,
                especie: p.especie,
                edad: p.edadAproximada,
                titulo: p.titulo,
                descripcion: p.descripcion,
                zona: p.zona,
                telefono: Self.formatearTelefono(p.telefonoContacto),
                latitud: p.latitud,
                longitud: p.longitud,
                sonido: TipoSonidoMascota.desde(archivo: p.sonidoAsociado),
                fotoData: p.fotoData
            )
            if let data = p.fotoData {
                vistaPrevia = CacheImagenes.reducir(data, maxPixeles: 1200)
            }
        } else {
            borrador.categoria = categoriaInicial
            if let coord = ubicacion.ultimaUbicacion {
                borrador.latitud = coord.latitude
                borrador.longitud = coord.longitude
                borrador.zona = ubicacion.ultimaZonaDetectada ?? ""
            }
        }
        original = borrador
    }

    private func cargarFoto(_ item: PhotosPickerItem) {
        cargandoFoto = true
        errorFoto = nil
        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else {
                    await MainActor.run {
                        errorFoto = "No se pudo leer la imagen. Prueba con otra."
                        cargandoFoto = false
                    }
                    return
                }
                let lista = await Task.detached(priority: .userInitiated) {
                    CacheImagenes.prepararParaGuardar(data) ?? data
                }.value
                let previa = CacheImagenes.reducir(lista, maxPixeles: 1200)
                await MainActor.run {
                    withAnimation(.snappy) {
                        borrador.fotoData = lista
                        vistaPrevia = previa
                    }
                    cargandoFoto = false
                    itemFoto = nil
                }
            } catch {
                await MainActor.run {
                    errorFoto = "No se pudo cargar la foto. Prueba con otra."
                    cargandoFoto = false
                }
            }
        }
    }

    private func capturarUbicacion() {
        esperandoGPS = true
        ubicacion.solicitarUbicacion()
    }

    private func aplicarUbicacion(_ coord: CLLocationCoordinate2D) {
        withAnimation(.snappy) {
            borrador.latitud = coord.latitude
            borrador.longitud = coord.longitude
            if borrador.zona.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let zona = ubicacion.ultimaZonaDetectada {
                borrador.zona = zona
            }
        }
        esperandoGPS = false
    }

    private func cancelar() {
        if hayCambios {
            confirmarDescartar = true
        } else {
            audio.detener()
            dismiss()
        }
    }

    private func guardar() {
        intentoGuardar = true
        let orden: [Campo] = [.nombre, .titulo, .telefono]
        if let primero = orden.first(where: { errores[$0] != nil }) {
            intentosFallidos += 1
            campo = primero
            return
        }

        audio.detener()
        let limpio: (String) -> String = { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

        let destino: PublicacionMascota
        if let p = publicacionAEditar {
            p.titulo = limpio(borrador.titulo)
            p.nombreMascota = limpio(borrador.nombre)
            p.especie = borrador.especie
            p.edadAproximada = limpio(borrador.edad)
            p.categoria = borrador.categoria
            p.descripcion = limpio(borrador.descripcion)
            p.zona = limpio(borrador.zona)
            p.telefonoContacto = borrador.digitos
            p.latitud = borrador.latitud
            p.longitud = borrador.longitud
            p.sonidoAsociado = borrador.sonido.nombreArchivo
            p.fotoData = borrador.fotoData
            destino = p
        } else {
            let nueva = PublicacionMascota(
                titulo: limpio(borrador.titulo),
                nombreMascota: limpio(borrador.nombre),
                especie: borrador.especie,
                categoria: borrador.categoria,
                descripcion: limpio(borrador.descripcion),
                telefonoContacto: borrador.digitos,
                zona: limpio(borrador.zona),
                edadAproximada: limpio(borrador.edad),
                latitud: borrador.latitud,
                longitud: borrador.longitud,
                sonidoAsociado: borrador.sonido.nombreArchivo,
                fotoData: borrador.fotoData
            )
            contexto.insert(nueva)
            destino = nueva
        }

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.snappy) { estado.revelar(destino, ubicacion: ubicacion) }
        avisos.mostrar(
            esEdicion ? "Cambios guardados" : "Publicado en \(borrador.categoria.rawValue)",
            icono: "checkmark"
        )
        let esNueva = !esEdicion
        dismiss()
        if esNueva {
            // Al publicar se abre la ficha nueva y el mapa se centra en ella,
            // para que se vea de inmediato cómo la verán los vecinos.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                estado.abrir(destino)
            }
        }
    }
}

// MARK: - Selector de ubicación en el mapa

struct SelectorMapaView: View {
    var coordenadaInicial: CLLocationCoordinate2D?
    var color: Color
    var icono: String
    var alConfirmar: (CLLocationCoordinate2D) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var camara: MapCameraPosition = .automatic
    @State private var centro: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: 19.4126, longitude: -99.1662)
    @State private var arrastrando = false

    var body: some View {
        NavigationStack {
            ZStack {
                MapReader { lector in
                    Map(position: $camara) {
                        UserAnnotation()
                    }
                    .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .including([.park])))
                    .mapControls {
                        MapUserLocationButton()
                        MapCompass()
                    }
                    .onMapCameraChange(frequency: .continuous) { contexto in
                        centro = contexto.region.center
                    }
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 4)
                            .onChanged { _ in
                                if !arrastrando { withAnimation(.snappy) { arrastrando = true } }
                            }
                            .onEnded { _ in
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { arrastrando = false }
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            }
                    )
                    .onTapGesture { punto in
                        if let coord = lector.convert(punto, from: .local) {
                            centro = coord
                            withAnimation(.smooth(duration: 0.45)) {
                                camara = .region(MKCoordinateRegion(
                                    center: coord,
                                    latitudinalMeters: 700,
                                    longitudinalMeters: 700
                                ))
                            }
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                    }
                }

                // Pin fijo en el centro que se levanta al mover el mapa
                VStack(spacing: -2) {
                    Image(systemName: icono)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Paleta.tintaFija)
                        .frame(width: 40, height: 40)
                        .background(color, in: Circle())
                        .overlay(Circle().strokeBorder(Paleta.tintaFija, lineWidth: 2))
                        .background(Circle().fill(Paleta.tintaFija).offset(x: 2, y: 2))
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Paleta.tintaFija)
                    Ellipse()
                        .fill(.black.opacity(arrastrando ? 0.18 : 0.32))
                        .frame(width: arrastrando ? 16 : 10, height: 4)
                        .padding(.top, arrastrando ? 10 : 3)
                }
                .offset(y: arrastrando ? -28 : -20)
                .allowsHitTesting(false)
            }
            .safeAreaInset(edge: .bottom) {
                Group {
                    if verticalSizeClass == .compact {
                        HStack(spacing: 14) {
                            Text("Mueve el mapa o toca un punto")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(Paleta.tintaSecundaria)
                            Spacer(minLength: 8)
                            Button {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                alConfirmar(centro)
                                dismiss()
                            } label: {
                                Label("Confirmar punto", systemImage: "checkmark")
                            }
                            .buttonStyle(BotonBrutal(compacto: true, anchoCompleto: false))
                        }
                    } else {
                        VStack(spacing: 10) {
                            Text("Mueve el mapa o toca un punto exacto")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(Paleta.tintaSecundaria)
                            Button {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                alConfirmar(centro)
                                dismiss()
                            } label: {
                                Label("Confirmar este punto", systemImage: "checkmark")
                            }
                            .buttonStyle(BotonBrutal())
                            .padding(.trailing, 4)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 10)
                .background(Paleta.papel)
                .overlay(alignment: .top) {
                    Rectangle().fill(Paleta.tinta).frame(height: 2)
                }
            }
            .navigationTitle("Elegir punto")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .onAppear {
                let inicial = coordenadaInicial ?? CLLocationCoordinate2D(latitude: 19.4126, longitude: -99.1662)
                centro = inicial
                camara = .region(MKCoordinateRegion(
                    center: inicial,
                    latitudinalMeters: 750,
                    longitudinalMeters: 750
                ))
            }
        }
        .tint(Paleta.tinta)
    }
}
