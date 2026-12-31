import SwiftUI

struct SplashView: View {
    @Binding var isPresented: Bool

    @State private var showPhrase = false
    @State private var showName = false
    @State private var showOrnament = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color("SplashTop"),
                    Color("SplashBottom")
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {
                Spacer()

                if showOrnament {
                    Image(systemName: "sparkles")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(Color("AccentGold"))
                        .transition(.opacity)
                }

                if showName {
                    Text("حَكِيم")
                        .font(.system(size: 54, weight: .semibold, design: .serif))
                        .foregroundStyle(Color("PrimaryText"))
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                if showPhrase {
                    Text("حَكِيمٌ فِي رِحَابِ الْقُرْآنِ الْكَرِيمِ")
                        .font(.system(size: 26, weight: .regular, design: .serif))
                        .foregroundStyle(Color("SecondaryText"))
                        .multilineTextAlignment(.center)
                        .lineSpacing(10)
                        .padding(.horizontal, 32)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                if showOrnament {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [.clear, Color("AccentGold").opacity(0.7), .clear],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 1)
                        .frame(maxWidth: 220)
                        .padding(.top, 8)
                        .transition(.opacity)
                }

                Spacer()
                Spacer()
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                showOrnament = true
            }
            withAnimation(.easeOut(duration: 0.9).delay(0.2)) {
                showName = true
            }
            withAnimation(.easeOut(duration: 1.0).delay(0.7)) {
                showPhrase = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                withAnimation(.easeInOut(duration: 0.6)) {
                    isPresented = false
                }
            }
        }
    }
}
