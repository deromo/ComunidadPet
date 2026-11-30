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
            VStack(alignment: .leading, spacing: 18) {
                ZStack(alignment: .bottomTrailing) {
                    if let data = publicacion.fotoData, let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .scaleEffect(escalaZoom)
                            .offset(desplazamiento)
                            .frame(maxWidth: .infinity, minHeight: 240, maxHeight: 300)
                            .background(ComunidadPetStyle.card)
                            .clipShape(RoundedRectangle(cornerRadius: 22))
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
                        RoundedRectangle(cornerRadius: 22)
                            .fill(ComunidadPetStyle.forest.opacity(0.08))
                            .frame(height: 200)
                            .overlay {
                                VStack {
                                    Image(systemName: "photo")
                                        .font(.system(size: 34, weight: .light))
                                    Text("Sin fotografía adjunta")
                                        .font(.subheadline)
                                }
                                .foregroundStyle(ComunidadPetStyle.forestText.opacity(0.65))
                            }
                    }
                    
                    if publicacion.fotoData != nil {
                        Text("Doble toque para zoom • Arrastra para mover")
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                            .padding(12)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 22))
                
                HStack(spacing: 8) {
                    Label(publicacion.categoria.rawValue, systemImage: publicacion.categoria.icono)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(ComunidadPetStyle.color(for: publicacion.categoria).opacity(0.14))
                        .foregroundStyle(ComunidadPetStyle.color(for: publicacion.categoria))
                        .clipShape(Capsule())
                    
                    if publicacion.resuelto {
                        Label("Resuelto", systemImage: "checkmark.circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(ComunidadPetStyle.forestText)
                    }

                    Spacer(minLength: 4)
                    
                    Text(publicacion.fechaPublicacion.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Text(publicacion.titulo)
                    .font(.title2.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                
                Label("\(publicacion.nombreMascota) · \(publicacion.especie)", systemImage: "pawprint.fill")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                
                VStack(alignment: .leading, spacing: 10) {
                    Text("Detalles")
                        .font(.headline)
                    Text(publicacion.descripcion.isEmpty ? "Sin descripción adicional." : publicacion.descripcion)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(ComunidadPetStyle.card, in: RoundedRectangle(cornerRadius: 18))
                
                Button {
                    audioManager.reproducirSonido(nombre: publicacion.sonidoAsociado)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "speaker.wave.3.fill")
                            .font(.title3)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Escuchar sonido")
                                .font(.headline)
                            Text(publicacion.sonidoAsociado.capitalized)
                                .font(.caption)
                                .opacity(0.85)
                        }
                        Spacer()
                        Image(systemName: "play.fill")
                            .font(.caption.weight(.bold))
                    }
                    .foregroundStyle(.white)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ComunidadPetStyle.forest, in: RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(.plain)
                
                VStack(alignment: .leading, spacing: 8) {
                    Label(
                        locationManager.distanciaTexto(haciaLatitud: publicacion.latitud, longitud: publicacion.longitud),
                        systemImage: "location.circle.fill"
                    )
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ComunidadPetStyle.forestText)
                    
                    Text(String(format: "Coordenadas: %.5f, %.5f", publicacion.latitud, publicacion.longitud))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Label("Contacto: \(publicacion.telefonoContacto)", systemImage: "phone.fill")
                        .font(.subheadline)
                        .padding(.top, 6)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ComunidadPetStyle.card, in: RoundedRectangle(cornerRadius: 18))
            }
            .padding(16)
        }
        .background(ComunidadPetStyle.canvas)
        .navigationTitle("Ficha de Mascota")
        .navigationBarTitleDisplayMode(.inline)
        .tint(ComunidadPetStyle.forestText)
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