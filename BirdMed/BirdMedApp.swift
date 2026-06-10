import SwiftUI

// MARK: - App ViewModel
final class AppViewModel: ObservableObject {
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @AppStorage("appTheme")              var appTheme: String = "system"
    @AppStorage("temperatureUnit")       var temperatureUnit: String = "Celsius"
    @AppStorage("weightUnit")            var weightUnit: String = "kg"
    @AppStorage("language")             var language: String = "English"
    @AppStorage("dailyCareNotif")        var dailyCareNotif: Bool = true
    @AppStorage("healthCheckNotif")      var healthCheckNotif: Bool = true
    @AppStorage("lowStockNotif")         var lowStockNotif: Bool = false
    @AppStorage("notifHour")             var notifHour: Int = 8
    @AppStorage("notifMinute")           var notifMinute: Int = 0
    @AppStorage("farmName")              var farmName: String = "My Farm"

    var colorScheme: ColorScheme? {
        switch appTheme {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil
        }
    }
}

// MARK: - Entry Point
@main
struct BirdMedApp: App {
    @StateObject private var appVM   = AppViewModel()
    @StateObject private var store   = DataStore.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appVM)
                .environmentObject(store)
                .preferredColorScheme(appVM.colorScheme)
        }
    }
}

// MARK: - Root Router
struct RootView: View {
    @EnvironmentObject var appVM: AppViewModel
    @State private var showSplash = true

    var body: some View {
        ZStack {
            if showSplash {
                SplashView(isVisible: $showSplash)
                    .transition(.opacity)
                    .zIndex(2)
            } else {
                if appVM.hasCompletedOnboarding {
                    MainTabView()
                        .transition(.opacity)
                } else {
                    OnboardingView()
                        .transition(.opacity)
                }
            }
        }
        .animation(.easeInOut(duration: 0.4), value: showSplash)
        .animation(.easeInOut(duration: 0.4), value: appVM.hasCompletedOnboarding)
    }
}
