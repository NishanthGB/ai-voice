//
//  AN_Voice_Note_Tracker_AppApp.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Kumar Choubisa on 14/10/25.
//

import SwiftUI
import SwiftData
import Firebase
import Clarity

class AppDelegate: NSObject, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {

        // Firebase
        FirebaseApp.configure()
        UserManager.shared.setupUser()
//        Now every install → unique user → Firebase synced
//        ✅ Survives reinstall (Keychain)

        // Microsoft Clarity
//        let clarityConfig = ClarityConfig(
//            projectId: "u27rlbqybn",
//            logLevel: .verbose   // use .verbose only in debug
//        )
//        ClaritySDK.initialize(config: clarityConfig)

        return true
    }
}

@main
struct AN_Voice_Note_Tracker_AppApp: App {
    @Environment(\.colorScheme) var colorScheme
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @AppStorage("appTheme") var appTheme: AppTheme = .system
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @AppStorage("isPremiumUser") var isPremiumUser: Bool = false
    @State private var showPaywall: Bool = false
//    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
        MainTabView()
//                .background(colorScheme == .dark ? Color(red: 28/255.0, green: 28/255.0, blue: 30/255.0)
//: Color.white)
                .preferredColorScheme(colorSchemeFor(appTheme))
                .onAppear {
                    // decide to show paywall immediately after onboarding
                        if hasCompletedOnboarding && !isPremiumUser {
                                showPaywall = true
                        }
                    }
                .fullScreenCover(isPresented: $showPaywall) {
                        PaywallView(isPresented: $showPaywall)
                    }
//                .onChange(of: scenePhase) { phase in
//                                    if phase == .background {
//                                        AppLifecycleObserver.shared.appMovedToBackground()
//                                    }
//                                }
        }
        .modelContainer(for: Notes.self)
    }
    
    private func colorSchemeFor(_ theme: AppTheme) -> ColorScheme? {
        switch theme {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

enum AppTheme: String, CaseIterable {
    case system
    case light
    case dark
}

