import SwiftUI

struct UsageBarView: View {
    let percentage: Double
    let color: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: Theme.barHeight / 2)
                    .fill(Color.gray.opacity(0.15))

                RoundedRectangle(cornerRadius: Theme.barHeight / 2)
                    .fill(
                        LinearGradient(
                            colors: [color.opacity(0.7), color],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(0, geo.size.width * min(percentage, 100) / 100))
                    .animation(.easeInOut(duration: 0.4), value: percentage)
            }
        }
        .frame(height: Theme.barHeight)
    }
}
