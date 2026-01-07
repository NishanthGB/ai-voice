//
//  SpeakerView.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 16/11/25.
//

import SwiftUI

@available(iOS 26.0, *)
struct SpeakerView: View {
    @State var audio = AudioLevelManager()
    @Bindable var homeViewModel: HomeView.HomeViewModel
    func openAppSettings() {
        if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsURL)
        }
    }
    var body: some View {
           
//                liveRecordingView
//                    .frame(height:100)
            ZStack {

                       // ✅ Animated Outer Pulse (Google Translate style)
                       Circle()
                           .strokeBorder(Color.themecolor!, lineWidth: 3)
                           .frame(width: 80 + CGFloat(audio.level * 70),
                                  height: 80 + CGFloat(audio.level * 70))
                           .animation(.easeOut(duration: 0.12), value: audio.level)

                       // ✅ Your Mic UI (Unchanged)
                       Image(systemName: "rectangle.fill")
                           .foregroundStyle(.white)
                           .padding()
                           .clipShape(.circle)
                           .padding()
                           .overlay {
                               Circle()
                                   .strokeBorder(.white, style: StrokeStyle(lineWidth: 4))
                           }
                           .clipShape(.circle)
                           .padding()
                           .background(Color.themecolor)
                           .clipShape(.circle)
                   }
                   .onAppear {
                       audio.start()
                       homeViewModel.speechTimer.start()
                   }
//                   .alert(
//                       "Microphone Permission Required",
//                       isPresented: $homeViewModel.recorder.showMicPermissionAlert
//                   ) {
//                       Button("Open Settings") {
//                           openAppSettings()
//                       }
//
//                       Button("Cancel", role: .cancel) {
//                       }
//                   } message: {
//                       Text("Audio recording permission is required to use this feature. Please enable microphone access in Settings.")
//                   }
        
    }
    @ViewBuilder
    var liveRecordingView: some View {
        Group {
            if #available(iOS 26.0, *),
               let transcriber = homeViewModel.speechTranscriber as? SpokenWordTranscriber {

                Text(
                    String(transcriber.finalizedTranscript.characters) +
                    String(transcriber.volatileTranscript.characters)
                )
                .font(.title3)
                .frame(maxWidth: .infinity, alignment: .leading)

            } else {
                EmptyView()
            }
        }
    }

}

//#Preview {
//    SpeakerView()
//}
