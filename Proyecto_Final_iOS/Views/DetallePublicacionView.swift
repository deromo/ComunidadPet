import SwiftUI
import SwiftData
import MapKit
import UIKit

struct DetallePublicacionView: View {
    let publicacion: PublicacionMascota

    @Environment(\.modelContext) private var contexto
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @EnvironmentObject private var ubicacion: LocationManager
    @EnvironmentObject private var audio: AudioManager
    @EnvironmentObject private var avisos: CentroAvisos
    @EnvironmentObject private var estado: EstadoApp

    @State private var editando = false
    @State private var confirmarEliminar = false
    @State private var verFoto = false
    @State private var agregandoNota = false
    @State private var nuevaNota = ""

    private var acciones: AccionesPublicacion {
        AccionesPublicacion(contexto: contexto, avisos: avisos)
    }

    private var sonido: TipoSonidoMascota {
        TipoSonidoMascota.desde(archivo: publicacion.sonidoAsociado)
    }

    private var sonando: Bool {
        audio.estaSonando(publicacion.sonidoAsociado)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                portada
                encabezado
                accionesRapidas
                ficha
                descripcion
                seguimiento
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Paleta.papel)
        .safeAreaInset(edge: .bottom) { barraContacto }
        .navigationTitle(publicacion.nombreMascota)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { barraSuperior }
        .sheet(isPresented: $editando) {
            FormularioPublicacionView(publicacionAEditar: publicacion)
        }
        .confirmationDialog(
            "¿Eliminar la publicación de \(publicacion.nombreMascota)?",
            isPresented: $confirmarEliminar,
            titleVisibility: .visible
        ) {
            Button("Eliminar publicación", role: .destructive) { eliminar() }
        } message: {
            Text("Podrás deshacerlo durante unos segundos.")
        }
        .fullScreenCover(isPresented: $verFoto) {
            if let imagen = CacheImagenes.imagen(de: publicacion, maxPixeles: 2400) {
                VisorFoto(imagen: imagen, presentado: $verFoto)
            } else {
                Color.black.ignoresSafeArea().onAppear { verFoto = false }
            }
        }
        .onChange(of: editando) { _, _ in
            estado.modalDetalleAbierto = editando || verFoto
        }
        .onChange(of: verFoto) { _, _ in
            estado.modalDetalleAbierto = editando || verFoto
        }
        .onDisappear {
            // Abrir el visor de fotos no debe cortar el sonido.
            if !verFoto { audio.detener() }
            if !verFoto && !editando { estado.modalDetalleAbierto = false }
        }
    }

    // MARK: - Portada

    @ViewBuilder
    private var portada: some View {
        let tieneFoto = publicacion.fotoData != nil
        let altoPortada: CGFloat = verticalSizeClass == .compact
            ? (tieneFoto ? 175 : 115)
            : (tieneFoto ? 250 : 150)
        Button {
            if tieneFoto { abrirVisor() }
        } label: {
            FotoMascota(publicacion: publicacion, alto: altoPortada, maxPixeles: 1400)
                .overlay(alignment: .topLeading) {
                    SelloEstampado(publicacion: publicacion)
                        .padding(14)
                }
                .overlay(alignment: .bottomTrailing) {
                    if tieneFoto {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(Paleta.tintaFija)
                            .frame(width: 32, height: 32)
                            .background(Paleta.hoja, in: Circle())
                            .overlay(Circle().strokeBorder(Paleta.tintaFija, lineWidth: 1.5))
                            .padding(12)
                    }
                }
                .caraBrutal(Paleta.hoja, radio: 18)
        }
        .buttonStyle(PresionBrutal(radio: 18, distancia: tieneFoto ? 4 : 0))
        .disabled(!tieneFoto)
        .padding(.trailing, 4)
        .accessibilityLabel(tieneFoto ? "Foto de \(publicacion.nombreMascota)" : "Sin foto")
        .accessibilityHint(tieneFoto ? "Abre la foto en pantalla completa" : "")
    }

    private func abrirVisor() {
        // El visor hace su propia animación de entrada; se quita la del sistema.
        var transaccion = Transaction()
        transaccion.disablesAnimations = true
        withTransaction(transaccion) { verFoto = true }
    }

    // MARK: - Encabezado

    private var encabezado: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(publicacion.nombreMascota)
                .font(.nombreFicha)
                .foregroundStyle(Paleta.tinta)
            Text(publicacion.titulo)
                .font(.body.weight(.medium))
                .foregroundStyle(Paleta.tintaSecundaria)
                .fixedSize(horizontal: false, vertical: true)

            if publicacion.resuelto {
                Label(publicacion.categoria.mensajeResuelto, systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Paleta.tintaFija)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .caraBrutal(Paleta.exito, radio: 12, borde: 1.5)
                    .padding(.top, 8)
                    .transition(.scale(scale: 0.9, anchor: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: publicacion.resuelto)
    }

    // MARK: - Acciones rápidas (como Reproducir sonido / Cómo llegar en Encontrar)

    private var accionesRapidas: some View {
        HStack(spacing: 10) {
            Mosaico(
                icono: sonando ? "speaker.wave.3.fill" : "speaker.wave.2.fill",
                titulo: sonando ? "Detener" : "Sonido",
                destacado: sonando,
                animado: sonando
            ) {
                audio.alternar(publicacion.sonidoAsociado)
            }
            .accessibilityLabel(sonando ? "Detener \(sonido.rawValue)" : "Reproducir \(sonido.rawValue)")

            if publicacion.tieneCoordenadasValidas {
                if verticalSizeClass == .compact {
                    Mosaico(icono: "photo.artframe", titulo: "Cartel") {
                        acciones.compartirCartel(publicacion)
                    }
                } else {
                    Mosaico(icono: "map.fill", titulo: "Ver en mapa") {
                        withAnimation(.snappy) { estado.detente = .minimo }
                    }
                }
                Mosaico(icono: "arrow.triangle.turn.up.right.diamond.fill", titulo: "Cómo llegar") {
                    abrirEnMapas()
                }
            } else {
                Button {
                    acciones.compartirCartel(publicacion)
                } label: {
                    MosaicoContenido(icono: "photo.artframe", titulo: "Cartel", destacado: false, animado: false)
                }
                .buttonStyle(PresionBrutal(radio: 14, distancia: 3))
            }
        }
        .padding(.trailing, 3)
    }

    // MARK: - Ficha

    private var ficha: some View {
        VStack(alignment: .leading, spacing: 0) {
            FilaPropiedad(icono: Especies.icono(publicacion.especie), etiqueta: "Mascota") {
                Text([publicacion.especie, publicacion.edadAproximada].filter { !$0.isEmpty }.joined(separator: " · "))
            }
            Divider().overlay(Paleta.tinta.opacity(0.12))

            FilaPropiedad(icono: "mappin.and.ellipse", etiqueta: publicacion.categoria.etiquetaZona) {
                if publicacion.zona.isEmpty {
                    Text("Sin especificar").foregroundStyle(Paleta.tintaTenue)
                } else {
                    Text(publicacion.zona)
                }
            }

            if publicacion.tieneCoordenadasValidas {
                Divider().overlay(Paleta.tinta.opacity(0.12))
                FilaPropiedad(icono: "location", etiqueta: "Distancia") {
                    if let distancia = ubicacion.textoDistancia(latitud: publicacion.latitud, longitud: publicacion.longitud) {
                        Text(distancia.capitalizedPrimera)
                    } else {
                        Text("Activa tu ubicación para verla").foregroundStyle(Paleta.tintaTenue)
                    }
                }
            }
            Divider().overlay(Paleta.tinta.opacity(0.12))

            FilaPropiedad(icono: "clock", etiqueta: "Publicado") {
                Text(publicacion.fechaPublicacion.formatted(.relative(presentation: .named)).capitalizedPrimera)
            }
            Divider().overlay(Paleta.tinta.opacity(0.12))

            FilaPropiedad(icono: "phone", etiqueta: "Contacto") {
                Menu {
                    Button { llamar() } label: { Label("Llamar", systemImage: "phone") }
                    Button { enviarWhatsApp() } label: { Label("WhatsApp", systemImage: "bubble.left.and.bubble.right") }
                    Button { enviarMensaje() } label: { Label("Enviar SMS", systemImage: "message") }
                    Button { acciones.copiarTelefono(publicacion) } label: { Label("Copiar", systemImage: "doc.on.doc") }
                } label: {
                    Text(publicacion.telefonoFormateado)
                        .monospacedDigit()
                        .underline()
                }
                .foregroundStyle(Paleta.tinta)
            }
            Divider().overlay(Paleta.tinta.opacity(0.12))

            FilaPropiedad(icono: "checkmark.circle", etiqueta: "Estado") {
                HStack(spacing: 10) {
                    Text(publicacion.resuelto ? publicacion.categoria.etiquetaResuelto : publicacion.categoria.etiquetaActivo)
                    Button(publicacion.resuelto ? "Reabrir" : publicacion.categoria.accionResolver) {
                        acciones.alternarResuelto(publicacion)
                    }
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Paleta.tinta)
                    .underline()
                    .buttonStyle(.plain)
                }
            }

            if let mensaje = audio.mensajeEstado {
                Text(mensaje)
                    .font(.footnote)
                    .foregroundStyle(Paleta.tintaSecundaria)
                    .padding(.bottom, 8)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .caraBrutal(Paleta.hoja, radio: 16)
    }

    // MARK: - Descripción

    private var descripcion: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Descripción")
                .font(.tituloSeccion)
                .foregroundStyle(Paleta.tinta)
            if publicacion.descripcion.isEmpty {
                Text("Sin descripción.")
                    .foregroundStyle(Paleta.tintaTenue)
            } else {
                Text(publicacion.descripcion)
                    .foregroundStyle(Paleta.tinta)
                    .lineSpacing(4)
                    .textSelection(.enabled)
            }
        }
        .font(.body)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Seguimiento y avistamientos

    private var sugerenciasNota: [String] {
        switch publicacion.categoria {
        case .extraviado: return ["Vista cerca de aquí", "Lleva placa visible", "Ya hay pistas"]
        case .adopcion: return ["Ya agendé visita", "Pregunté requisitos"]
        case .paseo: return ["Confirmado para ir", "Llevo correa extra"]
        }
    }

    private var seguimiento: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Seguimiento")
                    .font(.tituloSeccion)
                    .foregroundStyle(Paleta.tinta)
                Spacer()
                Button {
                    withAnimation(.snappy) { agregandoNota.toggle() }
                } label: {
                    Label(agregandoNota ? "Cerrar" : "Anotar", systemImage: agregandoNota ? "xmark" : "plus")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Paleta.tintaFija)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .caraBrutal(agregandoNota ? Paleta.relleno : Paleta.amarillo, radio: 10, borde: 1.5)
                }
                .buttonStyle(.plain)
            }

            if agregandoNota {
                VStack(alignment: .leading, spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(sugerenciasNota, id: \.self) { sugerencia in
                                Button(sugerencia) {
                                    guardarNota(sugerencia)
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Paleta.tinta)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .caraBrutal(Paleta.relleno, radio: 8, borde: 1.5)
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        TextField("Ej. Se vio rumbo al parque", text: $nuevaNota)
                            .submitLabel(.done)
                            .onSubmit { guardarNota(nuevaNota) }
                            .padding(.horizontal, 10)
                            .frame(height: 38)
                            .caraBrutal(Paleta.hoja, radio: 10, borde: 1.5)
                        Button("Guardar") {
                            guardarNota(nuevaNota)
                        }
                        .buttonStyle(BotonBrutal(compacto: true, anchoCompleto: false))
                        .disabled(nuevaNota.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            let notas = publicacion.notasSeguimiento
            if notas.isEmpty {
                Text("Anota avistamientos o avances para tenerlos a la mano.")
                    .font(.footnote)
                    .foregroundStyle(Paleta.tintaTenue)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(notas.enumerated()), id: \.element.id) { indice, nota in
                        if indice > 0 {
                            Divider().overlay(Paleta.tinta.opacity(0.12))
                        }
                        HStack(alignment: .top, spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(nota.texto)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Paleta.tinta)
                                Text(nota.fecha.formatted(.relative(presentation: .named)).capitalizedPrimera)
                                    .font(.caption)
                                    .foregroundStyle(Paleta.tintaTenue)
                            }
                            Spacer(minLength: 6)
                            Button {
                                withAnimation(.snappy) { publicacion.eliminarNota(nota) }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Paleta.tintaSecundaria)
                                    .padding(6)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Borrar nota")
                        }
                        .padding(.vertical, 8)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .caraBrutal(Paleta.hoja, radio: 14, borde: 1.5)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func guardarNota(_ texto: String) {
        let limpio = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }
        withAnimation(.snappy) {
            publicacion.agregarNota(limpio)
            nuevaNota = ""
            agregandoNota = false
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        avisos.mostrar("Nota guardada en seguimiento", icono: "note.text.badge.plus")
    }

    // MARK: - Barras

    private var barraContacto: some View {
        HStack(spacing: 12) {
            Button {
                llamar()
            } label: {
                Label("Llamar", systemImage: "phone.fill")
            }
            .buttonStyle(BotonBrutal())

            Menu {
                Button { enviarWhatsApp() } label: {
                    Label("Abrir en WhatsApp", systemImage: "bubble.left.and.bubble.right.fill")
                }
                Button { enviarMensaje() } label: {
                    Label("Enviar SMS", systemImage: "message.fill")
                }
            } label: {
                Label("Mensaje", systemImage: "message.fill")
            } primaryAction: {
                enviarMensaje()
            }
            .buttonStyle(BotonBrutal(relleno: Paleta.hoja, texto: Paleta.tinta))
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .padding(.trailing, 4)
        .background(Paleta.papel)
        .overlay(alignment: .top) {
            Rectangle().fill(Paleta.tinta).frame(height: 2)
        }
    }

    @ToolbarContentBuilder
    private var barraSuperior: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                acciones.alternarFavorito(publicacion)
            } label: {
                Image(systemName: publicacion.esFavorito ? "bookmark.fill" : "bookmark")
                    .contentTransition(.symbolEffect(.replace))
            }
            .accessibilityLabel(publicacion.esFavorito ? "Quitar de Guardadas" : "Guardar")

            Menu {
                Button {
                    editando = true
                } label: {
                    Label("Editar", systemImage: "pencil")
                }
                Button {
                    acciones.alternarResuelto(publicacion)
                } label: {
                    Label(
                        publicacion.resuelto ? "Reabrir" : publicacion.categoria.accionResolver,
                        systemImage: publicacion.resuelto ? "arrow.uturn.backward" : "checkmark.circle"
                    )
                }
                ShareLink(item: publicacion.textoParaCompartir) {
                    Label("Compartir texto", systemImage: "square.and.arrow.up")
                }
                Button {
                    acciones.compartirCartel(publicacion)
                } label: {
                    Label("Compartir cartel «\(publicacion.categoria.textoSello)»", systemImage: "photo.artframe")
                }
                Button {
                    acciones.copiarTelefono(publicacion)
                } label: {
                    Label("Copiar teléfono", systemImage: "doc.on.doc")
                }
                if publicacion.tieneCoordenadasValidas {
                    Button {
                        acciones.copiarEnlaceMapa(publicacion)
                    } label: {
                        Label("Copiar enlace del mapa", systemImage: "mappin.and.ellipse")
                    }
                }
                Divider()
                Button(role: .destructive) {
                    confirmarEliminar = true
                } label: {
                    Label("Eliminar", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .accessibilityLabel("Más opciones")
        }
    }

    // MARK: - Acciones

    private func llamar() {
        if let url = URL(string: "tel://\(publicacion.telefonoContacto)") {
            openURL(url)
        }
    }

    private func enviarMensaje() {
        let cuerpo = publicacion.mensajeSMS.codificadoQuery
        if let url = URL(string: "sms:\(publicacion.telefonoContacto)&body=\(cuerpo)") {
            openURL(url)
        }
    }

    private func enviarWhatsApp() {
        if let url = publicacion.urlWhatsApp {
            openURL(url)
        }
    }

    private func abrirEnMapas() {
        let destino = MKMapItem(placemark: MKPlacemark(coordinate: publicacion.coordenada))
        destino.name = publicacion.nombreMascota
        destino.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }

    private func eliminar() {
        // Primero se cierra la pantalla y después se borra. Si se borra mientras
        // la vista sigue leyendo la publicación, SwiftData puede cerrar la app.
        audio.detener()
        let publicacion = self.publicacion
        let acciones = self.acciones
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            acciones.eliminar(publicacion)
        }
    }
}

// MARK: - Mosaicos de acción rápida

struct MosaicoContenido: View {
    let icono: String
    let titulo: String
    let destacado: Bool
    let animado: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icono)
                    .font(.system(size: 17, weight: .bold))
                    .symbolEffect(.variableColor.iterative, isActive: animado)
                    .contentTransition(.symbolEffect(.replace))
                if animado {
                    Spacer(minLength: 0)
                    OndasAudio(activo: animado)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            Text(titulo)
                .font(.footnote.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .foregroundStyle(destacado ? Paleta.tintaFija : Paleta.tinta)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .caraBrutal(destacado ? Paleta.amarillo : Paleta.hoja, radio: 14)
        .animation(.snappy, value: animado)
    }
}

struct Mosaico: View {
    let icono: String
    let titulo: String
    var destacado = false
    var animado = false
    var accion: () -> Void

    var body: some View {
        Button(action: accion) {
            MosaicoContenido(icono: icono, titulo: titulo, destacado: destacado, animado: animado)
        }
        .buttonStyle(PresionBrutal(radio: 14, distancia: 3))
    }
}

// MARK: - Visor de foto

struct VisorFoto: View {
    let imagen: UIImage
    @Binding var presentado: Bool

    @State private var visible = false
    @State private var escala: CGFloat = 1
    @State private var escalaBase: CGFloat = 1
    @State private var desplazamiento: CGSize = .zero
    @State private var desplazamientoBase: CGSize = .zero
    @State private var arrastreCierre: CGFloat = 0
    @State private var mostrarAyuda = true

    private let escalaMaxima: CGFloat = 4

    private var opacidadFondo: Double {
        guard visible else { return 0 }
        return 1 - min(Double(abs(arrastreCierre)) / 500, 0.7)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black
                    .opacity(opacidadFondo)
                    .ignoresSafeArea()

                Image(uiImage: imagen)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(escala)
                    .offset(x: desplazamiento.width, y: desplazamiento.height + arrastreCierre)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .scaleEffect(visible ? 1 : 0.94)
                    .opacity(visible ? 1 : 0)
            }
            .contentShape(Rectangle())
            .onTapGesture(count: 2) { punto in
                dobleToque(en: punto, tamano: geo.size)
            }
            .gesture(arrastre(tamano: geo.size))
            .simultaneousGesture(pellizco(tamano: geo.size))
        }
        .overlay(alignment: .topTrailing) {
            Button {
                cerrar()
            } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.16), in: Circle())
            }
            .padding(16)
            .opacity(visible ? 1 : 0)
            .accessibilityLabel("Cerrar foto")
        }
        .overlay(alignment: .bottom) {
            if mostrarAyuda && escala == 1 {
                Text("Toca dos veces para acercar. Desliza hacia abajo para cerrar.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.75))
                    .padding(.bottom, 24)
                    .transition(.opacity)
            }
        }
        .statusBarHidden()
        .presentationBackground(.clear)
        .sensoryFeedback(.impact(weight: .light), trigger: escala > 1)
        .onAppear {
            withAnimation(.easeOut(duration: 0.22)) { visible = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                withAnimation(.easeOut(duration: 0.4)) { mostrarAyuda = false }
            }
        }
    }

    private func tamanoAjustado(en contenedor: CGSize) -> CGSize {
        guard imagen.size.width > 0, imagen.size.height > 0 else { return contenedor }
        let proporcion = min(contenedor.width / imagen.size.width, contenedor.height / imagen.size.height)
        return CGSize(width: imagen.size.width * proporcion, height: imagen.size.height * proporcion)
    }

    private func limitar(_ valor: CGSize, escala: CGFloat, contenedor: CGSize) -> CGSize {
        let ajustado = tamanoAjustado(en: contenedor)
        let maxX = max(0, (ajustado.width * escala - contenedor.width) / 2)
        let maxY = max(0, (ajustado.height * escala - contenedor.height) / 2)
        return CGSize(
            width: min(max(valor.width, -maxX), maxX),
            height: min(max(valor.height, -maxY), maxY)
        )
    }

    private func dobleToque(en punto: CGPoint, tamano: CGSize) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            if escala > 1.05 {
                escala = 1
                desplazamiento = .zero
            } else {
                // Acerca hacia el punto tocado, no al centro.
                let nueva: CGFloat = 2.5
                let centro = CGPoint(x: tamano.width / 2, y: tamano.height / 2)
                let propuesto = CGSize(
                    width: (centro.x - punto.x) * (nueva - 1),
                    height: (centro.y - punto.y) * (nueva - 1)
                )
                escala = nueva
                desplazamiento = limitar(propuesto, escala: nueva, contenedor: tamano)
            }
            escalaBase = escala
            desplazamientoBase = desplazamiento
        }
    }

    private func pellizco(tamano: CGSize) -> some Gesture {
        MagnifyGesture()
            .onChanged { valor in
                escala = min(max(escalaBase * valor.magnification, 1), escalaMaxima)
                desplazamiento = limitar(desplazamiento, escala: escala, contenedor: tamano)
            }
            .onEnded { _ in
                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                    if escala < 1.05 {
                        escala = 1
                        desplazamiento = .zero
                    }
                    escalaBase = escala
                    desplazamientoBase = desplazamiento
                }
            }
    }

    private func arrastre(tamano: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { valor in
                if escala > 1.05 {
                    let propuesto = CGSize(
                        width: desplazamientoBase.width + valor.translation.width,
                        height: desplazamientoBase.height + valor.translation.height
                    )
                    desplazamiento = limitar(propuesto, escala: escala, contenedor: tamano)
                } else {
                    arrastreCierre = valor.translation.height
                }
            }
            .onEnded { valor in
                if escala > 1.05 {
                    desplazamientoBase = desplazamiento
                } else if abs(valor.translation.height) > 120 || abs(valor.predictedEndTranslation.height) > 320 {
                    cerrar()
                } else {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { arrastreCierre = 0 }
                }
            }
    }

    private func cerrar() {
        withAnimation(.easeIn(duration: 0.18)) {
            visible = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            var transaccion = Transaction()
            transaccion.disablesAnimations = true
            withTransaction(transaccion) { presentado = false }
        }
    }
}
