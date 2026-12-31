import SwiftUI

struct Launch: View {
    @State private var progress: CGFloat = 0
    @State private var done = false
    var body: some View {
        ZStack {
            Root()
            if !done {
                ZStack {
                    Color.black.ignoresSafeArea()
                    VStack(spacing: 28) {
                        Image("logo").resizable().frame(width: 84, height: 84).cornerRadius(16)
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.12))
                            Capsule().fill(purple).frame(width: 220 * progress)
                        }.frame(width: 220, height: 4)
                        Text("Flarial M").font(.title3).foregroundColor(.white)
                    }
                }.transition(.opacity)
            }
        }
        .task {
            withAnimation(.easeInOut(duration: 1.6)) { progress = 1 }
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            withAnimation(.easeOut(duration: 0.3)) { done = true }
        }
    }
}
