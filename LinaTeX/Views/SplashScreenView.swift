import SwiftUI

struct SplashScreenView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ModernTheme.terminalInk.ignoresSafeArea()

            VStack(spacing: 20) {
                Spacer(minLength: 12)

                Image(systemName: "terminal.fill")
                    .font(.system(size: 54, weight: .bold, design: .monospaced))
                    .foregroundColor(ModernTheme.terminalMint)
                    .frame(width: 112, height: 112)
                    .background(
                        RoundedRectangle(cornerRadius: 24)
                            .strokeBorder(ModernTheme.terminalMint.opacity(0.45), lineWidth: 1)
                    )
                    .accessibilityHidden(true)

                VStack(spacing: 8) {
                    Text("LinaTeX")
                        .font(.system(.largeTitle, design: .monospaced).weight(.heavy))
                        .foregroundColor(.white)
                        .accessibilityAddTraits(.isHeader)
                        .minimumScaleFactor(0.65)

                    Text("Linuxを、手を動かしながら学ぶ。")
                        .font(.subheadline)
                        .foregroundColor(ModernTheme.terminalSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 12)

                VStack(spacing: 8) {
                    if !reduceMotion {
                        ProgressView()
                            .tint(ModernTheme.terminalMint)
                            .accessibilityHidden(true)
                    }
                    Text("読み込み中")
                        .font(.caption)
                        .foregroundColor(ModernTheme.terminalSecondary)
                }
                .padding(.bottom, 32)
            }
            .padding(.horizontal, 24)
        }
    }
}

#Preview {
    SplashScreenView()
}
