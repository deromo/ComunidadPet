import SwiftUI
import SwiftData
import UIKit

enum ComunidadPetStyle {
    static let forest = Color(red: 0.20, green: 0.29, blue: 0.19)
    static let forestText = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.69, green: 0.79, blue: 0.63, alpha: 1)
            : UIColor(red: 0.20, green: 0.29, blue: 0.19, alpha: 1)
    })
    static let terracotta = Color(red: 0.67, green: 0.31, blue: 0.23)
    static let sage = Color(red: 0.31, green: 0.45, blue: 0.34)
    static let ochre = Color(red: 0.53, green: 0.40, blue: 0.22)
    static let canvas = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.12, green: 0.14, blue: 0.12, alpha: 1)
            : UIColor(red: 0.97, green: 0.96, blue: 0.92, alpha: 1)
    })
    static let card = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.18, green: 0.20, blue: 0.18, alpha: 1)
            : UIColor(red: 1.00, green: 0.99, blue: 0.96, alpha: 1)
    })

    static func color(for categoria: CategoriaPublicacion) -> Color {
        switch categoria {
        case .extraviado: return terracotta
        case .adopcion: return sage
        case .paseo: return ochre
        }
    }
}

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
            ZStack {
                ComunidadPetStyle.canvas.ignoresSafeArea()

                VStack(spacing: 0) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 9) {
                            ForEach(CategoriaPublicacion.allCases, id: \.self) { cat in
                                let seleccionada = categoriaSeleccionada == cat
                                Button {
                                    categoriaSeleccionada = cat
                                } label: {
                                    Label(cat.rawValue, systemImage: cat.icono)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(seleccionada ? .white : .primary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 10)
                                        .background(
                                            seleccionada
                                                ? ComunidadPetStyle.color(for: cat)
                                                : ComunidadPetStyle.color(for: cat).opacity(0.12),
                                            in: Capsule()
                                        )
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(cat.rawValue)
                                .accessibilityAddTraits(seleccionada ? .isSelected : [])
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 8)

                    if publicacionesFiltradas.isEmpty {
                        ContentUnavailableView(
                            "Sin publicaciones en \(categoriaSeleccionada.rawValue)",
                            systemImage: categoriaSeleccionada.icono,
                            description: Text("Toca el botón + arriba a la derecha para crear una nueva publicación.")
                        )
                        .padding(.horizontal, 16)
                    } else {
                        List {
                            ForEach(publicacionesFiltradas) { item in
                                NavigationLink(destination: DetallePublicacionView(publicacion: item, locationManager: locationManager)) {
                                    TarjetaPublicacionRow(
                                        publicacion: item,
                                        distancia: locationManager.distanciaTexto(haciaLatitud: item.latitud, longitud: item.longitud)
                                    )
                                }
                                .buttonStyle(.plain)
                                .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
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
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, 4)
                    }
                }
            }
            .navigationTitle("ComunidadPet")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $textoBusqueda, prompt: "Buscar mascota o zona...")
            .tint(ComunidadPetStyle.forestText)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        locationManager.solicitarUbicacion()
                    } label: {
                        Image(systemName: locationManager.ultimaUbicacion != nil ? "location.fill" : "location")
                            .font(.body.weight(.medium))
                            .foregroundStyle(ComunidadPetStyle.forestText)
                            .padding(8)
                            .background(ComunidadPetStyle.forest.opacity(0.10), in: Circle())
                    }
                    .accessibilityLabel("Actualizar ubicación")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        mostrarFormulario = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(11)
                            .background(ComunidadPetStyle.forest, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .accessibilityLabel("Nueva publicación")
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
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let data = publicacion.fotoData, let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Rectangle()
                            .fill(ComunidadPetStyle.forest.opacity(0.08))
                            .overlay {
                                Image(systemName: "pawprint.fill")
                                    .font(.system(size: 38, weight: .light))
                                    .foregroundStyle(ComunidadPetStyle.forest.opacity(0.55))
                            }
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 184)
                .clipped()

                Text(publicacion.categoria.rawValue.uppercased())
                    .font(.caption2.weight(.bold))
                    .tracking(0.4)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(ComunidadPetStyle.color(for: publicacion.categoria), in: Capsule())
                    .padding(12)

            }
            .overlay(alignment: .bottomLeading) {
                if publicacion.resuelto {
                    Label("Resuelto", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(ComunidadPetStyle.forest, in: Capsule())
                        .padding(12)
                }
            }

            VStack(alignment: .leading, spacing: 7) {
                Text(publicacion.nombreMascota)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text("\(publicacion.titulo) · \(publicacion.especie)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Label(distancia, systemImage: "mappin.and.ellipse")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(ComunidadPetStyle.forestText)

                if !publicacion.descripcion.isEmpty {
                    Text(publicacion.descripcion)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .padding(.top, 2)
                }
            }
            .padding(15)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ComunidadPetStyle.card, in: RoundedRectangle(cornerRadius: 22))
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
        }
        .opacity(publicacion.resuelto ? 0.65 : 1.0)
    }
}