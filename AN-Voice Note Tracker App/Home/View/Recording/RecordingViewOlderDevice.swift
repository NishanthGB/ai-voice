//
//  RecordingViewOlderDevice.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 17/12/25.
//

import SwiftUI

struct RecordingViewOlderDevice: View {
    @Bindable var mainViewModel: MainViewModel
    var body: some View {
        Group{
            VStack{
                Spacer()
                //Speaker View
                Button {
                    mainViewModel.showProgressView = true
                    mainViewModel.isRecording = false
                    mainViewModel.speechTimer.stop()

                    Task {
                        if mainViewModel.isSpeechTranscriberSupported {
                            do {
                                // Try SpeechTranscriber first
                                print("26 🤥🤥🤥🤥🤥🤥🤥🤥🤥SpeechTranscriberSupport")
//                                try await mainViewModel.waitForFinalTranscript(timeout: 1)
//                                await mainViewModel.summaryResponseForTranscription()
                                
                            } catch {
                                // 🔁 FALLBACK (iPhone 11 / 12 issue)
                                if let transcript = await AudioManager.shared.stopRecordingAndTranscribe() {
                                    mainViewModel.sFSpeechRecognizerTranscription = transcript
                                    await mainViewModel.summaryResponseForSFRecognizer(transcript)
                                }
                            }
                        } else {
                            // Direct fallback for unsupported devices
                            if let transcript = await AudioManager.shared.stopRecordingAndTranscribe() {
                                print(" 40 😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫SpeechTranscribe Not Support")
                                mainViewModel.sFSpeechRecognizerTranscription = transcript
                                await mainViewModel.summaryResponseForSFRecognizer(transcript)
                            }
                        }
                    }

                } label: {
                    if mainViewModel.isRecording {
                        SpeakerViewOlderDevice()
                    }
                }
            //Microphone View
                Button {
                    mainViewModel.isRecording = true
                    mainViewModel.speechTimer.start()

                    if !mainViewModel.isSpeechTranscriberSupported {
                        print(" 58 ------ 😵‍💫😵‍💫😵‍💫😵‍💫😵‍💫SpeechTranscribe Not Support")
                        AudioManager.shared.startRecording()
                    }

                } label: {
                    if !mainViewModel.isRecording {
                       MicrophoneViewOlderDevice(mainViewModel: mainViewModel)
                    }
                }
                Spacer()
              TimerViewOlderDevice(mainViewModel: mainViewModel)

            }
            .onAppear {
               mainViewModel.detectSpeechTranscriberSupport()
            }

        }
    }
}

//#Preview {
//    RecordingViewOlderDevice()
//}
