import SwiftUI
import SwiftData
import MapKit
import UIKit

struct DetallePublicacionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var scheme
    
    @Bindable var publicacion: PublicacionMascota
    @ObservedObject var locationManager: LocationManager
    @ObservedObject var audioManager: AudioManager
    var onMostrarToast: (String) -> Void
    
    @State private var mostrarEdicion = false
    @State private var mostrarConfirmacionEliminar = false
    
    // Gestos de zoom (Doble toque / Pellizco) y arrastre limitado cuando hay zoom
    @State private var escalaZoom: CGFloat = 1.0
    @State private var escalaBase: CGFloat = 1.0
    @State private var desplazamiento: CGSize = .zero
    @State private var desplazamientoAcumulado: CGSize = .zero
    
    var body: some View {
        let accent = PetTheme.accent(for: publicacion.categoria)
        
        ZStack {
            AmbientMeshBackground()
            
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    heroFotografia(accent: accent)
                    
                    tarjetaIdentidadYEstado(accent: accent)
                    
                    // Fila Bento de 2 columnas: Audio Interactivo + Ficha Rápida
                    HStack(alignment: .top, spacing: 12) {
                        tarjetaAudioInteractivo(accent: accent)
                        tarjetaFichaRapida(accent: accent)
                    }
                    
                    tarjetaDescripcion
                    
                    tarjetaUbicacionYMapa(accent: accent)
                    
                    tarjetaContactoRapido(accent: accent)
                    
                    botonEliminarSeguro
                }
                .padding(.horizontal, 16)
                .padding(.top, 70)
                .padding(.bottom, 32)
            }
            
            // Barra superior flotante Glassmórfica
            VStack {
                barraSuperiorGlass(accent: accent)
                Spacer()
            }
            
            if mostrarConfirmacionEliminar {
                GlassConfirmationDialog(
                    titulo: "¿Eliminar esta ficha?",
                    mensaje: "Se eliminará la publicación de \(publicacion.nombreMascota) de este dispositivo.",
                    tituloConfirmar: "Eliminar",
                    onCancelar: {
                        withAnimation(.easeOut(duration: 0.2)) {
                            mostrarConfirmacionEliminar = false
                        }
                    },
                    onConfirmar: {
                        modelContext.delete(publicacion)
                        mostrarConfirmacionEliminar = false
                        onMostrarToast("Publicación eliminada")
                        dismiss()
                    }
                )
                .zIndex(50)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $mostrarEdicion) {
            FormularioPublicacionView(
                locationManager: locationManager,
                audioManager: audioManager,
                publicacionAEditar: publicacion,
                onGuardarExito: { msg in
                    onMostrarToast(msg)
                }
            )
            .presentationCornerRadius(32)
            .presentationDragIndicator(.visible)
        }
    }
    
    // MARK: - Barra Superior Glassmórfica
    private func barraSuperiorGlass(accent: Color) -> some View {
        HStack(spacing: 10) {
            Button {
                audioManager.detener()
                dismiss()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold))
                    Text("Muro")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                }
                .foregroundStyle(PetTheme.primaryText(scheme))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .glassCard(cornerRadius: 20)
            }
            .buttonStyle(TactileButtonStyle())
            
            Spacer()
            
            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                    publicacion.esFavorito.toggle()
                }
                onMostrarToast(publicacion.esFavorito ? "Guardado en favoritos" : "Quitado de favoritos")
            } label: {
                Image(systemName: publicacion.esFavorito ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(publicacion.esFavorito ? accent : PetTheme.primaryText(scheme))
                    .frame(width: 38, height: 38)
                    .glassCard(cornerRadius: 19)
            }
            .buttonStyle(TactileButtonStyle())
            
            ShareLink(item: publicacion.textoParaCompartir) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(PetTheme.primaryText(scheme))
                    .frame(width: 38, height: 38)
                    .glassCard(cornerRadius: 19)
            }
            .buttonStyle(TactileButtonStyle())
            
            Button {
                mostrarEdicion = true
            } label: {
                Text("Editar")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(PetTheme.brandAccent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .glassCard(cornerRadius: 20)
            }
            .buttonStyle(TactileButtonStyle())
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
    
    // MARK: - Hero Fotografía con Zoom y Arrastre Seguro
    private func heroFotografia(accent: Color) -> some View {
        ZStack(alignment: .bottom) {
            if let data = publicacion.fotoData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(escalaZoom)
                    .offset(desplazamiento)
                    .frame(maxWidth: .infinity, minHeight: 245, maxHeight: 310)
                    .background(PetTheme.insetSurface(scheme))
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .onTapGesture(count: 2) {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                            if escalaZoom > 1.05 {
                                resetearZoom()
                            } else {
                                escalaZoom = 2.0
                                escalaBase = 2.0
                            }
                        }
                    }
                    .gesture(
                        MagnificationGesture()
                            .onChanged { value in
                                escalaZoom = min(max(escalaBase * value, 1.0), 3.0)
                            }
                            .onEnded { _ in
                                escalaBase = escalaZoom
                                if escalaZoom <= 1.05 {
                                    withAnimation(.spring()) {
                                        resetearZoom()
                                    }
                                }
                            }
                    )
                    // Solo captura DragGesture cuando hay zoom para no bloquear el ScrollView vertical
                    .simultaneousGesture(
                        DragGesture()
                            .onChanged { valor in
                                guard escalaZoom > 1.05 else { return }
                                let maxX = 140 * (escalaZoom - 1.0)
                                let maxY = 120 * (escalaZoom - 1.0)
                                let x = min(max(desplazamientoAcumulado.width + valor.translation.width, -maxX), maxX)
                                let y = min(max(desplazamientoAcumulado.height + valor.translation.height, -maxY), maxY)
                                desplazamiento = CGSize(width: x, height: y)
                            }
                            .onEnded { _ in
                                guard escalaZoom > 1.05 else { return }
                                desplazamientoAcumulado = desplazamiento
                            },
                        including: escalaZoom > 1.05 ? .all : .none
                    )
                
                HStack {
                    Label(
                        escalaZoom > 1.05 ? "Zoom \(String(format: "%.1fx", escalaZoom)) • Arrastra" : "Doble toque para zoom",
                        systemImage: escalaZoom > 1.05 ? "hand.draw.fill" : "plus.magnifyingglass"
                    )
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(PetTheme.primaryText(scheme))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .glassCard(cornerRadius: 999)
                    
                    Spacer()
                    
                    if escalaZoom > 1.05 {
                        Button("Restablecer") {
                            withAnimation(.spring()) {
                                resetearZoom()
                            }
                        }
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(accent))
                    }
                }
                .padding(10)
            } else {
                ZStack {
                    LinearGradient(
                        colors: [accent.opacity(0.22), PetTheme.brandAccent.opacity(0.14)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    VStack(spacing: 8) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 36, weight: .semibold))
                            .foregroundStyle(accent)
                        Text("Sin fotografía adjunta")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(PetTheme.secondaryText(scheme))
                    }
                }
                .frame(height: 195)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
        }
        .bentoCard(cornerRadius: 26, padding: 8)
    }
    
    private func resetearZoom() {
        escalaZoom = 1.0
        escalaBase = 1.0
        desplazamiento = .zero
        desplazamientoAcumulado = .zero
    }
    
    // MARK: - Identidad y Estado
    private func tarjetaIdentidadYEstado(accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(publicacion.categoria.rawValue, systemImage: publicacion.categoria.icono)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(accent))
                
                Spacer()
                
                Text(publicacion.fechaPublicacion.formatted(date: .abbreviated, time: .shortened))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(PetTheme.secondaryText(scheme))
            }
            
            Text(publicacion.titulo)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(PetTheme.primaryText(scheme))
            
            HStack(spacing: 8) {
                Text("\(publicacion.nombreMascota) • \(publicacion.especie)")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(PetTheme.secondaryText(scheme))
                
                Spacer()
                
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.76)) {
                        publicacion.resuelto.toggle()
                    }
                    if publicacion.resuelto {
                        audioManager.reproducirConfirmacion()
                        onMostrarToast("Marcado como \(publicacion.categoria.etiquetaResuelto.lowercased())")
                    } else {
                        onMostrarToast("Ficha reabierta")
                    }
                } label: {
                    Label(
                        publicacion.resuelto ? publicacion.categoria.etiquetaResuelto : "Marcar \(publicacion.categoria.etiquetaResuelto.lowercased())",
                        systemImage: publicacion.resuelto ? "checkmark.seal.fill" : "checkmark.circle"
                    )
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(publicacion.resuelto ? .white : PetTheme.success)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        Capsule().fill(publicacion.resuelto ? PetTheme.success : PetTheme.success.opacity(0.15))
                    )
                }
                .buttonStyle(TactileButtonStyle())
            }
        }
        .bentoCard(cornerRadius: 22, padding: 16)
    }
    
    // MARK: - Fila Bento: Audio Interactivo + Ficha Rápida
    private func tarjetaAudioInteractivo(accent: Color) -> some View {
        let sonandoEste = audioManager.estaReproduciendo && audioManager.sonidoActivo == publicacion.sonidoAsociado
        
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                ZStack {
                    Circle()
                        .fill(sonandoEste ? PetTheme.brandAccent : PetTheme.brandAccent.opacity(0.16))
                        .frame(width: 34, height: 34)
                    Image(systemName: sonandoEste ? "waveform" : "speaker.wave.3.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(sonandoEste ? .white : PetTheme.brandAccent)
                }
                Spacer()
                Text(sonandoEste ? "SONANDO" : "AUDIO")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundStyle(sonandoEste ? PetTheme.brandAccent : PetTheme.secondaryText(scheme))
            }
            
            Text(publicacion.sonidoAsociado.capitalized)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(PetTheme.primaryText(scheme))
            
            Button {
                if sonandoEste {
                    audioManager.detener()
                } else {
                    audioManager.reproducirSonido(nombre: publicacion.sonidoAsociado)
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: sonandoEste ? "stop.fill" : "play.fill")
                        .font(.system(size: 11, weight: .bold))
                    Text(sonandoEste ? "Detener" : "Reproducir")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(PetTheme.brandAccent)
                )
            }
            .buttonStyle(TactileButtonStyle())
            
            if let estadoAudio = audioManager.mensajeEstado, !estadoAudio.isEmpty {
                Text(estadoAudio)
                    .font(.system(size: 10))
                    .foregroundStyle(PetTheme.warning)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bentoCard(cornerRadius: 22, padding: 14)
    }
    
    private func tarjetaFichaRapida(accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("FICHA RÁPIDA")
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .foregroundStyle(PetTheme.secondaryText(scheme))
            
            datoFila(icono: "pawprint.fill", titulo: "Especie", valor: publicacion.especie, color: accent)
            datoFila(
                icono: "calendar",
                titulo: "Edad",
                valor: publicacion.edadAproximada.isEmpty ? "No especificada" : publicacion.edadAproximada,
                color: PetTheme.brandAccent
            )
            datoFila(
                icono: "mappin.circle.fill",
                titulo: "Zona",
                valor: publicacion.zona.isEmpty ? "Sin zona" : publicacion.zona,
                color: PetTheme.success
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bentoCard(cornerRadius: 22, padding: 14)
    }
    
    private func datoFila(icono: String, titulo: String, valor: String, color: Color) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icono)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 16)
            VStack(alignment: .leading, spacing: 0) {
                Text(titulo)
                    .font(.system(size: 10))
                    .foregroundStyle(PetTheme.secondaryText(scheme))
                Text(valor)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(PetTheme.primaryText(scheme))
                    .lineLimit(1)
            }
        }
    }
    
    // MARK: - Descripción
    private var tarjetaDescripcion: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Detalles")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(PetTheme.primaryText(scheme))
            
            Text(publicacion.descripcion.isEmpty ? "Sin descripción adicional." : publicacion.descripcion)
                .font(.system(size: 14))
                .foregroundStyle(publicacion.descripcion.isEmpty ? PetTheme.secondaryText(scheme) : PetTheme.primaryText(scheme))
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bentoCard(cornerRadius: 22, padding: 16)
    }
    
    // MARK: - Ubicación y Mini-Mapa
    private func tarjetaUbicacionYMapa(accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(
                    locationManager.distanciaTexto(haciaLatitud: publicacion.latitud, longitud: publicacion.longitud),
                    systemImage: "location.circle.fill"
                )
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(PetTheme.primaryText(scheme))
                
                Spacer()
                
                if publicacion.tieneCoordenadasValidas {
                    Button {
                        abrirEnMapas()
                    } label: {
                        Label("Cómo llegar", systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(PetTheme.brandAccent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(PetTheme.brandAccent.opacity(0.14)))
                    }
                    .buttonStyle(TactileButtonStyle())
                }
            }
            
            if publicacion.tieneCoordenadasValidas {
                let coord = CLLocationCoordinate2D(latitude: publicacion.latitud, longitude: publicacion.longitud)
                Map(initialPosition: .region(MKCoordinateRegion(center: coord, span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)))) {
                    Annotation(publicacion.nombreMascota, coordinate: coord) {
                        ZStack {
                            Circle()
                                .fill(accent)
                                .frame(width: 30, height: 30)
                                .overlay(Circle().stroke(Color.white, lineWidth: 2))
                            Image(systemName: publicacion.categoria.icono)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .allowsHitTesting(false)
                .frame(height: 140)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                
                Text(String(format: "Coordenadas: %.5f, %.5f", publicacion.latitud, publicacion.longitud))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(PetTheme.secondaryText(scheme))
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "mappin.slash")
                        .font(.system(size: 16))
                        .foregroundStyle(PetTheme.secondaryText(scheme))
                    Text("Esta publicación no tiene coordenadas GPS guardadas.")
                        .font(.system(size: 12))
                        .foregroundStyle(PetTheme.secondaryText(scheme))
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .neumorphicInset(cornerRadius: 14)
            }
        }
        .bentoCard(cornerRadius: 22, padding: 16)
    }
    
    // MARK: - Contacto Rápido (Llamar, SMS, Copiar)
    private func tarjetaContactoRapido(accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Contacto directo")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(PetTheme.secondaryText(scheme))
                    Text(publicacion.telefonoFormateado)
                        .font(.system(size: 19, weight: .heavy, design: .rounded))
                        .foregroundStyle(PetTheme.primaryText(scheme))
                }
                Spacer()
            }
            
            HStack(spacing: 10) {
                Button {
                    if let url = URL(string: "tel://\(publicacion.telefonoContacto)") {
                        openURL(url)
                    }
                } label: {
                    Label("Llamar", systemImage: "phone.fill")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PetTheme.success))
                }
                .buttonStyle(TactileButtonStyle())
                
                Button {
                    if let url = URL(string: "sms:\(publicacion.telefonoContacto)") {
                        openURL(url)
                    }
                } label: {
                    Label("Mensaje", systemImage: "message.fill")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(accent))
                }
                .buttonStyle(TactileButtonStyle())
                
                Button {
                    UIPasteboard.general.string = publicacion.telefonoContacto
                    onMostrarToast("Teléfono copiado")
                } label: {
                    Image(systemName: "doc.on.doc.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(PetTheme.primaryText(scheme))
                        .frame(width: 44, height: 42)
                        .neumorphicInset(cornerRadius: 14)
                }
                .buttonStyle(TactileButtonStyle())
                .accessibilityLabel("Copiar teléfono")
            }
        }
        .bentoCard(cornerRadius: 22, padding: 16)
    }
    
    private var botonEliminarSeguro: some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                mostrarConfirmacionEliminar = true
            }
        } label: {
            Label("Eliminar publicación", systemImage: "trash")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(PetTheme.danger)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .bentoCard(cornerRadius: 18, padding: 0)
        }
        .buttonStyle(TactileButtonStyle())
    }
    
    private func abrirEnMapas() {
        let query = "http://maps.apple.com/?ll=\(publicacion.latitud),\(publicacion.longitud)&q=\(publicacion.nombreMascota.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Mascota")"
        if let url = URL(string: query) {
            openURL(url)
        }
    }
}
