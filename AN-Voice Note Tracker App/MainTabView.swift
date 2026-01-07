//
//  MainTabView.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Kumar Choubisa on 14/10/25.
//

import SwiftUI

struct MainTabView: View {
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @State private var selectedTabBar = 0
   
//    @State var showTabView = false
    var body: some View {
        Group{
            if hasCompletedOnboarding{
                TabView(selection: $selectedTabBar){
                    Tab("Home",systemImage: "house", value: 0){
                        //if @iOS26
                        if #available(iOS 26.0, *) {
                            HomeView()
                        } else {
                            // Fallback on earlier versions
                            MainView()
                        }
                    }
                    Tab("Notes",systemImage: "text.document.fill", value: 1){
                        AllNotesUI()
//                        EmptyNoteView()
                    }
                    Tab("Settings",systemImage: "gear",value: 2){
                        SettingView()
                    }
                }
                .tint(.themecolor)
            }else{
//                SplashScreenView(showTabView: $showTabView)
//                SplashScreenView()
                OnboardingView()
            }
            
        }
    }
    
}

#Preview {
    MainTabView()
}
