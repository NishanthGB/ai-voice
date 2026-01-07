//
//  MicrophoneViewOlderDevice.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 17/12/25.
//

import SwiftUI

struct MicrophoneViewOlderDevice: View {
    @Bindable var mainViewModel: MainViewModel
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
            mainViewModel.speechTimer.reset()
        }
    }
}
//#Preview {
//    MicrophoneViewOlderDevice()
//}
