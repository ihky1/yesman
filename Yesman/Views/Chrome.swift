import SwiftUI

enum AppMode: String, CaseIterable {
    case ask = "Ask"
    case oracle = "Oracle"
    case custom = "Custom"
}

struct ModePill: View {
    @Binding var mode: AppMode
    var isFieldFocused: Bool
    var tint: OrbTint

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppMode.allCases, id: \.self) { item in
                Button {
                    mode = item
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
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 4)
        .frame(height: 36)
        .glass(.surface, radius: 18, tint: tint)
        .opacity(isFieldFocused ? 0.6 : 1)
        .animation(.easeOut(duration: 0.28), value: mode)
    }
}

struct MenuButton: View {
    var tint: OrbTint
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 1, style: .continuous)
                        .fill(.white.opacity(0.85))
                        .frame(width: 14, height: 1.5)
                }
            }
            .frame(width: 44, height: 44)
            .glass(.button, radius: 22, tint: tint)
            .orbGlow(tint, radius: 16)
        }
        .buttonStyle(.plain)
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
                    Text(screen.title)
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.92))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(height: 44)
                        .padding(.horizontal, 20)
                }
                .buttonStyle(.plain)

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
}
