//
//  AudioManager.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 12/12/25.
//


import Foundation
import AVFoundation
@Observable
final class AudioManager {
    static let shared = AudioManager()
//    var micPermissionGranted = true
   
    let recorder = AudioRecorder.shared
var transcriber = TranscriptionService()
    
    private init() {}
    
    // Start Recording
    func startRecording() {
        do {
            try recorder.startRecording()
        } catch {
            print("❌ Failed to start recording:", error)
        }
    }
    
    func stopRecordingAndTranscribe() async -> String? {

        guard let fileURL = recorder.stopRecording() else {
            print("❌ No audio file found")
            return nil
        }

        let asset = AVAsset(url: fileURL)
        let duration = try? await asset.load(.duration).seconds
        print("🎧 Audio file duration:", duration ?? 0)

        print("🧩 Recording saved. Now starting transcription…")

        // ⬅️ directly await (NO Task {})
        await transcriber.transcribeAudioFile(url: fileURL)

        if transcriber.state == .completed {
            print("📄 FINAL TRANSCRIPTION:")
            print(transcriber.transcribedText)
            return transcriber.transcribedText
        }

        return nil
    }

}
