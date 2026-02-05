import SwiftUI

struct SplashView: View {
    @State private var isActive = false
    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.8

    var body: some View {
        if isActive {
            ContentView()
        } else {
            VStack(spacing: 16) {
                Image(systemName: "video.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .foregroundStyle(.blue)

                Text("LiteVideo")
                    .font(.largeTitle)
                    .fontWeight(.bold)
            }
            .opacity(opacity)
            .scaleEffect(scale)
            .onAppear {
                withAnimation(.easeOut(duration: 0.8)) {
                    opacity = 1.0
                    scale = 1.0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    withAnimation {
                        isActive = true
                    }
                }
            }
        }
    }
}

#Preview {
    SplashView()
}
