//
//  TranscriptionService.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 12/12/25.
//

import Foundation
import Speech
import AVFoundation
import Combine

// Represents the various states of the transcription workflow
enum TranscriptionStates: Equatable {
    case idle //Nothing is happening
    case loading //Preparing things (splitting audio, requesting permissions)
    case transcribing(progress: Double) //Actively working on chunks
    case completed //Everything finished
    case failed(error: String) //Some error occurred
}
//NSObject → required for some Apple APIs
//A class that handles: Chunking long audio files,Transcribing each chunk,Combining the results,Reporting progress
@Observable
final class TranscriptionService: NSObject{
    
    var state: TranscriptionStates = .idle //current transcription status
    var transcribedText: String = "" //combined transcription of all chunks
     var confidenceScore: Double = 0.0 //not used currently, placeholder for future
     var progress: Double = 0.0 //from 0.0 to 1.0
    var sFSpeechTranscriberPermissionDenied = false
    var showSpeechPermissionAlert = false
    private var recognizer: SFSpeechRecognizer?
    private var recognitionTasks: [SFSpeechRecognitionTask] = [] //to manage multiple chunk tasks
    private let chunkingService = AudioChunkingService()
    private var totalChunks = 0 //for progress
    private var completedChunks = 0
    
    // Chunk duration: 50 seconds (with safety margin below 60s limit)
    private let chunkDuration: TimeInterval = 50.0 //Apple allows max 60 seconds per request.So 50 is safe.
    
    override init() {
        super.init()
        initializeRecognizer()
    }
    
    //Initializing the Speech Recognizer.Uses US English You can change locale here
    private func initializeRecognizer() {
        let locale = Locale(identifier: "en-US")
        recognizer = SFSpeechRecognizer(locale: locale)
    }
    
    // MARK: - Main Transcription Method for Long Audio
    //This is the main method your app calls to convert an audio file to text.
    func transcribeAudioFile(url: URL) async {
        DispatchQueue.main.async {
            self.state = .loading
            self.transcribedText = ""
            self.progress = 0.0
            self.completedChunks = 0
        }

        guard let recognizer = recognizer, recognizer.isAvailable else {
            DispatchQueue.main.async {
                self.state = .failed(error: "Speech recognition not available")
            }
            return
        }

        let authorized = await requestSpeechAuthorizationAsync()
        guard authorized else {
            DispatchQueue.main.async {
                print("👑👑👑👑 - 71 Permission denied of SpeechAuthorization")
                self.sFSpeechTranscriberPermissionDenied = true
                self.state = .failed(error: "Permission denied")
                self.showSpeechPermissionAlert = true
            }
            return
        }

        await performChunkedTranscription(url: url, recognizer: recognizer)
    }

    private func requestSpeechAuthorizationAsync() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    // MARK: - Chunked Transcription for Long Audio
    
    private func performChunkedTranscription(
        url: URL,
        recognizer: SFSpeechRecognizer
    ) async {
        do {
            // Split audio into manageable chunks
            print("🔊 Splitting audio into chunks...")
            let chunkURLs = try await AudioChunkingService.splitAudioIntoChunks(
                sourceURL: url,
                chunkDuration: chunkDuration
            )
            
            self.totalChunks = chunkURLs.count
            var fullTranscription = ""
            
            DispatchQueue.main.async {
                self.state = .transcribing(progress: 0.0)
            }
            
            for (index, chunkURL) in chunkURLs.enumerated() {  // Process each chunk - Loops through each chunk
                print("📝 Transcribing chunk \(index + 1) of \(chunkURLs.count)...")
               
                let chunkText = try await transcribeChunk(  //Transcribes each chunk
                    chunkURL: chunkURL,
                    recognizer: recognizer,
                    chunkIndex: index
                )
                print("chunkText: \(chunkText)")
                fullTranscription += chunkText //Combines the text
                self.completedChunks += 1
                let progressValue = Double(self.completedChunks) / Double(self.totalChunks)
                
                DispatchQueue.main.async {
                    self.transcribedText = fullTranscription
                    self.progress = progressValue //Updates progress
                    self.state = .transcribing(progress: progressValue)
                }
            }
            print("🥶🥶🥶🥶🥶🥶🥶🥶🥶125FullTranscript: \(fullTranscription)")
            transcribedText = fullTranscription
            print("📝 📝 📝 📝 📝 📝 🥶🥶🥶🥶127 TranscriptionText: \(transcribedText)")
            // Cleanup temporary files - Cleans temp chunk files
            try? await MainActor.run {
                AudioChunkingService.cleanupChunks(urls: chunkURLs)
            }
            self.state = .completed
            DispatchQueue.main.async {
//                self.state = .completed //Marks as completed
                
print("..........state is completed......")
                self.progress = 1.0
            }
            
            
        } catch {
            DispatchQueue.main.async {
                self.state = .failed(error: "Transcription failed: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Individual Chunk Transcription
    //This function sends each small 50s audio file to Apple’s speech API
    private func transcribeChunk(
        chunkURL: URL,
        recognizer: SFSpeechRecognizer,
        chunkIndex: Int
    ) async throws -> String {
        //Allows converting Apple's callback-based API → async/await.
        return try await withCheckedThrowingContinuation { continuation in
           // Uses the chunk file, Creates a recognition request, Waits until Apple returns the final transcription, Returns text back to the main function
            let request = SFSpeechURLRecognitionRequest(url: chunkURL)
            request.shouldReportPartialResults = false
            
            let task = recognizer.recognitionTask(with: request) { result, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
    //The speech recognizer keeps sending multiple updates while processing audio.Some updates are partial → not complete sentences. Some updates are final → last, fully accurate version.
                if let result = result, result.isFinal { //If we received a valid result AND this result is the final transcription, then process it
                    
    //bestTranscription = Apple’s best guess of what was said..formattedString = Converts that transcription into a clean readable sentence.
                    let transcription = result.bestTranscription.formattedString
                    continuation.resume(returning: transcription + " ")
//   It finishes the async operation (withCheckedThrowingContinuation)Returns the final transcription back to your calling function.Adds a space " " so that multiple chunks can be joined nicely.
                }
            }
            
            self.recognitionTasks.append(task)
        }
    }
    
    // MARK: - Helper Methods
    //This asks for permission to use speech recognition.

    private func requestSpeechAuthorization(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            let authorized = status == .authorized
            DispatchQueue.main.async {
                completion(authorized)
            }
        }
    }
    //user stops transcription,screen disappears,class deinit is called
    func cancelTranscription() {
        for task in recognitionTasks {
            task.cancel()
        }
        recognitionTasks.removeAll()
        
        DispatchQueue.main.async {
            self.state = .idle
            self.progress = 0.0
        }
    }
    
    deinit {
        //Cancels all active chunk tasks.
        cancelTranscription()
    }
}

