import SwiftUI

struct DetallePublicacionView: View {
    @Bindable var publicacion: PublicacionMascota
    @ObservedObject var locationManager: LocationManager
    @StateObject private var audioManager = AudioManager()
    
    @State private var mostrarEdicion = false
    
    // Estados para Gestos de Zoom (Doble Tap) y Arrastre (Drag) (3.3)
    @State private var escalaZoom: CGFloat = 1.0
    @State private var desplazamiento: CGSize = .zero
    @State private var desplazamientoAcumulado: CGSize = .zero
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Fotografía interactiva con Gestos Tap y Drag
                ZStack(alignment: .bottomTrailing) {
                    if let data = publicacion.fotoData, let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .scaleEffect(escalaZoom)
                            .offset(desplazamiento)
                            .frame(maxWidth: .infinity, minHeight: 240, maxHeight: 300)
                            .background(Color.black.opacity(0.05))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            // GESTO 2: Doble Tap para alternar Zoom 2x
                            .onTapGesture(count: 2) {
                                withAnimation(.spring()) {
                                    if escalaZoom > 1.0 {
                                        escalaZoom = 1.0
                                        desplazamiento = .zero
                                        desplazamientoAcumulado = .zero
                                    } else {
                                        escalaZoom = 2.0
                                    }
                                }
                            }
                            // GESTO 3: Drag (arrastre) para inspeccionar la foto ampliada
                            .gesture(
                                DragGesture()
                                    .onChanged { valor in
                                        if escalaZoom > 1.0 {
                                            desplazamiento = CGSize(
                                                width: desplazamientoAcumulado.width + valor.translation.width,
                                                height: desplazamientoAcumulado.height + valor.translation.height
                                            )
                                        }
                                    }
                                    .onEnded { _ in
                                        desplazamientoAcumulado = desplazamiento
                                    }
                            )
                    } else {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.secondary.opacity(0.15))
                            .frame(height: 200)
                            .overlay {
                                VStack {
                                    Image(systemName: "photo")
                                        .font(.largeTitle)
                                    Text("Sin fotografía adjunta")
                                        .font(.caption)
                                }
                                .foregroundStyle(.secondary)
                            }
                    }
                    
                    if publicacion.fotoData != nil {
                        Text("Doble toque para zoom • Arrastra para mover")
                            .font(.caption2)
                            .padding(6)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                            .padding(8)
                    }
                }
                
                // Encabezado y categoría
                HStack {
                    Label(publicacion.categoria.rawValue, systemImage: publicacion.categoria.icono)
                        .font(.subheadline.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.blue.opacity(0.15))
                        .foregroundStyle(.blue)
                        .clipShape(Capsule())
                    
                    Spacer()
                    
                    Text(publicacion.fechaPublicacion.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Text(publicacion.titulo)
                    .font(.title2.bold())
                
                Text("Mascota: \(publicacion.nombreMascota) (\(publicacion.especie))")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                
                Divider()
                
                // Descripción
                Text("Detalles")
                    .font(.headline)
                Text(publicacion.descripcion.isEmpty ? "Sin descripción adicional." : publicacion.descripcion)
                    .font(.body)
                
                // Botón Multimedia de Audio (3.4)
                Button {
                    audioManager.reproducirSonido(nombre: publicacion.sonidoAsociado)
                } label: {
                    HStack {
                        Image(systemName: "speaker.wave.3.fill")
                        Text("Reproducir sonido asociado (\(publicacion.sonidoAsociado.capitalized))")
                            .bold()
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.indigo)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                
                // Tarjeta de Ubicación GPS y Contacto
                VStack(alignment: .leading, spacing: 8) {
                    Label(
                        locationManager.distanciaTexto(haciaLatitud: publicacion.latitud, longitud: publicacion.longitud),
                        systemImage: "location.circle.fill"
                    )
                    .font(.subheadline.bold())
                    
                    Text(String(format: "Coordenadas: %.5f, %.5f", publicacion.latitud, publicacion.longitud))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Label("Contacto: \(publicacion.telefonoContacto)", systemImage: "phone.fill")
                        .font(.subheadline)
                        .padding(.top, 4)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding()
        }
        .navigationTitle("Ficha de Mascota")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Editar") {
                    mostrarEdicion = true
                }
            }
        }
        .sheet(isPresented: $mostrarEdicion) {
            FormularioPublicacionView(locationManager: locationManager, publicacionAEditar: publicacion)
        }
    }
}