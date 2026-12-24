import SwiftUI

/// Pill-shaped module tag — tinted background, icon + label.
struct ModuleChip: View {
    let moduleID: String
    let icon: String
    let label: String
    var style: Style = .tinted

    enum Style { case tinted, outline }

    private var color: Color { ChronicleColors.module(for: moduleID) }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
            Text(label)
                .font(.system(size: 12, weight: .medium))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(background)
        .clipShape(Capsule())
    }

    @ViewBuilder
    private var background: some View {
        switch style {
        case .tinted:
            color.opacity(0.12)
        case .outline:
            Capsule()
                .stroke(color.opacity(0.35), lineWidth: 1)
        }
    }
}

/// Skeleton loading state for chips
struct ChipSkeleton: View {
    var width: CGFloat = 80

    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(Color(uiColor: .systemGray5))
            .frame(width: width, height: 26)
            .shimmer()
    }
}

// MARK: - Auth screen shared components (referenced from Auth views)
struct ChronicleTextField: View {
    let placeholder: String
    @Binding var text: String
    var icon: String? = nil
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default
    var textContentType: UITextContentType? = nil

    @State private var isRevealed = false
    @FocusState private var isFocused: Bool

    private var prompt: Text { Text(placeholder).foregroundStyle(.white.opacity(0.45)) }

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(isFocused ? Color(hex: "6366F1") : .white.opacity(0.4))
                    .frame(width: 20)
            }

            Group {
                if isSecure && !isRevealed {
                    SecureField(placeholder, text: $text, prompt: prompt)
                } else {
                    TextField(placeholder, text: $text, prompt: prompt)
                        .keyboardType(keyboardType)
                }
            }
            .focused($isFocused)
            .textContentType(textContentType)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .font(.system(size: 16))
            .foregroundStyle(.white)

            if isSecure {
                Button {
                    isRevealed.toggle()
                    ChronicleAnimations.impact(.light)
                } label: {
                    Image(systemName: isRevealed ? "eye.slash" : "eye")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
        }
        .padding(.horizontal, ChronicleSpacing.l)
        .frame(height: 54)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.white.opacity(isFocused ? 0.08 : 0.05))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(
                            isFocused ? Color(hex: "6366F1").opacity(0.6) : .white.opacity(0.08),
                            lineWidth: 1
                        )
                }
        }
        .animation(ChronicleAnimations.easeQuick, value: isFocused)
    }
}

struct DividerWithLabel: View {
    let label: String
    init(_ label: String) { self.label = label }

    var body: some View {
        HStack(spacing: ChronicleSpacing.m) {
            Rectangle().fill(.white.opacity(0.1)).frame(height: 1)
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.35))
                .lineLimit(1)
            Rectangle().fill(.white.opacity(0.1)).frame(height: 1)
        }
    }
}

struct AppleSignInButton: View {
    let onResult: (Result<ASAuthorization, Error>) -> Void

    var body: some View {
        SignInWithAppleButton(.continue) { request in
            request.requestedScopes = [.fullName, .email]
        } onCompletion: { result in
            onResult(result)
        }
        .signInWithAppleButtonStyle(.white)
        .frame(height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

import AuthenticationServices
