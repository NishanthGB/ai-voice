//
//  HomeViewModel.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 16/11/25.
//

import Foundation
import AVFoundation
import SwiftUI
import Speech

@available(iOS 26.0, *)
extension HomeView{
   
   
    @available(iOS 26.0, *)
    @Observable
    class HomeViewModel{
        
        //SpeechTranscriber
//        var story: Story
//        let transCriptionService = TranscriptionService()
        var isSpeechTranscriberSupported: Bool = false
        let noteItem: NoteItem
       
        let speechTranscriber: SpokenWordTranscriber
        var recorder: Recorder
        var speechTimer = SpeechTimer()
        var notesCount = 0
        var isRecording = false
        var isPlaying = false
        var showDiscard = false
        var downloadProgress = 0.0
        var currentPlaybackTime = 0.0
        var showProgressView = false
        var saveNoteResponseAlert = false
        //notes Detail
        var aiSummary = ""
        var title = ""
        var summary = ""
        var action_items: [String] = [""]
        var saveResponseAlertMessage = "Note Saved Successfully"
        var showTranscript = false
        var transcript = ""
        var showRetry = false
        var errorMessage = ""
        var showErrorAlert = false
        var recordingErrorAlertMessage = ""
        var showRecordingErrorAlert = false
        var correctTranscription = ""
       var sFSpeechRecognizerTranscription = ""
        init() {
            // Create local temporaries first to avoid using `self` before initialization completes
           
            let localNoteItem = NoteItem()
            let localTranscriber = SpokenWordTranscriber(noteItem: .constant(localNoteItem))
            let localRecorder = Recorder(transcriber: localTranscriber, noteItemm: .constant(localNoteItem))

            // Assign to stored properties
            self.noteItem = localNoteItem
            self.speechTranscriber = localTranscriber
            self.recorder = localRecorder
        }
        
//        func detectSpeechTranscriberSupport() {
//            print("detectSpeech function calling")
//               guard #available(iOS 26, *) else {
//                   isSpeechTranscriberSupported = false
//                   return
//               }
//       print("64 iOS 26 availibility checking")
//               // Runtime check using SFSpeechRecognizer (device + locale)
//               let currentLocale = Locale.current
//           
//               // Check if the current locale is among supported locales
//               let isLocaleSupported = SFSpeechRecognizer.supportedLocales().contains { $0.identifier == currentLocale.identifier }
//            print("70 SpeechTranscriber availibity checking")
//               if isLocaleSupported, let recognizer = SFSpeechRecognizer(locale: currentLocale) {
//                   // Also ensure the recognizer is currently available (device conditions)
//                   isSpeechTranscriberSupported = recognizer.isAvailable
//                   print("74 recognizer availibility checking")
//               } else {
//                   print("76 Not availible")
//                   isSpeechTranscriberSupported = false
//               }
//           }
        func detectSpeechTranscriberSupport() {
            print("🔍 detectSpeechTranscriberSupport called")

            // Default
            isSpeechTranscriberSupported = false

            guard #available(iOS 26, *) else {
                print("❌ iOS < 26")
                return
            }

            Task {
                // Use EXACT same locale as SpokenWordTranscriber
                let locale = Locale(
                    components: .init(
                        languageCode: .english,
                        script: nil,
                        languageRegion: .unitedStates
                    )
                )

                do {
                    print("🔍 Checking SpeechTranscriber support for locale: \(locale.identifier(.bcp47))")

                    // 1️⃣ Supported locales check
                    let supportedLocales = await SpeechTranscriber.supportedLocales
                    let isSupported = supportedLocales
                        .map { $0.identifier(.bcp47) }
                        .contains(locale.identifier(.bcp47))

                    guard isSupported else {
                        print("❌ Locale NOT supported by SpeechTranscriber")
                        await MainActor.run {
                            self.isSpeechTranscriberSupported = false
                        }
                        return
                    }

                    print("✅ Locale supported")

                    // 2️⃣ Installed check
                    let installedLocales = Set(await SpeechTranscriber.installedLocales)
                    let isInstalled = installedLocales
                        .map { $0.identifier(.bcp47) }
                        .contains(locale.identifier(.bcp47))

                    // 3️⃣ Download if needed
                    if !isInstalled {
                        print("⬇️ Model not installed, attempting download")

                        let transcriber = SpeechTranscriber(
                            locale: locale,
                            transcriptionOptions: [],
                            reportingOptions: [],
                            attributeOptions: []
                        )

                        if let downloader = try await AssetInventory.assetInstallationRequest(
                            supporting: [transcriber]
                        ) {
                            try await downloader.downloadAndInstall()
                        }
                    }

                    // ✅ If we reached here → model is usable
                    print("🎉 SpeechTranscriber READY")
                    await MainActor.run {
                        self.isSpeechTranscriberSupported = true
                    }

                } catch {
                    print("❌ SpeechTranscriber setup failed:", error)
                    await MainActor.run {
                        self.isSpeechTranscriberSupported = false
                    }
                }
            }
        }


        
        //cancel Trnascription Discard
        func cancelTranscriptionDiscard(){
            withAnimation{
                showDiscard = false
            }
        }
        
        //showDiscardAlert
        func showDiscardAlert(){
            withAnimation{
                showDiscard = true
            }
        }
        //delete Transcription Discard
        func deleteTranscriptionDiscard() {
            withAnimation{
                title = ""
                summary = ""
                showTranscript = false
                showProgressView = false
                
            }
            speechTranscriber.finalizedTranscript = ""
            speechTranscriber.volatileTranscript = ""
                
            
        }
        
        //save Response
        func saveNoteResponseSuccessFull()  {
            withAnimation{
                showProgressView = false
                showTranscript = false
                speechTranscriber.finalizedTranscript = ""
                speechTranscriber.volatileTranscript = ""
            }
            
        }
        
        //Recording functions
        func startRecording() async{
            do {
                try await recorder.record()
                print("211: \(recorder.showMicPermissionAlert)")
            } catch {
                print("213: \(recorder.showMicPermissionAlert)")
                showRecordingErrorAlert = true
                recordingErrorAlertMessage = "1.\(speechTranscriber.audioAlertMessage ) 2.could not record: \(error)"
                print("could not record: \(error)")
            }
        }
        
        func stopRecording() async{
            do {
                try await recorder.stopRecording()
            } catch {
               
                print("could not stop recording: \(error)")
            }
        }
        
        func waitForFinalTranscript(timeout: Int = 1) async {
            let deadline = Date().addingTimeInterval(TimeInterval(timeout))
            while Date() < deadline {
                if !speechTranscriber.finalizedTranscript.characters.isEmpty { break }
                try? await Task.sleep(nanoseconds: 200 * 1_000_000)  // 200 ms
            }
        }
       
        func summaryResponseForSFRecognizer(_ transcript: String) async {
            print("🥹🥹🥹🥹🥹🥹🥹🥹🥹124 summaryResponseForSFRecognizer: \(transcript)")
            showProgressView = true
            showRetry = false
            showErrorAlert = false
            errorMessage = ""

            do {
                
                let response = try await withTimeout(seconds: 45) {
                    print("144 calling")
                    return try await APIClient.shared.generateSummary(for: transcript)
                }

                await MainActor.run {
                    print("138 response:\(response)")
                    self.title = response.title ?? ""
                    self.summary = response.summary ?? ""
                    self.correctTranscription = response.corrected_transcript ?? ""
                    self.action_items = response.action_items
                    self.showTranscript = true
                    self.showProgressView = true
                }
//                self.showTranscript = true
//                self.showProgressView = true
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.showRetry = true
                    self.showErrorAlert = true   // SHOW ALERT HERE
                }
            }
        }

        //new code here
        func summaryResponseForTranscription() async {

               showProgressView = true
               showRetry = false
               showErrorAlert = false
               errorMessage = ""

               let finalized = String(speechTranscriber.finalizedTranscript.characters)
               let volatile = String(speechTranscriber.volatileTranscript.characters)
              transcript = finalized + volatile
               do {
                   
                   let response = try await withTimeout(seconds: 45) {
                       print("144 calling")
                       return try await APIClient.shared.generateSummary(for: self.transcript)
                   }

                   await MainActor.run {
                       self.title = response.title ?? ""
                       self.summary = response.summary ?? ""
                       self.correctTranscription = response.corrected_transcript ?? ""
                       self.action_items = response.action_items
                       self.showTranscript = true
                       self.showProgressView = true
                   }

               } catch {
                   await MainActor.run {
                       self.errorMessage = error.localizedDescription
                       self.showRetry = true
                       self.showErrorAlert = true   // SHOW ALERT HERE
                   }
               }
           }

           func retrySummaryRequest() async {
               await MainActor.run {
                   showRetry = false
                   showErrorAlert = false
                   showProgressView = true
                   errorMessage = ""
               }
               await summaryResponseForTranscription()
           }
        //save Note Response
        func saveNoteResponse() async {
            //isSpeechTranscriberSupported
            var saveNoteTranscription = ""
            if isSpeechTranscriberSupported{
                saveNoteTranscription = correctTranscription
            }else{
//                saveNoteTranscription = sFSpeechRecognizerTranscription
                saveNoteTranscription = correctTranscription
            }
            do{
                let saveNoteResponse = try await AIServiceHelper.shared.saveNote(title:title, transcript: saveNoteTranscription, summary: summary,actionItems: action_items,userId: "tester")
                if saveNoteResponse.message != nil{
                 saveNoteResponseAlert = true
                }
                print("121 saveNoteResponse: \(saveNoteResponse)")
            }catch{
                print("Error: \(error.localizedDescription)")
            }
            UserManager.shared.saveNote(title: title, summary: summary, transcription: saveNoteTranscription, actionItems: action_items)
        }
        
        func handleRecordingButtonTap() {
            isRecording.toggle()
        }
        func handlePlayButtonTap() {
            isPlaying.toggle()
        }
        
        func formatTime(_ interval: TimeInterval) -> String {
                let seconds = Int(interval) % 60
                let minutes = Int(interval) / 60
                return String(format: "%02d:%02d", minutes, seconds)
            }
//        func handlePlayback() {
//            guard story.url != nil else {
//                return
//            }
//
//            if isPlaying {
//                recorder.playRecording()
////                timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { timer in
////                    currentPlaybackTime = recorder.playerNode?.currentTime ?? 0.0
////                }
//            } else {
//                recorder.stopPlaying()
//                currentPlaybackTime = 0.0
////                timer = nil
//            }
//        }
        
       //Heightlight texted
        func shouldBeHighlighted(attributedStringRun: AttributedString.Runs.Run) -> Bool {
            guard isPlaying else { return false }
            let start = attributedStringRun.audioTimeRange?.start.seconds
            let end = attributedStringRun.audioTimeRange?.end.seconds
            guard let start, let end else {
                return false
            }
            
            if end < currentPlaybackTime { return false }
            
            if start < currentPlaybackTime, currentPlaybackTime < end {
                return true
            }
            
            return false
        }
        func attributedStringWithCurrentValueHighlighted(attributedString: AttributedString) -> AttributedString {
            var copy = attributedString
            copy.runs.forEach { run in
                if shouldBeHighlighted(attributedStringRun: run) {
                    let range = run.range
                    copy[range].backgroundColor = .mint.opacity(0.2)
                }
            }
            return copy
        }
    }
}

