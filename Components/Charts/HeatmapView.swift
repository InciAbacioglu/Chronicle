import SwiftUI
import Charts

/// GitHub-style contribution heatmap built with SwiftUI geometry (no Swift Charts needed).
struct HeatmapView: View {

    /// Completion data keyed by day (startOfDay)
    let data: [Date: Double]   // value 0.0–1.0

    var color: Color = ChronicleColors.habits
    var weeks: Int = 20
    var cellSize: CGFloat = 12
    var cellSpacing: CGFloat = 3

    private var days: [Date] {
        let today    = Date.now.startOfDay
        let total    = weeks * 7
        return (0..<total).map {
            Calendar.current.date(byAdding: .day, value: -(total - 1 - $0), to: today)!
        }
    }

    private var columns: [[Date]] {
        stride(from: 0, to: days.count, by: 7).map { i in
            Array(days[i..<min(i + 7, days.count)])
        }
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: cellSpacing) {
                ForEach(columns, id: \.first) { col in
                    VStack(spacing: cellSpacing) {
                        ForEach(col, id: \.self) { day in
                            cell(for: day)
                        }
                    }
                }
            }
            .padding(.horizontal, ChronicleSpacing.xs)
        }
    }

    private func cell(for date: Date) -> some View {
        let value     = data[date.startOfDay] ?? 0
        let isFuture  = date > Date.now
        let isToday   = date.isToday

        return RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(cellColor(value: value, isFuture: isFuture))
            .frame(width: cellSize, height: cellSize)
            .overlay {
                if isToday {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .stroke(color, lineWidth: 1.5)
                }
            }
    }

    private func cellColor(value: Double, isFuture: Bool) -> Color {
        if isFuture { return color.opacity(0.04) }
        if value <= 0 { return color.opacity(0.08) }
        return color.opacity(0.15 + value * 0.85)
    }
}

// MARK: - Month labels header
struct HeatmapMonthLabels: View {
    var weeks: Int = 20
    var cellSize: CGFloat = 12
    var cellSpacing: CGFloat = 3

    private var months: [(String, Int)] {
        let today = Date.now.startOfDay
        let total = weeks * 7
        var result: [(String, Int)] = []
        var lastMonth = -1
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"

        for w in 0..<weeks {
            let dayIndex = (weeks - 1 - w) * 7
            let day = Calendar.current.date(byAdding: .day, value: -(dayIndex), to: today)!
            let month = Calendar.current.component(.month, from: day)
            if month != lastMonth {
                result.append((formatter.string(from: day), weeks - 1 - w))
                lastMonth = month
            }
        }
        return result
    }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(months, id: \.1) { label, col in
                Text(label)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.tertiary)
                    .offset(x: CGFloat(col) * (cellSize + cellSpacing))
                Spacer()
            }
        }
    }
}
