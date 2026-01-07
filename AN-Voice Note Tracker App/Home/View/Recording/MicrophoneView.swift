//
//  MicrophoneView.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 16/11/25.
//

import SwiftUI

@available(iOS 26.0, *)
struct MicrophoneView: View {
    @Bindable var homeViewModel: HomeView.HomeViewModel
    var body: some View {
       
        ZStack{
            Circle()
                   .frame(width: 168, height: 168)
                   .glassIfAvailable()

            Circle()
                .frame(width:130,height:130)
                .foregroundStyle(Color.themecolor ?? Color.yellow)
            Image(systemName: "microphone.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 63.55, height: 78)
                .foregroundStyle(.white)
        }
        .onAppear{
            homeViewModel.speechTimer.reset()
        }
        
    }
    

}

//#Preview {
//    MicrophoneView()
//}
