import SwiftUI

/// User avatar — photo, initials fallback, optional online indicator.
struct AvatarView: View {
    let name: String
    var imageData: Data? = nil
    var imageURL: String? = nil
    var size: CGFloat = 40
    var isOnline: Bool = false
    var showBorder: Bool = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if let data = imageData, let ui = UIImage(data: data) {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFill()
                } else if let urlStr = imageURL, let url = URL(string: urlStr) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let img): img.resizable().scaledToFill()
                        default: initialsView
                        }
                    }
                } else {
                    initialsView
                }
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay {
                if showBorder {
                    Circle().stroke(.ultraThinMaterial, lineWidth: 2)
                }
            }

            // Online indicator
            if isOnline {
                Circle()
                    .fill(Color.green)
                    .frame(width: size * 0.27, height: size * 0.27)
                    .overlay(Circle().stroke(Color(uiColor: .systemBackground), lineWidth: 2))
            }
        }
    }

    private var initialsView: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(
                    colors: gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))

            Text(name.initials)
                .font(.system(size: size * 0.35, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
        }
    }

    // Deterministic gradient from name hash
    private var gradientColors: [Color] {
        let palettes: [[Color]] = [
            [Color(hex: "6366F1"), Color(hex: "8B5CF6")],
            [Color(hex: "3B82F6"), Color(hex: "06B6D4")],
            [Color(hex: "10B981"), Color(hex: "059669")],
            [Color(hex: "F59E0B"), Color(hex: "EF4444")],
            [Color(hex: "EC4899"), Color(hex: "8B5CF6")],
        ]
        let index = name.unicodeScalars.reduce(0) { $0 + Int($1.value) } % palettes.count   // hashValue changes on every launch
        return palettes[index]
    }
}

// MARK: - Skeleton
struct AvatarSkeleton: View {
    let size: CGFloat

    var body: some View {
        Circle()
            .fill(Color(uiColor: .systemGray5))
            .frame(width: size, height: size)
            .shimmer()
    }
}
