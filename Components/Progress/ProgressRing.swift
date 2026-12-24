import SwiftUI

/// Circular progress ring — animated, gradient-filled.
struct ProgressRing: View {
    let progress: Double          // 0.0 – 1.0
    let lineWidth: CGFloat
    let color: Color
    var showPercentage: Bool = false
    var size: CGFloat = 56

    @State private var animatedProgress: Double = 0

    var body: some View {
        ZStack {
            // Track
            Circle()
                .stroke(color.opacity(0.12), lineWidth: lineWidth)

            // Progress arc
            Circle()
                .trim(from: 0, to: animatedProgress)
                .stroke(
                    LinearGradient(
                        colors: [color, color.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(0.3), radius: 4, y: 2)

            // Label
            if showPercentage {
                Text("\(Int(animatedProgress * 100))%")
                    .font(.system(size: size * 0.22, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(color)
            }
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(ChronicleAnimations.springLarge.delay(0.1)) {
                animatedProgress = min(max(progress, 0), 1)
            }
        }
        .onChange(of: progress) { _, new in
            withAnimation(ChronicleAnimations.spring) {
                animatedProgress = min(max(new, 0), 1)
            }
        }
    }
}

// MARK: - Stat Ring (large version with central text slot)
struct StatRing<Center: View>: View {
    let progress: Double
    let lineWidth: CGFloat
    let color: Color
    let center: Center

    init(
        progress: Double,
        lineWidth: CGFloat = 8,
        color: Color,
        @ViewBuilder center: () -> Center
    ) {
        self.progress  = progress
        self.lineWidth = lineWidth
        self.color     = color
        self.center    = center()
    }

    @State private var animated: Double = 0

    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.1), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: animated)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(ChronicleAnimations.springLarge, value: animated)

            center
        }
        .onAppear { animated = min(max(progress, 0), 1) }
        .onChange(of: progress) { _, v in animated = min(max(v, 0), 1) }
    }
}
