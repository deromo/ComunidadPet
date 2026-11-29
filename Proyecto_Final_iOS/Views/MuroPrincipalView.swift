import SwiftUI
import SwiftData

struct MuroPrincipalView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PublicacionMascota.fechaPublicacion, order: .reverse)
    private var publicaciones: [PublicacionMascota]
    
    @StateObject private var locationManager = LocationManager()
    @StateObject private var audioManager = AudioManager()
    
    @State private var categoriaSeleccionada: CategoriaPublicacion = .extraviado
    @State private var textoBusqueda = ""
    @State private var mostrarFormulario = false
    
    // Filtra por la sección elegida y por el texto de búsqueda
    private var publicacionesFiltradas: [PublicacionMascota] {
        publicaciones.filter { item in
            let coincideCategoria = item.categoria == categoriaSeleccionada
            let coincideTexto = textoBusqueda.isEmpty ||
                item.titulo.localizedCaseInsensitiveContains(textoBusqueda) ||
                item.nombreMascota.localizedCaseInsensitiveContains(textoBusqueda) ||
                item.descripcion.localizedCaseInsensitiveContains(textoBusqueda)
            return coincideCategoria && coincideTexto
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Selector de secciones (Extraviados / Adopción / Paseos)
                Picker("Categoría", selection: $categoriaSeleccionada) {
                    ForEach(CategoriaPublicacion.allCases, id: \.self) { cat in
                        Label(cat.rawValue, systemImage: cat.icono)
                            .tag(cat)
                    }
                }
                .pickerStyle(.segmented)
                .padding()
                
                // Lista de publicaciones
                if publicacionesFiltradas.isEmpty {
                    ContentUnavailableView(
                        "Sin publicaciones en \(categoriaSeleccionada.rawValue)",
                        systemImage: categoriaSeleccionada.icono,
                        description: Text("Toca el botón + arriba a la derecha para crear una nueva publicación.")
                    )
                } else {
                    List {
                        ForEach(publicacionesFiltradas) { item in
                            NavigationLink(destination: DetallePublicacionView(publicacion: item, locationManager: locationManager)) {
                                TarjetaPublicacionRow(
                                    publicacion: item,
                                    distancia: locationManager.distanciaTexto(haciaLatitud: item.latitud, longitud: item.longitud)
                                )
                            }
                            // GESTO 1: Swipe para eliminar o marcar como resuelto (3.3)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    eliminarPublicacion(item)
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button {
                                    alternarEstadoResuelto(item)
                                } label: {
                                    Label(
                                        item.resuelto ? "Reabrir" : "Resuelto",
                                        systemImage: item.resuelto ? "arrow.uturn.backward" : "checkmark.circle.fill"
                                    )
                                }
                                .tint(item.resuelto ? .orange : .green)
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("ComunidadPet")
            .searchable(text: $textoBusqueda, prompt: "Buscar mascota o zona...")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        locationManager.solicitarUbicacion()
                    } label: {
                        Image(systemName: locationManager.ultimaUbicacion != nil ? "location.fill" : "location")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        mostrarFormulario = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $mostrarFormulario) {
                FormularioPublicacionView(locationManager: locationManager)
            }
            .onAppear {
                locationManager.solicitarUbicacion()
            }
        }
    }
    
    private func eliminarPublicacion(_ item: PublicacionMascota) {
        modelContext.delete(item)
    }
    
    private func alternarEstadoResuelto(_ item: PublicacionMascota) {
        item.resuelto.toggle()
        if item.resuelto {
            audioManager.reproducirConfirmacion()
        }
    }
}

// Subvista limpia para cada fila de la lista
struct TarjetaPublicacionRow: View {
    let publicacion: PublicacionMascota
    let distancia: String
    
    var body: some View {
        HStack(spacing: 12) {
            if let data = publicacion.fotoData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 68, height: 68)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.secondary.opacity(0.15))
                    .frame(width: 68, height: 68)
                    .overlay {
                        Image(systemName: "pawprint.fill")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(publicacion.titulo)
                        .font(.headline)
                        .lineLimit(1)
                    if publicacion.resuelto {
                        Text("RESUELTO")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.2))
                            .foregroundStyle(.green)
                            .clipShape(Capsule())
                    }
                }
                
                Text("\(publicacion.nombreMascota) • \(publicacion.especie)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Label(distancia, systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.blue)
            }
        }
        .padding(.vertical, 4)
        .opacity(publicacion.resuelto ? 0.65 : 1.0)
    }
}