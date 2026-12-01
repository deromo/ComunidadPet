import SwiftUI
import SwiftData
import MapKit

struct MapaComunidadView: View {
    @Environment(\.colorScheme) private var scheme
    @Query(sort: \PublicacionMascota.fechaPublicacion, order: .reverse)
    private var publicaciones: [PublicacionMascota]
    
    @ObservedObject var locationManager: LocationManager
    var onAbrirFormulario: () -> Void
    
    @State private var filtroCategoria: CategoriaPublicacion? = nil
    @State private var publicacionSeleccionada: PublicacionMascota? = nil
    @State private var cameraPosition: MapCameraPosition = .automatic
    
    private var publicacionesConGPS: [PublicacionMascota] {
        publicaciones.filter { item in
            guard item.tieneCoordenadasValidas else { return false }
            if let filtroCategoria {
                return item.categoria == filtroCategoria
            }
            return true
        }
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            Map(position: $cameraPosition) {
                UserAnnotation()
                
                ForEach(publicacionesConGPS) { item in
                    let isSelected = publicacionSeleccionada?.id == item.id
                    let accent = PetTheme.accent(for: item.categoria)
                    
                    Annotation(item.nombreMascota, coordinate: CLLocationCoordinate2D(latitude: item.latitud, longitude: item.longitud)) {
                        Button {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                                publicacionSeleccionada = item
                                cameraPosition = .region(
                                    MKCoordinateRegion(
                                        center: CLLocationCoordinate2D(latitude: item.latitud, longitude: item.longitud),
                                        span: MKCoordinateSpan(latitudeDelta: 0.025, longitudeDelta: 0.025)
                                    )
                                )
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(accent)
                                    .frame(width: isSelected ? 46 : 36, height: isSelected ? 46 : 36)
                                    .shadow(color: accent.opacity(0.45), radius: isSelected ? 10 : 6, x: 0, y: 4)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white, lineWidth: isSelected ? 3 : 2)
                                    )
                                
                                Image(systemName: item.categoria.icono)
                                    .font(.system(size: isSelected ? 18 : 14, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            .opacity(item.resuelto ? 0.65 : 1.0)
                        }
                        .buttonStyle(TactileButtonStyle(scale: 0.90))
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic))
            .ignoresSafeArea(edges: .bottom)
            .onTapGesture {
                withAnimation(.easeOut(duration: 0.2)) {
                    publicacionSeleccionada = nil
                }
            }
            
            // Cabecera flotante Glassmórfica con filtros de 1 toque
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Mapa vecinal")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(PetTheme.primaryText(scheme))
                        Text("\(publicacionesConGPS.count) ubicaciones activas")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(PetTheme.secondaryText(scheme))
                    }
                    
                    Spacer()
                    
                    Button {
                        centrarEnUsuario()
                    } label: {
                        Image(systemName: locationManager.estaBuscandoUbicacion ? "location.north.line.fill" : "location.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(PetTheme.brandAccent)
                            .frame(width: 38, height: 38)
                            .background(
                                Circle()
                                    .fill(PetTheme.brandAccent.opacity(0.14))
                            )
                    }
                    .buttonStyle(TactileButtonStyle())
                    .accessibilityLabel("Centrar mapa en mi ubicación")
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .glassCard(cornerRadius: 22)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filtroChip(titulo: "Todas", icono: "sparkles", categoria: nil, color: PetTheme.brandAccent)
                        ForEach(CategoriaPublicacion.allCases, id: \.self) { cat in
                            filtroChip(titulo: cat.rawValue, icono: cat.icono, categoria: cat, color: PetTheme.accent(for: cat))
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            
            // Tarjeta inferior flotante al tocar un pin, o estado vacío amigable
            VStack {
                Spacer()
                if let seleccionada = publicacionSeleccionada {
                    tarjetaPinSeleccionado(seleccionada)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 96)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if publicacionesConGPS.isEmpty {
                    VStack(spacing: 10) {
                        Text("Sin mascotas geolocalizadas")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(PetTheme.primaryText(scheme))
                        Text("Agrega coordenadas GPS desde el formulario para ver alertas y paseos en el mapa.")
                            .font(.system(size: 12))
                            .foregroundStyle(PetTheme.secondaryText(scheme))
                            .multilineTextAlignment(.center)
                        Button {
                            onAbrirFormulario()
                        } label: {
                            Label("Publicar con GPS", systemImage: "plus.circle.fill")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 9)
                                .background(Capsule().fill(PetTheme.brandAccent))
                        }
                        .buttonStyle(TactileButtonStyle())
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .glassCard(cornerRadius: 24)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 96)
                }
            }
        }
        .onAppear {
            centrarInicial()
        }
    }
    
    private func filtroChip(titulo: String, icono: String, categoria: CategoriaPublicacion?, color: Color) -> some View {
        let activo = filtroCategoria == categoria
        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                filtroCategoria = categoria
                if let sel = publicacionSeleccionada, let cat = categoria, sel.categoria != cat {
                    publicacionSeleccionada = nil
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icono)
                    .font(.system(size: 12, weight: .semibold))
                Text(titulo)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
            }
            .foregroundStyle(activo ? .white : PetTheme.primaryText(scheme))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Group {
                    if activo {
                        Capsule(style: .continuous).fill(color)
                    } else {
                        Capsule(style: .continuous).fill(.ultraThinMaterial)
                    }
                }
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(activo ? color : Color.white.opacity(scheme == .dark ? 0.18 : 0.65), lineWidth: 1)
            )
        }
        .buttonStyle(TactileButtonStyle())
    }
    
    private func tarjetaPinSeleccionado(_ item: PublicacionMascota) -> some View {
        let accent = PetTheme.accent(for: item.categoria)
        return VStack(spacing: 12) {
            HStack(spacing: 12) {
                if let data = item.fotoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(accent.opacity(0.16))
                            .frame(width: 64, height: 64)
                        Image(systemName: item.categoria.icono)
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(accent)
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(item.categoria.rawValue.uppercased())
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(accent)
                        if item.resuelto {
                            Text("• \(item.categoria.etiquetaResuelto.uppercased())")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(PetTheme.success)
                        }
                        Spacer()
                        Button {
                            withAnimation(.easeOut(duration: 0.2)) {
                                publicacionSeleccionada = nil
                            }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(PetTheme.secondaryText(scheme))
                        }
                    }
                    
                    Text(item.titulo)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(PetTheme.primaryText(scheme))
                        .lineLimit(1)
                    
                    Text("\(item.nombreMascota) • \(item.zona.isEmpty ? locationManager.distanciaTexto(haciaLatitud: item.latitud, longitud: item.longitud) : item.zona)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(PetTheme.secondaryText(scheme))
                        .lineLimit(1)
                }
            }
            
            HStack(spacing: 10) {
                Label(locationManager.distanciaTexto(haciaLatitud: item.latitud, longitud: item.longitud), systemImage: "mappin.and.ellipse")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(PetTheme.brandAccent)
                
                Spacer()
                
                NavigationLink(value: item) {
                    HStack(spacing: 6) {
                        Text("Ver ficha")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(accent))
                }
                .buttonStyle(TactileButtonStyle())
            }
        }
        .padding(14)
        .glassCard(cornerRadius: 24)
    }
    
    private func centrarInicial() {
        if let primero = publicacionesConGPS.first {
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: primero.latitud, longitude: primero.longitud),
                    span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                )
            )
        } else if let coord = locationManager.ultimaUbicacion {
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: coord,
                    span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
                )
            )
        }
    }
    
    private func centrarEnUsuario() {
        locationManager.solicitarUbicacion()
        if let coord = locationManager.ultimaUbicacion {
            withAnimation(.easeInOut) {
                cameraPosition = .region(
                    MKCoordinateRegion(
                        center: coord,
                        span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03)
                    )
                )
            }
        }
    }
}
