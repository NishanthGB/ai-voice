//
//  RecordingView.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 16/11/25.
//

import SwiftUI

@available(iOS 26.0, *)
struct RecordingView: View {
    @Bindable var homeViewModel: HomeView.HomeViewModel
    var body: some View {
        Group{
            VStack{
                Spacer()
                //Speaker View
                Button {
                    homeViewModel.showProgressView = true
                    homeViewModel.isRecording = false
                    homeViewModel.speechTimer.stop()

                    Task {
                        if homeViewModel.isSpeechTranscriberSupported {
                            do {
                                // Try SpeechTranscriber first
                                print("26 🤥🤥🤥🤥🤥🤥🤥🤥🤥SpeechTranscriberSupport")
                                try await homeViewModel.waitForFinalTranscript(timeout: 1)
                                await homeViewModel.summaryResponseForTranscription()
                                
                            } catch {
                                // 🔁 FALLBACK (iPhone 11 / 12 issue)
                                if let transcript = await AudioManager.shared.stopRecordingAndTranscribe() {
                                    homeViewModel.sFSpeechRecognizerTranscription = transcript
                                    await homeViewModel.summaryResponseForSFRecognizer(transcript)
                                }
                            }
                        } else {
                            // Direct fallback for unsupported devices
                            if let transcript = await AudioManager.shared.stopRecordingAndTranscribe() {
                                print(" 40 😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫SpeechTranscribe Not Support")
                                homeViewModel.sFSpeechRecognizerTranscription = transcript
                                await homeViewModel.summaryResponseForSFRecognizer(transcript)
                            }
                        }
                    }

                } label: {
                        if homeViewModel.isSpeechTranscriberSupported && homeViewModel.isRecording && homeViewModel.recorder.micPermissionGranted{
                            SpeakerView(homeViewModel: homeViewModel)
                        }else{
                            if !homeViewModel.isSpeechTranscriberSupported && homeViewModel.isRecording && AudioManager.shared.recorder.micPermissionGranted{
                                SpeakerView(homeViewModel: homeViewModel)
                            }
                        }
                    
//                    if homeViewModel.isSpeechTranscriberSupported{
//                        if homeViewModel.isRecording && homeViewModel.recorder.micPermissionGranted{
//                            SpeakerView(homeViewModel: homeViewModel)
//                        }
//                    }
                    
                }
            //Microphone View
                Button {
                    homeViewModel.isRecording = true
//                    if homeViewModel.recorder.micPermissionGranted{
//                        homeViewModel.speechTimer.start()
//                    }
                    if !homeViewModel.isSpeechTranscriberSupported {
                        print(" 60 ------ 😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫SpeechTranscribe Not Support")
                        AudioManager.shared.startRecording()
                    }


                } label: {
                    if !homeViewModel.isRecording {
                        MicrophoneView(homeViewModel: homeViewModel)
                    }
                }
                Spacer()
               TimerView(homeViewModel: homeViewModel)

            }
            .onAppear {
                homeViewModel.detectSpeechTranscriberSupport()
            }
           
        }
    }
    
}

//#Preview {
//    RecordingView()
//}



//func saveRecordingToDesktop(tempURL: URL) {
//    #if targetEnvironment(simulator)
//    // In iOS Simulator, write to the host macOS Desktop using SIMULATOR_HOST_HOME
//    if let hostHome = ProcessInfo.processInfo.environment["SIMULATOR_HOST_HOME"] {
//        let desktopURL = URL(fileURLWithPath: hostHome)
//            .appendingPathComponent("Desktop")
//            .appendingPathComponent("recording.m4a")
//        do {
//            if FileManager.default.fileExists(atPath: desktopURL.path) {
//                try FileManager.default.removeItem(at: desktopURL)
//            }
//            try FileManager.default.copyItem(at: tempURL, to: desktopURL)
//            print("Saved to Desktop → \(desktopURL)")
//        } catch {
//            print("Error saving to Desktop:", error)
//        }
//    } else {
//        print("SIMULATOR_HOST_HOME not found. Falling back to Documents directory.")
//        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
//        let dest = docs.appendingPathComponent("recording.m4a")
//        do {
//            if FileManager.default.fileExists(atPath: dest.path) {
//                try FileManager.default.removeItem(at: dest)
//            }
//            try FileManager.default.copyItem(at: tempURL, to: dest)
//            print("Saved to Documents → \(dest)")
//        } catch {
//            print("Error saving to Documents:", error)
//        }
//    }
//    #else
//    // On device, save within the app's Documents directory
//    let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
//    let dest = docs.appendingPathComponent("recording.m4a")
//    do {
//        if FileManager.default.fileExists(atPath: dest.path) {
//            try FileManager.default.removeItem(at: dest)
//        }
//        try FileManager.default.copyItem(at: tempURL, to: dest)
//        print("Saved to Documents → \(dest)")
//    } catch {
//        print("Error saving to Documents:", error)
//    }
//    #endif
//}
