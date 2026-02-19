import SwiftUI

struct UsageBarView: View {
    let percentage: Double
    let color: Color

    private let segmentCount = 20

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<segmentCount, id: \.self) { index in
                let threshold = Double(index + 1) / Double(segmentCount) * 100
                let isFilled = percentage >= threshold - (100 / Double(segmentCount) / 2)

                RoundedRectangle(cornerRadius: 1)
                    .fill(isFilled ? color : Theme.surfaceBorder)
                    .overlay(
                        isFilled
                            ? RoundedRectangle(cornerRadius: 1)
                                .stroke(color.opacity(0.3), lineWidth: 0.5)
                            : nil
                    )
            }
        }
        .frame(height: Theme.barHeight)
        .hudGlow(color, radius: 4)
        .animation(.easeInOut(duration: 0.4), value: percentage)
    }
}
