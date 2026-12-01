import SwiftUI
import SwiftData
import UIKit

/// Contenido del panel deslizable: encabezado, búsqueda, categorías y la lista.
/// El detalle se abre dentro del mismo panel, como en Encontrar.
struct MuroPrincipalView: View {
    @Environment(\.modelContext) private var contexto
    @Environment(\.openURL) private var openURL
    @EnvironmentObject private var estado: EstadoApp
    @EnvironmentObject private var ubicacion: LocationManager
    @EnvironmentObject private var avisos: CentroAvisos

    @Query(sort: \PublicacionMascota.fechaPublicacion, order: .reverse)
    private var publicaciones: [PublicacionMascota]

    @State private var busqueda = ""
    @FocusState private var buscando: Bool

    private var acciones: AccionesPublicacion {
        AccionesPublicacion(contexto: contexto, avisos: avisos)
    }

    private var hayBusqueda: Bool {
        !busqueda.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var conteos: [CategoriaPublicacion: Int] {
        Dictionary(grouping: publicaciones.filter { estado.filtro.incluye($0) }, by: \.categoria).mapValues(\.count)
    }

    private var visibles: [PublicacionMascota] {
        ordenar(publicaciones.filter { estado.incluye($0) })
    }

    // La búsqueda ignora categoría y filtro: quien busca "Max" no tiene por qué
    // saber en qué categoría quedó.
    private var resultados: [PublicacionMascota] {
        let texto = busqueda.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtradas = publicaciones.filter { p in
            [p.titulo, p.nombreMascota, p.especie, p.zona, p.descripcion]
                .contains { $0.localizedStandardContains(texto) }
        }
        return ordenar(filtradas)
    }

    private func ordenar(_ lista: [PublicacionMascota]) -> [PublicacionMascota] {
        guard estado.orden == .cercanas, ubicacion.ultimaUbicacion != nil else { return lista }
        return lista.sorted { a, b in
            let da = ubicacion.distancia(hastaLatitud: a.latitud, longitud: a.longitud) ?? .greatestFiniteMagnitude
            let db = ubicacion.distancia(hastaLatitud: b.latitud, longitud: b.longitud) ?? .greatestFiniteMagnitude
            if abs(da - db) < 1 { return a.fechaPublicacion > b.fechaPublicacion }
            return da < db
        }
    }

    var body: some View {
        NavigationStack(path: $estado.ruta) {
            VStack(spacing: 0) {
                encabezado
                lista
            }
            .background(Paleta.papel)
            .navigationTitle("Cerca de ti")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: PublicacionMascota.self) { publicacion in
                DetallePublicacionView(publicacion: publicacion)
            }
        }
        .overlay(alignment: .bottom) {
            if let aviso = avisos.actual {
                VistaAviso(aviso: aviso) {
                    aviso.alTocar?()
                    avisos.cerrar()
                }
                .padding(.horizontal, 20)
                // En el detalle hay una barra de contacto abajo; el aviso va encima.
                .padding(.bottom, estado.ruta.isEmpty ? 16 : 96)
                .gesture(
                    DragGesture(minimumDistance: 12)
                        .onEnded { valor in
                            if valor.translation.height > 20 { avisos.cerrar() }
                        }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .id(aviso.id)
            }
        }
        .sheet(isPresented: $estado.mostrarNuevaPublicacion) {
            FormularioPublicacionView(categoriaInicial: estado.categoria ?? .extraviado)
        }
        .onChange(of: buscando) { _, activo in
            if activo { withAnimation(.snappy) { estado.detente = .large } }
        }
    }

    // MARK: - Encabezado

    private var encabezado: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cerca de ti")
                        .font(.tituloPanel)
                        .foregroundStyle(Paleta.tinta)
                    lineaUbicacion
                }
                Spacer(minLength: 8)
                menuFiltro
                BotonCircular(icono: "plus", destacado: true, etiqueta: "Nueva publicación") {
                    estado.mostrarNuevaPublicacion = true
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 22)

            campoBusqueda
                .padding(.horizontal, 20)

            if !hayBusqueda {
                ChipsCategoria(seleccion: $estado.categoria, conteos: conteos, total: conteos.values.reduce(0, +))
            }
        }
        .padding(.bottom, 4)
    }

    @ViewBuilder
    private var lineaUbicacion: some View {
        if ubicacion.permisoDenegado {
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            } label: {
                Label("Activa la ubicación para ver distancias", systemImage: "location.slash")
                    .underline()
            }
            .buttonStyle(.plain)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Paleta.error)
        } else if ubicacion.permisoPendiente && !ubicacion.estaBuscandoUbicacion {
            Button {
                ubicacion.solicitarUbicacion()
            } label: {
                Label("Permitir ubicación", systemImage: "location")
                    .underline()
            }
            .buttonStyle(.plain)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Paleta.tinta)
        } else {
            Label(ubicacion.ultimaZonaDetectada ?? "Buscando tu colonia…", systemImage: "location.fill")
                .font(.footnote)
                .foregroundStyle(Paleta.tintaSecundaria)
                .lineLimit(1)
        }
    }

    private var campoBusqueda: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Paleta.tintaSecundaria)
                TextField("Nombre, especie o colonia", text: $busqueda)
                    .focused($buscando)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                if !busqueda.isEmpty {
                    Button {
                        busqueda = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Paleta.tintaTenue)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Borrar búsqueda")
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 42)
            .caraBrutal(Paleta.hoja, radio: 12, borde: buscando ? 2 : 1.5)

            if buscando || hayBusqueda {
                Button("Cancelar") {
                    busqueda = ""
                    buscando = false
                    withAnimation(.snappy) { estado.detente = .medium }
                }
                .font(.body.weight(.semibold))
                .foregroundStyle(Paleta.tinta)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: buscando)
    }

    private var menuFiltro: some View {
        let tieneAjuste = estado.filtro != .todas || estado.orden != .recientes
        return Menu {
            Section("Mostrar") {
                Picker("Mostrar", selection: $estado.filtro) {
                    ForEach(FiltroEstado.allCases) { filtro in
                        Label(filtro.rawValue, systemImage: filtro.icono).tag(filtro)
                    }
                }
            }
            Section("Ordenar por") {
                Picker("Ordenar por", selection: $estado.orden) {
                    ForEach(OrdenPublicaciones.allCases) { orden in
                        Label(orden.rawValue, systemImage: orden.icono).tag(orden)
                    }
                }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(tieneAjuste ? Paleta.tintaFija : Paleta.tinta)
                .frame(width: 40, height: 40)
                .caraBrutal(tieneAjuste ? Paleta.amarillo : Paleta.hoja, radio: 20)
                .sombraBrutal(radio: 20, distancia: 3)
        }
        .accessibilityLabel("Filtrar y ordenar publicaciones")
        .accessibilityValue("\(estado.filtro.rawValue), \(estado.orden.rawValue)")
    }

    // MARK: - Lista

    private var lista: some View {
        List {
            if publicaciones.isEmpty {
                EstadoVacio(
                    icono: "pawprint.fill",
                    titulo: "Todavía no hay publicaciones",
                    detalle: "Cuando alguien avise de una mascota perdida, una adopción o un paseo, aparecerá aquí y en el mapa.",
                    boton: "Nueva publicación",
                    accion: { estado.mostrarNuevaPublicacion = true },
                    secundario: "Ver con publicaciones de ejemplo",
                    accionSecundaria: cargarEjemplos
                )
                .filaLimpia()
            } else if hayBusqueda {
                if resultados.isEmpty {
                    EstadoVacio(
                        icono: "magnifyingglass",
                        titulo: "Sin resultados para “\(busqueda)”",
                        detalle: "Revisa la ortografía o busca por especie o colonia.",
                        relleno: Paleta.hoja
                    )
                    .filaLimpia()
                } else {
                    Text(resultados.count == 1 ? "1 resultado" : "\(resultados.count) resultados")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Paleta.tintaSecundaria)
                        .filaLimpia()
                    ForEach(resultados) { tarjeta($0) }
                }
            } else {
                resumen
                    .filaLimpia()
                if visibles.isEmpty {
                    vacioFiltrado
                        .filaLimpia()
                } else {
                    ForEach(visibles) { tarjeta($0) }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .contentMargins(.bottom, 24, for: .scrollContent)
        .animation(.snappy, value: estado.categoria)
        .animation(.snappy, value: estado.filtro)
        .animation(.snappy, value: estado.orden)
        .refreshable {
            ubicacion.solicitarUbicacion()
            try? await Task.sleep(nanoseconds: 450_000_000)
        }
    }

    private var resumen: some View {
        HStack(spacing: 8) {
            Text(textoResumen)
                .font(.footnote)
                .foregroundStyle(Paleta.tintaSecundaria)
            Spacer(minLength: 8)
            if estado.orden == .cercanas {
                Button {
                    withAnimation(.snappy) { estado.orden = .recientes }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "location.north.line")
                            .imageScale(.small)
                        Text("Cercanas")
                        Image(systemName: "xmark")
                            .imageScale(.small)
                    }
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Paleta.tinta)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .caraBrutal(Paleta.hoja, radio: 8, borde: 1.5)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Quitar orden por cercanía")
                .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
            if estado.filtro != .todas {
                Button {
                    withAnimation(.snappy) { estado.filtro = .todas }
                } label: {
                    HStack(spacing: 4) {
                        Text(estado.filtro.rawValue)
                        Image(systemName: "xmark")
                            .imageScale(.small)
                    }
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Paleta.tintaFija)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .caraBrutal(Paleta.amarillo, radio: 8, borde: 1.5)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Quitar filtro \(estado.filtro.rawValue)")
                .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
    }

    private var textoResumen: String {
        if let categoria = estado.categoria {
            let deCategoria = publicaciones.filter { $0.categoria == categoria }
            let activas = deCategoria.filter { !$0.resuelto }.count
            return categoria.resumen(activas: activas, resueltas: deCategoria.count - activas)
        }
        let perdidas = publicaciones.filter { $0.categoria == .extraviado && !$0.resuelto }.count
        switch perdidas {
        case 0: return "Ninguna mascota perdida cerca"
        case 1: return "1 mascota perdida cerca"
        default: return "\(perdidas) mascotas perdidas cerca"
        }
    }

    @ViewBuilder
    private var vacioFiltrado: some View {
        if estado.filtro != .todas {
            EstadoVacio(
                icono: estado.filtro.icono,
                titulo: "Nada en \(estado.filtro.rawValue)",
                detalle: estado.categoria.map { "No hay publicaciones \(estado.filtro.rawValue.lowercased()) en \($0.rawValue)." }
                    ?? "No hay publicaciones \(estado.filtro.rawValue.lowercased()).",
                boton: "Ver todas",
                relleno: Paleta.hoja,
                accion: { withAnimation(.snappy) { estado.filtro = .todas } }
            )
        } else if let categoria = estado.categoria {
            let texto = textosVacio(categoria)
            EstadoVacio(
                icono: categoria.icono,
                titulo: texto.titulo,
                detalle: texto.detalle,
                boton: texto.boton,
                relleno: categoria.color,
                accion: { estado.mostrarNuevaPublicacion = true }
            )
        }
    }

    private func textosVacio(_ categoria: CategoriaPublicacion) -> (titulo: String, detalle: String, boton: String) {
        switch categoria {
        case .extraviado:
            return ("Ninguna mascota perdida",
                    "Si ves una mascota sola en la calle, publícala para que su familia la encuentre.",
                    "Publicar un aviso")
        case .adopcion:
            return ("Nadie busca hogar por ahora",
                    "Si rescataste a una mascota o ya no puedes cuidarla, publícala aquí.",
                    "Dar en adopción")
        case .paseo:
            return ("No hay paseos programados",
                    "Organiza uno y tus vecinos podrán sumarse.",
                    "Organizar un paseo")
        }
    }

    // MARK: - Tarjeta

    private func tarjeta(_ p: PublicacionMascota) -> some View {
        Button {
            buscando = false
            estado.abrir(p)
        } label: {
            TarjetaPublicacion(publicacion: p)
        }
        .buttonStyle(PresionBrutal(radio: 18, distancia: 4))
        .padding(.trailing, 4)
        .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 12, trailing: 20))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                acciones.alternarResuelto(p)
            } label: {
                Label(
                    p.resuelto ? "Reabrir" : p.categoria.etiquetaResuelto,
                    systemImage: p.resuelto ? "arrow.uturn.backward" : "checkmark"
                )
            }
            .tint(p.resuelto ? Paleta.tintaSecundaria : Paleta.exito)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                acciones.eliminar(p)
            } label: {
                Label("Eliminar", systemImage: "trash")
            }
            Button {
                acciones.alternarFavorito(p)
            } label: {
                Label(p.esFavorito ? "Quitar" : "Guardar", systemImage: p.esFavorito ? "bookmark.slash" : "bookmark")
            }
            .tint(Paleta.tintaSecundaria)
        }
        .contextMenu {
            Button {
                acciones.alternarFavorito(p)
            } label: {
                Label(p.esFavorito ? "Quitar de Guardadas" : "Guardar", systemImage: p.esFavorito ? "bookmark.slash" : "bookmark")
            }
            Button {
                acciones.alternarResuelto(p)
            } label: {
                Label(
                    p.resuelto ? "Reabrir" : p.categoria.accionResolver,
                    systemImage: p.resuelto ? "arrow.uturn.backward" : "checkmark.circle"
                )
            }
            ShareLink(item: p.textoParaCompartir) {
                Label("Compartir texto", systemImage: "square.and.arrow.up")
            }
            Button {
                acciones.compartirCartel(p)
            } label: {
                Label("Compartir cartel", systemImage: "photo.artframe")
            }
            Divider()
            Button(role: .destructive) {
                acciones.eliminar(p)
            } label: {
                Label("Eliminar", systemImage: "trash")
            }
        }
    }

    private func cargarEjemplos() {
        withAnimation(.snappy) {
            for ejemplo in PublicacionMascota.ejemplosDemo() {
                contexto.insert(ejemplo)
            }
            estado.categoria = nil
            estado.filtro = .todas
        }
        avisos.mostrar("Se agregaron 4 publicaciones de ejemplo", icono: "tray.and.arrow.down")
    }
}

// MARK: - Tarjeta de publicación

struct TarjetaPublicacion: View {
    let publicacion: PublicacionMascota
    @EnvironmentObject private var ubicacion: LocationManager

    private var meta: String {
        let cuando = publicacion.fechaPublicacion.formatted(.relative(presentation: .named, unitsStyle: .abbreviated))
        let lugar = publicacion.zona.components(separatedBy: ",").first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return lugar.isEmpty ? cuando.capitalizedPrimera : "\(cuando.capitalizedPrimera) · \(lugar)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            FotoMascota(publicacion: publicacion, alto: 164)
                .overlay(alignment: .topLeading) {
                    Sello.de(publicacion)
                        .padding(12)
                }
                .overlay(alignment: .topTrailing) {
                    if publicacion.esFavorito {
                        Image(systemName: "bookmark.fill")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(Paleta.tintaFija)
                            .frame(width: 30, height: 30)
                            .background(Paleta.amarillo, in: Circle())
                            .overlay(Circle().strokeBorder(Paleta.tintaFija, lineWidth: 1.5))
                            .padding(10)
                            .accessibilityLabel("Guardada")
                    }
                }
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Paleta.tinta).frame(height: 2)
                }

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(publicacion.nombreMascota)
                        .font(.nombreTarjeta)
                        .foregroundStyle(Paleta.tinta)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if let distancia = ubicacion.textoDistancia(latitud: publicacion.latitud, longitud: publicacion.longitud) {
                        Text(distancia)
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(Paleta.tinta)
                            .lineLimit(1)
                    }
                }
                Text(publicacion.titulo)
                    .font(.subheadline)
                    .foregroundStyle(Paleta.tintaSecundaria)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(meta)
                    .font(.footnote)
                    .foregroundStyle(Paleta.tintaTenue)
                    .lineLimit(1)
                    .padding(.top, 2)
            }
            .padding(14)
        }
        .caraBrutal(Paleta.hoja, radio: 18)
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Fila de lista sin fondo, separador ni sangría extra.
    func filaLimpia() -> some View {
        self
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
    }
}

extension String {
    /// "hace 3 h" → "Hace 3 h"
    var capitalizedPrimera: String {
        self.prefix(1).uppercased() + self.dropFirst()
    }
}
