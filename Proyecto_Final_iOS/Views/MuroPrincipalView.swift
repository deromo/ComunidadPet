import SwiftUI
import SwiftData

struct MuroPrincipalView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var scheme
    
    @Query(sort: \PublicacionMascota.fechaPublicacion, order: .reverse)
    private var publicaciones: [PublicacionMascota]
    
    @ObservedObject var locationManager: LocationManager
    @ObservedObject var audioManager: AudioManager
    
    var onAbrirFormulario: () -> Void
    var onAbrirMapa: () -> Void
    var onMostrarToast: (String) -> Void
    
    @State private var categoriaSeleccionada: CategoriaPublicacion = .extraviado
    @State private var filtroEstado: String = "Todos"
    @State private var textoBusqueda: String = ""
    @State private var publicacionAEliminar: PublicacionMascota? = nil
    
    private let opcionesEstado = ["Todos", "Activos", "Guardados", "Resueltos"]
    
    private var conteosPorCategoria: [CategoriaPublicacion: Int] {
        Dictionary(
            uniqueKeysWithValues: CategoriaPublicacion.allCases.map { cat in
                (cat, publicaciones.filter { $0.categoria == cat }.count)
            }
        )
    }
    
    private var publicacionesCategoria: [PublicacionMascota] {
        publicaciones.filter { $0.categoria == categoriaSeleccionada }
    }
    
    private var publicacionesFiltradas: [PublicacionMascota] {
        let query = textoBusqueda.trimmingCharacters(in: .whitespacesAndNewlines)
        return publicacionesCategoria.filter { item in
            let coincideEstado: Bool
            switch filtroEstado {
            case "Activos":
                coincideEstado = !item.resuelto
            case "Guardados":
                coincideEstado = item.esFavorito
            case "Resueltos":
                coincideEstado = item.resuelto
            default:
                coincideEstado = true
            }
            
            let coincideTexto = query.isEmpty ||
                item.titulo.localizedCaseInsensitiveContains(query) ||
                item.nombreMascota.localizedCaseInsensitiveContains(query) ||
                item.especie.localizedCaseInsensitiveContains(query) ||
                item.zona.localizedCaseInsensitiveContains(query) ||
                item.descripcion.localizedCaseInsensitiveContains(query)
            
            return coincideEstado && coincideTexto
        }
    }
    
    private var totalConGPS: Int {
        publicaciones.filter { $0.tieneCoordenadasValidas }.count
    }
    
    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    headerSuperior
                    
                    if let errorGPS = locationManager.mensajeError, !errorGPS.isEmpty {
                        avisoGPSBanner(errorGPS)
                    }
                    
                    bentoPulseGrid
                    
                    barraBusquedaNeumorfica
                    
                    CategoryBentoPicker(
                        selection: $categoriaSeleccionada,
                        counts: conteosPorCategoria
                    )
                    
                    TactileChipSelector(
                        options: opcionesEstado,
                        selection: $filtroEstado,
                        accent: PetTheme.accent(for: categoriaSeleccionada),
                        iconForOption: { iconoParaEstado($0) }
                    )
                    
                    contenidoFeed
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 108)
            }
            
            if let item = publicacionAEliminar {
                GlassConfirmationDialog(
                    titulo: "¿Eliminar publicación?",
                    mensaje: "Se borrará la ficha de \(item.nombreMascota) de forma permanente.",
                    tituloConfirmar: "Eliminar",
                    onCancelar: {
                        withAnimation(.easeOut(duration: 0.2)) {
                            publicacionAEliminar = nil
                        }
                    },
                    onConfirmar: {
                        eliminarPublicacion(item)
                    }
                )
                .zIndex(40)
            }
        }
    }
    
    // MARK: - Cabecera Custom (sin NavigationBar nativa)
    private var headerSuperior: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("ComunidadPet")
                    .font(.system(size: 29, weight: .heavy, design: .rounded))
                    .foregroundStyle(PetTheme.primaryText(scheme))
                
                HStack(spacing: 6) {
                    Circle()
                        .fill(locationManager.ultimaUbicacion != nil ? PetTheme.success : PetTheme.warning)
                        .frame(width: 7, height: 7)
                    Text(locationManager.ultimaZonaDetectada ?? "Red vecinal de mascotas")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(PetTheme.secondaryText(scheme))
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            Button {
                locationManager.solicitarUbicacion()
                onMostrarToast("Actualizando ubicación GPS...")
            } label: {
                HStack(spacing: 6) {
                    if locationManager.estaBuscandoUbicacion {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: locationManager.ultimaUbicacion != nil ? "location.fill" : "location.slash")
                            .font(.system(size: 14, weight: .bold))
                    }
                    Text(locationManager.ultimaUbicacion != nil ? "GPS" : "Activar")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                }
                .foregroundStyle(locationManager.permisoDenegado ? PetTheme.warning : PetTheme.brandAccent)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .bentoCard(cornerRadius: 16, padding: 0)
            }
            .buttonStyle(TactileButtonStyle())
            .accessibilityLabel("Actualizar ubicación GPS")
        }
    }
    
    private func avisoGPSBanner(_ mensaje: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "location.slash.circle.fill")
                .font(.system(size: 18))
                .foregroundStyle(PetTheme.warning)
            Text(mensaje)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(PetTheme.primaryText(scheme))
                .lineLimit(2)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .glassCard(cornerRadius: 16)
    }
    
    // MARK: - Bento Pulse Grid Superior
    private var bentoPulseGrid: some View {
        let activos = publicacionesCategoria.filter { !$0.resuelto }.count
        let resueltos = publicacionesCategoria.filter { $0.resuelto }.count
        let accent = PetTheme.accent(for: categoriaSeleccionada)
        
        return HStack(spacing: 12) {
            // Celda Bento Izquierda: Pulso de la categoría activa
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: categoriaSeleccionada.icono)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(accent)
                    Text(categoriaSeleccionada.rawValue)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(PetTheme.primaryText(scheme))
                }
                
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(activos)")
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundStyle(PetTheme.primaryText(scheme))
                        Text("Activos")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(PetTheme.secondaryText(scheme))
                    }
                    
                    Rectangle()
                        .fill(PetTheme.secondaryText(scheme).opacity(0.2))
                        .frame(width: 1, height: 28)
                    
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(resueltos)")
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundStyle(PetTheme.success)
                        Text(categoriaSeleccionada.etiquetaResuelto + "s")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(PetTheme.secondaryText(scheme))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .bentoCard(cornerRadius: 22, padding: 14, tint: accent)
            
            // Celda Bento Derecha: Acceso directo al Mapa Vecinal
            Button {
                onAbrirMapa()
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        ZStack {
                            Circle()
                                .fill(PetTheme.brandAccent.opacity(0.16))
                                .frame(width: 30, height: 30)
                            Image(systemName: "map.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(PetTheme.brandAccent)
                        }
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(PetTheme.secondaryText(scheme))
                    }
                    
                    Text("\(totalConGPS) en mapa")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(PetTheme.primaryText(scheme))
                    
                    Text("Ver cerca de ti")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(PetTheme.secondaryText(scheme))
                }
                .frame(width: 128, alignment: .leading)
                .bentoCard(cornerRadius: 22, padding: 14)
            }
            .buttonStyle(TactileButtonStyle())
        }
    }
    
    // MARK: - Barra de Búsqueda Neumórfica Hundida
    private var barraBusquedaNeumorfica: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(PetTheme.secondaryText(scheme))
            
            TextField("Buscar mascota, especie o zona...", text: $textoBusqueda)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(PetTheme.primaryText(scheme))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            
            if !textoBusqueda.isEmpty {
                Button {
                    withAnimation(.easeOut(duration: 0.15)) {
                        textoBusqueda = ""
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(PetTheme.secondaryText(scheme))
                }
                .buttonStyle(TactileButtonStyle())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .neumorphicInset(cornerRadius: 16)
    }
    
    // MARK: - Feed Bento (Destacada + Cuadrícula 2 Columnas)
    @ViewBuilder
    private var contenidoFeed: some View {
        if publicaciones.isEmpty {
            estadoVacioGlobal
        } else if publicacionesFiltradas.isEmpty {
            estadoVacioFiltro
        } else {
            let destacada = publicacionesFiltradas[0]
            let resto = Array(publicacionesFiltradas.dropFirst())
            
            VStack(spacing: 14) {
                NavigationLink(value: destacada) {
                    BentoHeroCard(
                        publicacion: destacada,
                        distancia: locationManager.distanciaTexto(haciaLatitud: destacada.latitud, longitud: destacada.longitud),
                        onToggleFavorito: { alternarFavorito(destacada) },
                        onToggleResuelto: { alternarResuelto(destacada) },
                        onSolicitarEliminar: {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                publicacionAEliminar = destacada
                            }
                        }
                    )
                }
                .buttonStyle(TactileButtonStyle(scale: 0.985))
                
                if !resto.isEmpty {
                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12)
                        ],
                        spacing: 12
                    ) {
                        ForEach(resto) { item in
                            NavigationLink(value: item) {
                                BentoCompactCard(
                                    publicacion: item,
                                    distancia: locationManager.distanciaTexto(haciaLatitud: item.latitud, longitud: item.longitud),
                                    onToggleFavorito: { alternarFavorito(item) },
                                    onToggleResuelto: { alternarResuelto(item) },
                                    onSolicitarEliminar: {
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                            publicacionAEliminar = item
                                        }
                                    }
                                )
                            }
                            .buttonStyle(TactileButtonStyle(scale: 0.97))
                        }
                    }
                }
            }
        }
    }
    
    private var estadoVacioGlobal: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(PetTheme.brandAccent.opacity(0.14))
                    .frame(width: 66, height: 66)
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(PetTheme.brandAccent)
            }
            
            VStack(spacing: 6) {
                Text("Tu comunidad aún está tranquila")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(PetTheme.primaryText(scheme))
                    .multilineTextAlignment(.center)
                Text("Publica una mascota extraviada, en adopción o un paseo, o carga datos de ejemplo para probar la experiencia.")
                    .font(.system(size: 13))
                    .foregroundStyle(PetTheme.secondaryText(scheme))
                    .multilineTextAlignment(.center)
            }
            
            VStack(spacing: 10) {
                Button {
                    onAbrirFormulario()
                } label: {
                    Label("Crear primera publicación", systemImage: "plus.circle.fill")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(PetTheme.brandAccent))
                }
                .buttonStyle(TactileButtonStyle())
                
                Button {
                    cargarEjemplosDemo()
                } label: {
                    Label("Cargar mascotas de ejemplo", systemImage: "sparkles")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(PetTheme.primaryText(scheme))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .neumorphicInset(cornerRadius: 16)
                }
                .buttonStyle(TactileButtonStyle())
            }
        }
        .bentoCard(cornerRadius: 26, padding: 22)
        .padding(.top, 6)
    }
    
    private var estadoVacioFiltro: some View {
        let accent = PetTheme.accent(for: categoriaSeleccionada)
        return VStack(spacing: 12) {
            Image(systemName: textoBusqueda.isEmpty ? categoriaSeleccionada.icono : "magnifyingglass")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(accent)
            
            Text(textoBusqueda.isEmpty
                 ? "Sin publicaciones en \(categoriaSeleccionada.rawValue) (\(filtroEstado))"
                 : "Sin coincidencias para \"\(textoBusqueda)\"")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(PetTheme.primaryText(scheme))
                .multilineTextAlignment(.center)
            
            Text("Prueba cambiando el filtro de estado, limpiando la búsqueda o creando un nuevo registro.")
                .font(.system(size: 13))
                .foregroundStyle(PetTheme.secondaryText(scheme))
                .multilineTextAlignment(.center)
            
            HStack(spacing: 10) {
                if !textoBusqueda.isEmpty || filtroEstado != "Todos" {
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            textoBusqueda = ""
                            filtroEstado = "Todos"
                        }
                    } label: {
                        Text("Limpiar filtros")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(PetTheme.primaryText(scheme))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .neumorphicInset(cornerRadius: 14)
                    }
                    .buttonStyle(TactileButtonStyle())
                }
                
                Button {
                    onAbrirFormulario()
                } label: {
                    Text("Nueva ficha")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(accent))
                }
                .buttonStyle(TactileButtonStyle())
            }
        }
        .frame(maxWidth: .infinity)
        .bentoCard(cornerRadius: 24, padding: 20)
        .padding(.top, 6)
    }
    
    // MARK: - Acciones
    private func iconoParaEstado(_ estado: String) -> String {
        switch estado {
        case "Activos": return "bolt.fill"
        case "Guardados": return "bookmark.fill"
        case "Resueltos": return "checkmark.seal.fill"
        default: return "square.grid.2x2.fill"
        }
    }
    
    private func alternarFavorito(_ item: PublicacionMascota) {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
            item.esFavorito.toggle()
        }
        onMostrarToast(item.esFavorito ? "Guardado en favoritos" : "Quitado de favoritos")
    }
    
    private func alternarResuelto(_ item: PublicacionMascota) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
            item.resuelto.toggle()
        }
        if item.resuelto {
            audioManager.reproducirConfirmacion()
            onMostrarToast("Marcado como \(item.categoria.etiquetaResuelto.lowercased())")
        } else {
            onMostrarToast("Publicación reabierta")
        }
    }
    
    private func eliminarPublicacion(_ item: PublicacionMascota) {
        withAnimation(.easeOut(duration: 0.25)) {
            modelContext.delete(item)
            publicacionAEliminar = nil
        }
        onMostrarToast("Publicación eliminada")
    }
    
    private func cargarEjemplosDemo() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            for ejemplo in PublicacionMascota.ejemplosDemo() {
                modelContext.insert(ejemplo)
            }
        }
        audioManager.reproducirConfirmacion()
        onMostrarToast("4 mascotas de ejemplo agregadas")
    }
}

// MARK: - Tarjeta Hero Destacada (Ancho Completo)
struct BentoHeroCard: View {
    @Environment(\.colorScheme) private var scheme
    let publicacion: PublicacionMascota
    let distancia: String
    var onToggleFavorito: () -> Void
    var onToggleResuelto: () -> Void
    var onSolicitarEliminar: () -> Void
    
    var body: some View {
        let accent = PetTheme.accent(for: publicacion.categoria)
        
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .top) {
                mediaBlock(accent: accent)
                    .frame(height: 184)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                
                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: publicacion.categoria.icono)
                            .font(.system(size: 11, weight: .bold))
                        Text(publicacion.categoria.rawValue)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(accent.opacity(0.92)))
                    
                    Spacer()
                    
                    Button {
                        onToggleFavorito()
                    } label: {
                        Image(systemName: publicacion.esFavorito ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(publicacion.esFavorito ? accent : PetTheme.primaryText(scheme))
                            .frame(width: 34, height: 34)
                            .glassCard(cornerRadius: 17)
                    }
                    .buttonStyle(TactileButtonStyle())
                }
                .padding(10)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .center, spacing: 8) {
                    Text(publicacion.titulo)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(PetTheme.primaryText(scheme))
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if publicacion.resuelto {
                        Text(publicacion.categoria.etiquetaResuelto.uppercased())
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .foregroundStyle(PetTheme.success)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(PetTheme.success.opacity(0.16)))
                    }
                }
                
                Text("\(publicacion.nombreMascota) • \(publicacion.especie)\(publicacion.zona.isEmpty ? "" : " • \(publicacion.zona)")")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(PetTheme.secondaryText(scheme))
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    Label(distancia, systemImage: "mappin.and.ellipse")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(PetTheme.brandAccent)
                    
                    Spacer()
                    
                    Button {
                        onToggleResuelto()
                    } label: {
                        Label(
                            publicacion.resuelto ? "Reabrir" : publicacion.categoria.etiquetaResuelto,
                            systemImage: publicacion.resuelto ? "arrow.uturn.backward" : "checkmark.circle.fill"
                        )
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(publicacion.resuelto ? PetTheme.warning : PetTheme.success)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill((publicacion.resuelto ? PetTheme.warning : PetTheme.success).opacity(0.14))
                        )
                    }
                    .buttonStyle(TactileButtonStyle())
                    
                    Button {
                        onSolicitarEliminar()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(PetTheme.danger)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(PetTheme.danger.opacity(0.12)))
                    }
                    .buttonStyle(TactileButtonStyle())
                }
                .padding(.top, 2)
            }
        }
        .opacity(publicacion.resuelto ? 0.78 : 1.0)
        .bentoCard(cornerRadius: 24, padding: 12)
    }
    
    @ViewBuilder
    private func mediaBlock(accent: Color) -> some View {
        if let data = publicacion.fotoData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                LinearGradient(
                    colors: [accent.opacity(0.24), PetTheme.brandAccent.opacity(0.16)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                VStack(spacing: 6) {
                    Image(systemName: "pawprint.fill")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundStyle(accent)
                    Text(publicacion.nombreMascota)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(PetTheme.primaryText(scheme))
                }
            }
        }
    }
}

// MARK: - Tarjeta Compacta Bento (2 Columnas)
struct BentoCompactCard: View {
    @Environment(\.colorScheme) private var scheme
    let publicacion: PublicacionMascota
    let distancia: String
    var onToggleFavorito: () -> Void
    var onToggleResuelto: () -> Void
    var onSolicitarEliminar: () -> Void
    
    var body: some View {
        let accent = PetTheme.accent(for: publicacion.categoria)
        
        VStack(alignment: .leading, spacing: 9) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let data = publicacion.fotoData, let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                    } else {
                        ZStack {
                            LinearGradient(
                                colors: [accent.opacity(0.22), PetTheme.insetSurface(scheme)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            Image(systemName: "pawprint.fill")
                                .font(.system(size: 26))
                                .foregroundStyle(accent)
                        }
                    }
                }
                .frame(height: 112)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                
                Button {
                    onToggleFavorito()
                } label: {
                    Image(systemName: publicacion.esFavorito ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(publicacion.esFavorito ? accent : PetTheme.primaryText(scheme))
                        .frame(width: 28, height: 28)
                        .glassCard(cornerRadius: 14)
                }
                .buttonStyle(TactileButtonStyle())
                .padding(7)
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text(publicacion.titulo)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(PetTheme.primaryText(scheme))
                    .lineLimit(1)
                
                Text("\(publicacion.nombreMascota) • \(publicacion.especie)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(PetTheme.secondaryText(scheme))
                    .lineLimit(1)
                
                Label(distancia, systemImage: "mappin.and.ellipse")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(PetTheme.brandAccent)
                    .lineLimit(1)
            }
            
            HStack(spacing: 6) {
                Button {
                    onToggleResuelto()
                } label: {
                    Image(systemName: publicacion.resuelto ? "arrow.uturn.backward" : "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(publicacion.resuelto ? PetTheme.warning : PetTheme.success)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill((publicacion.resuelto ? PetTheme.warning : PetTheme.success).opacity(0.14))
                        )
                }
                .buttonStyle(TactileButtonStyle())
                
                Button {
                    onSolicitarEliminar()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(PetTheme.danger)
                        .frame(width: 30, height: 26)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(PetTheme.danger.opacity(0.12))
                        )
                }
                .buttonStyle(TactileButtonStyle())
            }
        }
        .opacity(publicacion.resuelto ? 0.72 : 1.0)
        .bentoCard(cornerRadius: 20, padding: 10)
    }
}
