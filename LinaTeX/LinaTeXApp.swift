import SwiftUI

@main
struct LinaTeXApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @State private var showSplash = true
    @AppStorage("hasLaunchedBefore") private var hasLaunchedBefore = false

    private var isUITest: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.environment["LINATEX_UI_TEST_SUITE"]?.hasPrefix("LinaTeX-UITest-") == true
        #else
        return false
        #endif
    }

    private var useLargeTestText: Bool {
        #if DEBUG
        return isUITest && ProcessInfo.processInfo.environment["LINATEX_UI_TEST_LARGE_TEXT"] == "1"
        #else
        return false
        #endif
    }

    private var useMaximumTestText: Bool {
        #if DEBUG
        return isUITest && ProcessInfo.processInfo.environment["LINATEX_UI_TEST_LARGE_TEXT"] == "maximum"
        #else
        return false
        #endif
    }

    var body: some Scene {
        WindowGroup {
            if isUITest {
                if useMaximumTestText {
                    ContentView().environment(\.dynamicTypeSize, .accessibility5)
                } else if useLargeTestText {
                    ContentView().environment(\.dynamicTypeSize, .accessibility3)
                } else {
                    ContentView()
                }
            } else if showSplash && !hasLaunchedBefore {
                SplashScreenView()
                    .onAppear {
                        hasLaunchedBefore = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            withAnimation(.easeInOut(duration: 0.5)) {
                                showSplash = false
                            }
                        }
                    }
            } else {
                ContentView()
                    .onAppear { showSplash = false }
            }
        }
    }
}

class AppDelegate: NSObject, UIApplicationDelegate {
    static var orientationLock = UIInterfaceOrientationMask.portrait

    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        return AppDelegate.orientationLock
    }
}
