import SwiftUI

enum PestanaPrincipal {
    case muro
    case mapa
}

struct MainTabContainerView: View {
    @Environment(\.colorScheme) private var scheme
    @StateObject private var locationManager = LocationManager()
    @StateObject private var audioManager = AudioManager()
    
    @State private var pestanaActiva: PestanaPrincipal = .muro
    @State private var mostrarFormulario = false
    @State private var toastMensaje: String?
    @State private var toastIcono: String = "checkmark.circle.fill"
    @State private var toastColor: Color = PetTheme.success
    @State private var toastToken = UUID()
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                AmbientMeshBackground()
                
                Group {
                    switch pestanaActiva {
                    case .muro:
                        MuroPrincipalView(
                            locationManager: locationManager,
                            audioManager: audioManager,
                            onAbrirFormulario: { mostrarFormulario = true },
                            onAbrirMapa: {
                                withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                                    pestanaActiva = .mapa
                                }
                            },
                            onMostrarToast: { mensaje in
                                mostrarToast(mensaje)
                            }
                        )
                    case .mapa:
                        MapaComunidadView(
                            locationManager: locationManager,
                            onAbrirFormulario: { mostrarFormulario = true }
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Dock flotante Glassmórfico + botón central Neumórfico táctil
                floatingGlassDock
                    .padding(.horizontal, 24)
                    .padding(.bottom, 10)
            }
            .overlay(alignment: .top) {
                if let toastMensaje {
                    GlassToastView(mensaje: toastMensaje, icono: toastIcono, colorIcono: toastColor)
                        .padding(.top, 12)
                        .padding(.horizontal, 20)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(50)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: PublicacionMascota.self) { publicacion in
                DetallePublicacionView(
                    publicacion: publicacion,
                    locationManager: locationManager,
                    audioManager: audioManager,
                    onMostrarToast: { mensaje in
                        mostrarToast(mensaje)
                    }
                )
            }
            .sheet(isPresented: $mostrarFormulario) {
                FormularioPublicacionView(
                    locationManager: locationManager,
                    audioManager: audioManager,
                    onGuardarExito: { mensaje in
                        mostrarToast(mensaje)
                    }
                )
                .presentationCornerRadius(32)
                .presentationDragIndicator(.visible)
            }
            .onAppear {
                locationManager.solicitarUbicacion()
            }
        }
    }
    
    private var floatingGlassDock: some View {
        HStack(spacing: 10) {
            dockTabButton(
                titulo: "Muro",
                icono: "square.grid.2x2.fill",
                tab: .muro
            )
            
            // Botón central táctil de creación rápida
            Button {
                mostrarFormulario = true
            } label: {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    PetTheme.brandAccent,
                                    Color(red: 0.22, green: 0.36, blue: 0.94)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 52, height: 52)
                        .shadow(color: PetTheme.brandAccent.opacity(0.45), radius: 10, x: 0, y: 5)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.42), lineWidth: 1.2)
                        )
                    
                    Image(systemName: "plus")
                        .font(.system(size: 21, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .buttonStyle(TactileButtonStyle(scale: 0.92))
            .accessibilityLabel("Crear nueva publicación")
            
            dockTabButton(
                titulo: "Mapa",
                icono: "map.fill",
                tab: .mapa
            )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .glassCard(cornerRadius: 32)
    }
    
    private func dockTabButton(titulo: String, icono: String, tab: PestanaPrincipal) -> some View {
        let activa = pestanaActiva == tab
        return Button {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.80)) {
                pestanaActiva = tab
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icono)
                    .font(.system(size: 15, weight: .semibold))
                Text(titulo)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
            }
            .foregroundStyle(activa ? PetTheme.brandAccent : PetTheme.secondaryText(scheme))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(activa ? PetTheme.brandAccent.opacity(scheme == .dark ? 0.20 : 0.14) : .clear)
            )
        }
        .buttonStyle(TactileButtonStyle())
        .sensoryFeedback(.selection, trigger: pestanaActiva)
    }
    
    private func mostrarToast(_ mensaje: String, icono: String = "checkmark.circle.fill", color: Color = PetTheme.success) {
        let token = UUID()
        toastToken = token
        toastIcono = icono
        toastColor = color
        withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
            toastMensaje = mensaje
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
            if toastToken == token {
                withAnimation(.easeOut(duration: 0.25)) {
                    toastMensaje = nil
                }
            }
        }
    }
}
