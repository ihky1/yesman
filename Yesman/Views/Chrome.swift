import SwiftUI

enum AppMode: String, CaseIterable {
    case ask = "Ask"
    case oracle = "Oracle"
}

struct ModePill: View {
    @Binding var mode: AppMode
    var isFieldFocused: Bool
    var tint: OrbTint

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppMode.allCases, id: \.self) { item in
                Button {
                    mode = item
                    Haptics.selection()
                } label: {
                    Text(item.rawValue)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(mode == item ? .white : .white.opacity(0.55))
                        .frame(height: 28)
                        .padding(.horizontal, 14)
                        .background {
                            if mode == item {
                                GlassBackground(variant: .pillActive, radius: 14, tint: tint)
                                    .orbGlow(tint, radius: 12)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 4)
        .frame(height: 36)
        .glass(.surface, radius: 18, tint: tint)
        .opacity(isFieldFocused ? 0.6 : 1)
        .animation(reduceMotion ? .easeInOut(duration: 0.15) : .easeOut(duration: 0.28), value: mode)
    }
}

struct MenuButton: View {
    var tint: OrbTint
    var isOpen: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Capsule()
                    .fill(.white.opacity(0.85))
                    .frame(width: 14, height: 1.5)
                    .rotationEffect(.degrees(isOpen ? 45 : 0))
                    .offset(y: isOpen ? 0 : -5)
                Capsule()
                    .fill(.white.opacity(0.85))
                    .frame(width: 14, height: 1.5)
                    .opacity(isOpen ? 0 : 1)
                Capsule()
                    .fill(.white.opacity(0.85))
                    .frame(width: 14, height: 1.5)
                    .rotationEffect(.degrees(isOpen ? -45 : 0))
                    .offset(y: isOpen ? 0 : 5)
            }
            .animation(.easeOut(duration: 0.2), value: isOpen)
            .frame(width: 44, height: 44)
            .glass(.button, radius: 22, tint: tint)
            .orbGlow(tint, radius: 16)
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("Menu")
    }
}

struct MenuPopover: View {
    var tint: OrbTint
    var onSelect: (MenuScreen) -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(MenuScreen.allCases.enumerated()), id: \.element) { index, screen in
                Button {
                    onSelect(screen)
                    onClose()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: screen.icon)
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(.white.opacity(0.55))
                            .frame(width: 18)
                        Text(screen.title)
                            .font(.system(size: 15))
                            .foregroundStyle(.white.opacity(0.92))
                        Spacer()
                    }
                    .frame(height: 44)
                    .padding(.horizontal, 18)
                }
                .buttonStyle(PressScale())

                if index < MenuScreen.allCases.count - 1 {
                    Rectangle()
                        .fill(.white.opacity(0.08))
                        .frame(height: 1)
                        .padding(.horizontal, 16)
                }
            }
        }
        .padding(.vertical, 4)
        .frame(width: 220)
        .glass(.focused, radius: 24, tint: tint)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.black)
        }
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .transition(.scale(scale: 0.95, anchor: .topLeading).combined(with: .opacity))
    }
}

enum MenuScreen: String, CaseIterable {
    case history, store, settings, about

    var title: String {
        switch self {
        case .history: return "History"
        case .store: return "Store"
        case .settings: return "Settings"
        case .about: return "About"
        }
    }

    var icon: String {
        switch self {
        case .history: return "clock.arrow.circlepath"
        case .store: return "bag"
        case .settings: return "gearshape"
        case .about: return "info.circle"
        }
    }
}


/// The small gold mark and wordmark shared by every screen.
struct BrandRow: View {
    var size: CGFloat = 28

    var body: some View {
        HStack(spacing: 10) {
            Image("LogoMark")
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
            Text("yesman")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.white.opacity(0.92))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
