import SwiftUI
import UIKit
import GoogleMobileAds

// Use only test ads in development; keep the existing production ID for signed device releases.
#if DEBUG
private let adUnitID = "ca-app-pub-3940256099942544/2435281174"
#else
private let adUnitID = "ca-app-pub-4859622277330192/4330175551"
#endif

struct AdBannerView: View {
    var body: some View {
        VStack(spacing: 0) {
            Divider().overlay(ModernTheme.border)
            #if targetEnvironment(simulator)
            // Never request live ads from simulator/test hosts.
            Text("広告プレビュー")
                .font(.caption)
                .foregroundStyle(ModernTheme.textSecondary)
                // The SDK banner has a fixed 50-point height. Match it in
                // previews even at the largest accessibility text setting.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(ModernTheme.bgCard)
            #else
            RealAdBannerView()
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(ModernTheme.bgCard)
            #endif
        }
    }
}

// MARK: - Real AdMob Banner

private struct RealAdBannerView: UIViewRepresentable {
    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        banner.rootViewController = UIApplication.shared
            .connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .rootViewController
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}
}
