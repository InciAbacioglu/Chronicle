import SwiftUI

// MARK: - Level Up Overlay
/// Full-screen celebration shown when the user gains a level.
/// Present via `.levelUpOverlay(level:isPresented:)` view modifier.
struct LevelUpOverlay: View {
    let newLevel: Int
    @Binding var isPresented: Bool

    @State private var scale: CGFloat = 0.3
    @State private var opacity: Double = 0
    @State private var particlesVisible = false
    @State private var dismissing = false

    var body: some View {
        ZStack {
            // Backdrop
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { dismiss() }

            // Card
            VStack(spacing: ChronicleSpacing.xl2) {
                // Sparkle burst
                ZStack {
                    ForEach(0..<12, id: \.self) { i in
                        ParticleBurst(index: i, visible: particlesVisible)
                    }

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [.indigo, .purple],
                                center: .center,
                                startRadius: 10,
                                endRadius: 50
                            )
                        )
                        .frame(width: 100, height: 100)
                        .overlay {
                            Text("\(newLevel)")
                                .font(.system(size: 40, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .shadow(color: .indigo.opacity(0.6), radius: 20, y: 8)
                }
                .frame(height: 140)

                VStack(spacing: ChronicleSpacing.s) {
                    Text("Level Up!")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(.primary)

                    Text("You've reached Level \(newLevel)")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.secondary)

                    Text("Keep building. Keep growing.")
                        .font(.system(size: 14))
                        .foregroundStyle(.tertiary)
                        .padding(.top, 2)
                }

                Button {
                    dismiss()
                } label: {
                    Text("Keep Going")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, ChronicleSpacing.l)
                        .background(
                            LinearGradient(colors: [.indigo, .purple], startPoint: .leading, endPoint: .trailing),
                            in: Capsule()
                        )
                }
            }
            .padding(ChronicleSpacing.xl2)
            .background(
                Color(uiColor: .systemBackground),
                in: RoundedRectangle(cornerRadius: 28, style: .continuous)
            )
            .shadow(color: .indigo.opacity(0.25), radius: 40, y: 20)
            .padding(.horizontal, ChronicleSpacing.xl2)
            .scaleEffect(scale)
            .opacity(opacity)
        }
        .onAppear {
            withAnimation(ChronicleAnimations.springBouncy) {
                scale = 1.0
                opacity = 1.0
            }
            withAnimation(.easeOut(duration: 0.6).delay(0.2)) {
                particlesVisible = true
            }
        }
    }

    private func dismiss() {
        withAnimation(ChronicleAnimations.spring) {
            scale = 0.85
            opacity = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            isPresented = false
        }
    }
}

// MARK: - Particle burst
private struct ParticleBurst: View {
    let index: Int
    let visible: Bool

    private var angle: Double   { Double(index) * 30 }
    private var distance: CGFloat { visible ? CGFloat(60 + (index % 4) * 10) : 0 }
    private var size: CGFloat     { CGFloat(5 + (index % 3) * 3) }
    private let colors: [Color]   = [.yellow, .orange, .indigo, .purple, .pink, .cyan]
    private var color: Color      { colors[index % colors.count] }

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .offset(y: -distance)
            .rotationEffect(.degrees(angle))
            .opacity(visible ? 1 : 0)
            .animation(
                .easeOut(duration: 0.75).delay(Double(index) * 0.04),
                value: visible
            )
    }
}

// MARK: - View Modifier
extension View {
    /// Shows the level-up celebration overlay when `isPresented` is true.
    func levelUpOverlay(level: Int, isPresented: Binding<Bool>) -> some View {
        ZStack {
            self
            if isPresented.wrappedValue {
                LevelUpOverlay(newLevel: level, isPresented: isPresented)
                    .zIndex(999)
                    .transition(.opacity)
            }
        }
    }
}
