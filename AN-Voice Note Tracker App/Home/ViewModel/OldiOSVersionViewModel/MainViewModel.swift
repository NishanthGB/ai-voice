//
//  MainViewModel.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 17/12/25.
//

import Foundation
import AVFoundation
import SwiftUI
import Speech

@Observable
class MainViewModel{
       let transCriptionService = TranscriptionService()
        var isSpeechTranscriberSupported: Bool = false
        let noteItem: NoteItem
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
       var sFSpeechRecognizerTranscription = ""
    init(){
        let localNoteItem = NoteItem()
        self.noteItem = localNoteItem
    }
    //detect the SpeechTranscriber Support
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
//        speechTranscriber.finalizedTranscript = ""
//        speechTranscriber.volatileTranscript = ""
            
        
    }
    
    //save Response
    func saveNoteResponseSuccessFull()  {
        withAnimation{
            showProgressView = false
            showTranscript = false
//            speechTranscriber.finalizedTranscript = ""
//            speechTranscriber.volatileTranscript = ""
        }
        
    }
    
    //summary Responses For SFRecognizer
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
//                    self.showTranscript = true
//                    self.showProgressView = true
            }
            self.showTranscript = true
            self.showProgressView = true
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.showRetry = true
                self.showErrorAlert = true   // SHOW ALERT HERE
            }
        }
    }
    
    //retrySummary
    func retrySummaryRequest() async {
        await MainActor.run {
            showRetry = false
            showErrorAlert = false
            showProgressView = true
            errorMessage = ""
        }
//        await summaryResponseForSFRecognizer(<#T##transcript: String##String#>, )
    }
    
    //save Note Response
    func saveNoteResponse() async {
        do{
            let saveNoteResponse = try await AIServiceHelper.shared.saveNote(title:title, transcript: sFSpeechRecognizerTranscription, summary: summary,actionItems: action_items ,userId: "tester")
            if saveNoteResponse.message != nil{
             saveNoteResponseAlert = true
            }
            print("121 saveNoteResponse: \(saveNoteResponse)")
        }catch{
            print("Error: \(error.localizedDescription)")
        }
    }
    
    func formatTime(_ interval: TimeInterval) -> String {
            let seconds = Int(interval) % 60
            let minutes = Int(interval) / 60
            return String(format: "%02d:%02d", minutes, seconds)
        }
}

