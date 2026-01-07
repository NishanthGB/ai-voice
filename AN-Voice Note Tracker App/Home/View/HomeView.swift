//
//  HomeView.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Kumar Choubisa on 14/10/25.
//

import SwiftUI
//import TimerKit
import AVFoundation
//import TranscriptionKit
import StoreKit
@available(iOS 26.0, *)
struct HomeView: View {
    
    @State var homeViewModel = HomeView.HomeViewModel()
//    @AppStorage("notesCount") var notesCount = 0
    @State var audioManager = AudioManager.shared
    var body: some View {
        NavigationStack{
            VStack{
                HeaderView(homeViewModel: homeViewModel)
                if homeViewModel.showProgressView && !homeViewModel.showTranscript{
                  ProgressViewUI(homeViewModel: homeViewModel)
                       
                }else if homeViewModel.showProgressView && homeViewModel.showTranscript{
                   TranscriptionView(homeViewModel: homeViewModel)

               }else{
                   RecordingView(homeViewModel: homeViewModel)
                  }
            }
            .padding(.vertical)
            .alert("Error",isPresented: $homeViewModel.showRecordingErrorAlert){
                Button("Ok"){}
            } message: {
                Text(homeViewModel.recordingErrorAlertMessage)
            }
            .onAppear {
                homeViewModel.detectSpeechTranscriberSupport()
            }

        }
        .alert(
            "Microphone Permission Required",
            isPresented: $homeViewModel.recorder.showMicPermissionAlert
        ) {
            Button{
                openAppSettings()
            } label: {
                Text("Open Settings")
                   
            }
           
            Button(role: .cancel) {
            } label: {
                Text("Cancel")
                    .foregroundStyle(.black)
            }.foregroundStyle(.black)
        } message: {
            Text("Audio recording permission is required to use this feature. Please enable microphone access in Settings.")
        }
        .alert(
            "Speech Recognition Disabled",
            isPresented: $audioManager.transcriber.showSpeechPermissionAlert
        ) {
            Button("Open Settings") {
                openAppSettings()
            }

            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Please enable Speech Recognition permission from Settings to use this feature.")
        }


        .onChange(of: homeViewModel.isRecording) { oldValue, newValue in
            guard newValue != oldValue else { return }

            // 🔒 Run ONLY for iOS 26 + SpeechTranscriber supported
            guard homeViewModel.isSpeechTranscriberSupported else {
                return
            }
            print("50 🫡🫡🫡🫡🫡🫡🫡🫡 calling ")
            if newValue == true {
                Task {
                    await homeViewModel.startRecording()
                }
            } else {
                Task {
                    await homeViewModel.stopRecording()
                }
            }
        }

    }
    func openAppSettings() {
        if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsURL)
        }
    }
}

#Preview {
    if #available(iOS 26.0, *) {
        HomeView()
    } else {
        // Fallback on earlier versions
    }
}

