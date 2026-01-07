//
//  Recorder.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 07/11/25.
//

import Foundation
import AVFoundation
import SwiftUI

@available(iOS 26.0, *)
@Observable
class Recorder {
    var showMicPermissionAlert = false
    var micPermissionGranted = false
    //This is how recorded audio is streamed live into the transcription engine
    private var outputContinuation: AsyncStream<AVAudioPCMBuffer>.Continuation? = nil
    //manages audio input/output.
//    Contains microphone input, mixer, output node
    private let audioEngine: AVAudioEngine
    
//    Handles speech-to-text in real time.
//    Recorder sends audio → transcriber → text.
    private let transcriber: SpokenWordTranscriber
    
//    Used when playing back the recorded audio file
    var playerNode: AVAudioPlayerNode?
    
//    Connected to a SwiftUI Story object. Allows Recorder to update    story.title   story.text    story.url   story.isDone   Binding = two-way connection.
//    var story: Binding<Story>
    var noteItem: Binding<NoteItem>
    
    //Used for writing audio while recording & reading audio during playback
    var file: AVAudioFile?
    
    //Location of the WAV file for this recording
    private let url: URL
   
//    Why? Each recording gets its own unique file.   Saved in temporary folder.    WAV is required for speech model input.
    init(transcriber: SpokenWordTranscriber,noteItemm: Binding<NoteItem>) {
        audioEngine = AVAudioEngine()
        self.transcriber = transcriber
//        self.story = story
        self.noteItem = noteItemm
        self.url = FileManager.default.temporaryDirectory
            .appending(component: UUID().uuidString)
            .appendingPathExtension(for: .wav)
    }
    
    func record() async throws {
        
//        self.story.url.wrappedValue = url
        self.noteItem.url.wrappedValue = url
        //So SwiftUI knows where the recording is being stored
        
        //Ask for microphone permission
        guard await isAuthorized() else {
            print("user denied mic permission")
            return
        }
#if os(iOS)
        print("0000.....user denied mic permission")
        try setUpAudioSession()   //iOS-only audio session setup
#endif
        print("111....user denied mic permission")
        try await transcriber.setUpTranscriber()   //Start the transcriber
            print("1234...65 calling")
        //audioStream() gives you microphone buffers. Each buffer is sent into the transcriber.
        for await input in try await audioStream() {
            try await self.transcriber.streamAudioToTranscriber(input)
        }
        print("7777: 70 is calling")
    }
    //Authorization permission for Mic
    func isAuthorized() async -> Bool {
        print("76 micpermission \(self.showMicPermissionAlert)")
        let status = AVCaptureDevice.authorizationStatus(for: .audio)

           switch status {
           case .authorized:
               await MainActor.run{
                   micPermissionGranted = true
               }
               print("811111111")
               return true

           case .notDetermined:
               print("85555555")
               let granted = await AVCaptureDevice.requestAccess(for: .audio)

                      if !granted {
                          await MainActor.run {
                              self.showMicPermissionAlert = true
                          }
                      }else{
                          await MainActor.run{
                              micPermissionGranted = true
                          }
                      }
               return granted
           case .denied, .restricted:
               print("89 calling for mic permission")
//               self.showMicPermissionAlert = true
               await MainActor.run {
                   self.showMicPermissionAlert = true
               }
               return false

           @unknown default:
               return false
           }
    }
    func stopRecording() async throws {
        audioEngine.stop()   // Stop microphone
        
//        story.isDone.wrappedValue = true
        noteItem.isDone.wrappedValue = true
        //Mark story as done

        try await transcriber.finishTranscribing()  //Finish transcription

        //Generate title from story text. If AI fails → keep old title.
//        Task {
//            self.story.title.wrappedValue = try await story.wrappedValue.suggestedTitle() ?? story.title.wrappedValue
//        }

    }
    
    //Pause Recording
    func pauseRecording() {
        audioEngine.pause()
    }
    
    //Resume Recording
    func resumeRecording() throws {
        try audioEngine.start()
    }
    
    //Why: playAndRecord → allows mic + speaker, spokenAudio → improves clarity. active(true) → take control of audio hardware.
#if os(iOS)
    func setUpAudioSession() throws {
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.playAndRecord, mode: .spokenAudio)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
    }
#endif
    
    private func audioStream() async throws -> AsyncStream<AVAudioPCMBuffer> {
        print("109 audioStrem calling")
        try setupAudioEngine()     //Prepare file for writing
        
        //Install tap on microphone input installTap = capture audio from mic.Buffer size 4096 samples.Every buffer goes into closure.
        audioEngine.inputNode.installTap(onBus: 0,
                                         bufferSize: 4096,
                                         format: audioEngine.inputNode.outputFormat(forBus: 0)) { [weak self] (buffer, time) in
            guard let self else { return }
            
            
            writeBufferToDisk(buffer: buffer) //Save audio to disk
            self.outputContinuation?.yield(buffer) //Stream it to transcription
        }
        
        //Prepare + start engine
        audioEngine.prepare()
        try audioEngine.start()
        print("👿👿126 audioStrem calling")
        //This creates a stream of audio buffers.
        return AsyncStream(AVAudioPCMBuffer.self, bufferingPolicy: .unbounded) {
            continuation in
            outputContinuation = continuation
        }
       
    }
    
    private func setupAudioEngine() throws {
        //Get input format settings
        let inputSettings = audioEngine.inputNode.inputFormat(forBus: 0).settings
        //Get input format settings
        self.file = try AVAudioFile(forWriting: url,
                                    settings: inputSettings)
       
        audioEngine.inputNode.removeTap(onBus: 0)  //Remove old taps
    }
        
    func playRecording() {
        guard let file else {  //Ensure file exists
            return
        }
        
        playerNode = AVAudioPlayerNode()
        guard let playerNode else {
            return
        }
        
        audioEngine.attach(playerNode) //Attach player node to engine

        audioEngine.connect(playerNode,
                            to: audioEngine.outputNode,
                            format: file.processingFormat) //Connect player node → output
        
        playerNode.scheduleFile(file,
                                at: nil,
                                completionCallbackType: .dataPlayedBack) { _ in
        } //Schedule file to play
        
        do {  //Start engine + play
            try audioEngine.start()
            playerNode.play()
        } catch {
            print("error")
        }
    }
    
    func stopPlaying() {
        audioEngine.stop()
    }
}




//When record() is called:
//Save the file URL into the Story model.
//Ask for microphone permission.
//Set up the iOS audio session.
//Set up the Speech Transcriber.
//Start listening to microphone audio (using audioStream()).
//For every audio buffer → send it to the transcriber for speech-to-text.
