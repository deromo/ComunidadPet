import SwiftUI

// MARK: - Paleta Adaptativa (Bento + Soft Neumorphism + Glassmorphism)
enum PetTheme {
    static func canvas(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.067, green: 0.075, blue: 0.094)   // #111318
            : Color(red: 0.957, green: 0.945, blue: 0.925)   // #F4F1EC
    }
    
    static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.114, green: 0.125, blue: 0.157)   // #1D2028
            : Color(red: 0.976, green: 0.969, blue: 0.957)   // #F9F7F4
    }
    
    static func insetSurface(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.086, green: 0.094, blue: 0.122)   // #16181F
            : Color(red: 0.925, green: 0.910, blue: 0.886)   // #ECE8E2
    }
    
    static func topShadow(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.055)
            : Color.white.opacity(0.88)
    }
    
    static func bottomShadow(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.black.opacity(0.55)
            : Color(red: 0.72, green: 0.69, blue: 0.65).opacity(0.32)
    }
    
    static func bevelBorder(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.08)
            : Color.white.opacity(0.75)
    }
    
    static func insetBorder(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.black.opacity(0.45)
            : Color(red: 0.78, green: 0.75, blue: 0.71).opacity(0.35)
    }
    
    static func primaryText(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.95, green: 0.96, blue: 0.98)
            : Color(red: 0.12, green: 0.14, blue: 0.18)
    }
    
    static func secondaryText(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.66, green: 0.70, blue: 0.77)
            : Color(red: 0.41, green: 0.44, blue: 0.49)
    }
    
    static func accent(for categoria: CategoriaPublicacion) -> Color {
        switch categoria {
        case .extraviado:
            return Color(red: 0.976, green: 0.420, blue: 0.322) // #F96B52 Coral-Ámbar
        case .adopcion:
            return Color(red: 0.094, green: 0.722, blue: 0.518) // #18B884 Esmeralda-Menta
        case .paseo:
            return Color(red: 0.310, green: 0.482, blue: 1.000) // #4F7BFF Cielo-Índigo
        }
    }
    
    static let brandAccent = Color(red: 0.310, green: 0.482, blue: 1.000)
    static let success = Color(red: 0.094, green: 0.722, blue: 0.518)
    static let warning = Color(red: 0.957, green: 0.600, blue: 0.160)
    static let danger = Color(red: 0.920, green: 0.290, blue: 0.290)
}

// MARK: - Fondo Ambiental Orgánico (da vida al Glassmorphism)
struct AmbientMeshBackground: View {
    @Environment(\.colorScheme) private var scheme
    
    var body: some View {
        ZStack {
            PetTheme.canvas(scheme)
                .ignoresSafeArea()
            
            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(Color(red: 0.976, green: 0.420, blue: 0.322).opacity(scheme == .dark ? 0.12 : 0.16))
                        .frame(width: geo.size.width * 0.75)
                        .blur(radius: 72)
                        .offset(x: -geo.size.width * 0.28, y: -geo.size.height * 0.12)
                    
                    Circle()
                        .fill(Color(red: 0.094, green: 0.722, blue: 0.518).opacity(scheme == .dark ? 0.11 : 0.14))
                        .frame(width: geo.size.width * 0.7)
                        .blur(radius: 80)
                        .offset(x: geo.size.width * 0.32, y: geo.size.height * 0.18)
                    
                    Circle()
                        .fill(Color(red: 0.310, green: 0.482, blue: 1.000).opacity(scheme == .dark ? 0.12 : 0.12))
                        .frame(width: geo.size.width * 0.8)
                        .blur(radius: 90)
                        .offset(x: -geo.size.width * 0.1, y: geo.size.height * 0.55)
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Modificadores Neumórficos y Glassmórficos
struct BentoCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let cornerRadius: CGFloat
    let padding: CGFloat
    let tint: Color?
    
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(PetTheme.surface(scheme))
                    if let tint {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(tint.opacity(scheme == .dark ? 0.12 : 0.08))
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(tint?.opacity(0.32) ?? PetTheme.bevelBorder(scheme), lineWidth: 1)
            )
            .shadow(color: PetTheme.topShadow(scheme), radius: 7, x: -4, y: -4)
            .shadow(color: PetTheme.bottomShadow(scheme), radius: 10, x: 5, y: 6)
    }
}

struct NeumorphicInsetModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let cornerRadius: CGFloat
    
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(PetTheme.insetSurface(scheme))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(PetTheme.insetBorder(scheme), lineWidth: 1)
                    )
            )
    }
}

struct GlassSurfaceModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let cornerRadius: CGFloat
    
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(scheme == .dark ? 0.28 : 0.72),
                                Color.white.opacity(scheme == .dark ? 0.06 : 0.22)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(scheme == .dark ? 0.35 : 0.10), radius: 14, x: 0, y: 6)
    }
}

extension View {
    func bentoCard(cornerRadius: CGFloat = 22, padding: CGFloat = 14, tint: Color? = nil) -> some View {
        modifier(BentoCardModifier(cornerRadius: cornerRadius, padding: padding, tint: tint))
    }
    
    func neumorphicInset(cornerRadius: CGFloat = 14) -> some View {
        modifier(NeumorphicInsetModifier(cornerRadius: cornerRadius))
    }
    
    func glassCard(cornerRadius: CGFloat = 22) -> some View {
        modifier(GlassSurfaceModifier(cornerRadius: cornerRadius))
    }
}

// MARK: - Estilo de Botón Táctil
struct TactileButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

// MARK: - Selector Bento de Categorías (reemplaza Picker/combobox nativo)
struct CategoryBentoPicker: View {
    @Environment(\.colorScheme) private var scheme
    @Binding var selection: CategoriaPublicacion
    var counts: [CategoriaPublicacion: Int]? = nil
    var compact: Bool = false
    
    var body: some View {
        HStack(spacing: 10) {
            ForEach(CategoriaPublicacion.allCases, id: \.self) { categoria in
                let isSelected = selection == categoria
                let accent = PetTheme.accent(for: categoria)
                let total = counts?[categoria]
                
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                        selection = categoria
                    }
                } label: {
                    VStack(alignment: .leading, spacing: compact ? 6 : 8) {
                        HStack {
                            ZStack {
                                Circle()
                                    .fill(isSelected ? accent : accent.opacity(0.14))
                                    .frame(width: compact ? 30 : 34, height: compact ? 30 : 34)
                                Image(systemName: categoria.icono)
                                    .font(.system(size: compact ? 13 : 15, weight: .semibold))
                                    .foregroundStyle(isSelected ? .white : accent)
                            }
                            Spacer(minLength: 4)
                            if let total {
                                Text("\(total)")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(
                                        Capsule()
                                            .fill(isSelected ? accent.opacity(0.20) : PetTheme.insetSurface(scheme))
                                    )
                                    .foregroundStyle(isSelected ? accent : PetTheme.secondaryText(scheme))
                            }
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(categoria.rawValue)
                                .font(.system(size: compact ? 13 : 14, weight: .bold, design: .rounded))
                                .foregroundStyle(PetTheme.primaryText(scheme))
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            
                            if !compact {
                                Text(categoria.descripcionCorta)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(PetTheme.secondaryText(scheme))
                                    .lineLimit(1)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(compact ? 10 : 12)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(isSelected ? PetTheme.surface(scheme) : PetTheme.insetSurface(scheme))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(isSelected ? accent.opacity(scheme == .dark ? 0.16 : 0.10) : .clear)
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(isSelected ? accent.opacity(0.65) : PetTheme.insetBorder(scheme), lineWidth: isSelected ? 1.5 : 1)
                    )
                    .shadow(color: isSelected ? accent.opacity(0.20) : .clear, radius: 8, x: 0, y: 4)
                }
                .buttonStyle(TactileButtonStyle())
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
    }
}

// MARK: - Selector de Chips Táctiles (para Especie / Filtros sin menú nativo)
struct TactileChipSelector: View {
    @Environment(\.colorScheme) private var scheme
    let options: [String]
    @Binding var selection: String
    var accent: Color = PetTheme.brandAccent
    var iconForOption: ((String) -> String)? = nil
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { option in
                    let isSelected = selection == option
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                            selection = option
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if let icon = iconForOption?(option) {
                                Image(systemName: icon)
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            Text(option)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .foregroundStyle(isSelected ? .white : PetTheme.primaryText(scheme))
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? accent : PetTheme.insetSurface(scheme))
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .stroke(isSelected ? accent : PetTheme.insetBorder(scheme), lineWidth: 1)
                        )
                        .shadow(color: isSelected ? accent.opacity(0.28) : .clear, radius: 6, x: 0, y: 3)
                    }
                    .buttonStyle(TactileButtonStyle())
                }
            }
            .padding(.vertical, 2)
        }
        .sensoryFeedback(.selection, trigger: selection)
    }
}

// MARK: - Selector Bento de Sonido con Vista Previa Inline
struct SoundBentoSelector: View {
    @Environment(\.colorScheme) private var scheme
    @Binding var selection: TipoSonidoMascota
    @ObservedObject var audioManager: AudioManager
    var accent: Color = PetTheme.brandAccent
    
    var body: some View {
        VStack(spacing: 10) {
            ForEach(TipoSonidoMascota.allCases, id: \.self) { sonido in
                let isSelected = selection == sonido
                let isPlaying = audioManager.estaReproduciendo && audioManager.sonidoActivo == sonido.nombreArchivo
                
                HStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.76)) {
                            selection = sonido
                        }
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(isSelected ? accent : accent.opacity(0.14))
                                    .frame(width: 40, height: 40)
                                Image(systemName: sonido.icono)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(isSelected ? .white : accent)
                            }
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(sonido.rawValue)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(PetTheme.primaryText(scheme))
                                Text(sonido.descripcionCorta)
                                    .font(.system(size: 12))
                                    .foregroundStyle(PetTheme.secondaryText(scheme))
                            }
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 19))
                                .foregroundStyle(isSelected ? accent : PetTheme.secondaryText(scheme).opacity(0.45))
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(TactileButtonStyle(scale: 0.98))
                    
                    Button {
                        if isPlaying {
                            audioManager.detener()
                        } else {
                            audioManager.reproducirSonido(nombre: sonido.nombreArchivo)
                        }
                    } label: {
                        Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(isPlaying ? .white : accent)
                            .frame(width: 34, height: 34)
                            .background(
                                Circle()
                                    .fill(isPlaying ? accent : accent.opacity(0.14))
                            )
                    }
                    .buttonStyle(TactileButtonStyle())
                    .accessibilityLabel("Probar \(sonido.rawValue)")
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(isSelected ? PetTheme.surface(scheme) : PetTheme.insetSurface(scheme))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(isSelected ? accent.opacity(scheme == .dark ? 0.14 : 0.08) : .clear)
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(isSelected ? accent.opacity(0.6) : PetTheme.insetBorder(scheme), lineWidth: isSelected ? 1.5 : 1)
                )
            }
        }
    }
}

// MARK: - Toast Glassmórfico Flotante
struct GlassToastView: View {
    let mensaje: String
    var icono: String = "checkmark.circle.fill"
    var colorIcono: Color = PetTheme.success
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icono)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(colorIcono)
            Text(mensaje)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .lineLimit(2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassCard(cornerRadius: 999)
    }
}

// MARK: - Diálogo Glassmórfico de Confirmación (reemplaza alerta destructiva nativa)
struct GlassConfirmationDialog: View {
    @Environment(\.colorScheme) private var scheme
    let titulo: String
    let mensaje: String
    let tituloConfirmar: String
    var icono: String = "trash.fill"
    var onCancelar: () -> Void
    var onConfirmar: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { onCancelar() }
            
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(PetTheme.danger.opacity(0.16))
                        .frame(width: 52, height: 52)
                    Image(systemName: icono)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(PetTheme.danger)
                }
                
                VStack(spacing: 6) {
                    Text(titulo)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(PetTheme.primaryText(scheme))
                        .multilineTextAlignment(.center)
                    Text(mensaje)
                        .font(.system(size: 13))
                        .foregroundStyle(PetTheme.secondaryText(scheme))
                        .multilineTextAlignment(.center)
                }
                
                HStack(spacing: 10) {
                    Button {
                        onCancelar()
                    } label: {
                        Text("Cancelar")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(PetTheme.primaryText(scheme))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .neumorphicInset(cornerRadius: 14)
                    }
                    .buttonStyle(TactileButtonStyle())
                    
                    Button {
                        onConfirmar()
                    } label: {
                        Text(tituloConfirmar)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(PetTheme.danger)
                            )
                            .shadow(color: PetTheme.danger.opacity(0.35), radius: 8, x: 0, y: 4)
                    }
                    .buttonStyle(TactileButtonStyle())
                }
            }
            .padding(22)
            .frame(maxWidth: 320)
            .glassCard(cornerRadius: 28)
            .padding(.horizontal, 24)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.94)))
    }
}
