import SwiftUI

struct AirplaneView: View {
    let meetingTitle: String
    let minutesUntil: Int
    let flightDuration: Double

    @State private var xOffset: CGFloat
    @State private var opacity: Double = 1.0

    private var screenWidth: CGFloat { NSScreen.main?.frame.width ?? 1_440 }
    private var displayTitle: String {
        guard meetingTitle.count > 38 else { return meetingTitle }
        return String(meetingTitle.prefix(35)) + "..."
    }
    private var bannerText: String { "\(displayTitle) in \(minutesUntil) min" }
    private var bannerWidth: CGFloat {
        min(max(CGFloat(bannerText.count) * 15 + 110, 440), screenWidth * 0.58)
    }

    init(meetingTitle: String, minutesUntil: Int, flightDuration: Double) {
        self.meetingTitle   = meetingTitle
        self.minutesUntil   = minutesUntil
        self.flightDuration = flightDuration
        _xOffset = State(initialValue: -1_050)   // start fully off-left
    }

    var body: some View {
        HStack(spacing: -18) {
            ZStack {
                Image("banner")
                    .resizable()
                    .frame(width: bannerWidth, height: 76)

                Text(bannerText)
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.45), radius: 1, x: 0, y: 1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .padding(.horizontal, 34)
                    .frame(width: bannerWidth, height: 76)
            }

            // Custom airplane asset — drawn behind the banner so the rope tucks under
            Image("airplane")
                .resizable()
                .scaledToFit()
                .frame(width: 220, height: 220)
                .zIndex(-1)
        }
        .fixedSize()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .offset(x: xOffset)
        .opacity(opacity)
        .onAppear {
            withAnimation(.linear(duration: flightDuration)) {
                xOffset = screenWidth + 50   // end fully off-right
            }
            // Fade out in the last half-second
            DispatchQueue.main.asyncAfter(deadline: .now() + flightDuration - 0.6) {
                withAnimation(.easeIn(duration: 0.6)) {
                    opacity = 0
                }
            }
        }
    }
}

#Preview {
    AirplaneView(meetingTitle: "Weekly Standup", minutesUntil: 5, flightDuration: 14)
        .frame(width: 1000, height: 100)
        .background(Color.gray.opacity(0.2))
}
