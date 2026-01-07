//
//  Transcription.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 07/11/25.
//

import Foundation
import SwiftUI
import AVFoundation
import Speech



////@Observable: makes instances observable in SwiftUI so changes to its properties can update the UI automatically.
////final: class cannot be subclassed.
@available(iOS 26.0, *)
@Observable
final class SpokenWordTranscriber {
    var audioAlertMessage = ""
    var showAudioAlertMessage = false
    var localeCurrentIdentfier = ""
    private var inputSequence: AsyncStream<AnalyzerInput>? //inputSequence: the AsyncStream that will feed SpeechAnalyzer with AnalyzerInput objects (audio buffers in the format the analyzer expects).
    private var inputBuilder: AsyncStream<AnalyzerInput>.Continuation? //inputBuilder: the associated Continuation used to yield new inputs into inputSequence or to finish() it. Both are optional because they are created when the transcriber is set up.
    private var transcriber: SpeechTranscriber? //transcriber: the speech recognition module (produces results as speech is recognized). Optional because it’s created during setUpTranscriber().
    private var analyzer: SpeechAnalyzer? //analyzer: the SpeechAnalyzer instance that takes AnalyzerInput streams and runs analysis modules (here the transcriber).
    private var recognizerTask: Task<(), Error>? //recognizerTask: a background Task that listens to transcriber.results asynchronously. We keep it so we can cancel it later.
    
    static let magenta = Color(red: 0.54, green: 0.02, blue: 0.6).opacity(0.8) // #e81cff
    
    // The format of the audio.
    var analyzerFormat: AVAudioFormat?
    
    var converter = BufferConverter()  //utility (your BufferConverter) to convert AVAudioPCMBuffer between formats.
    var downloadProgress: Progress? //if a model needs to be downloaded, this stores the Progress object so UI can show progress.
    
//    var story: Binding<Story>
    var noteItem: Binding<NoteItem>
    //A Binding to the app’s Story model so the transcriber can append finalized text directly to story.text and update UI state.

    
//    volatileTranscript: live partial transcript (updated frequently while the user speaks). Typically displayed visually but not appended permanently until finalized.
//    finalizedTranscript: accumulated confirmed text results.

    var volatileTranscript: AttributedString = ""
    var finalizedTranscript: AttributedString = ""
    
     let locale = Locale(components: .init(languageCode: .english, script: nil, languageRegion: .unitedStates))
    
    init(noteItem: Binding<NoteItem>) { //Simple initializer storing the Story binding.
        self.noteItem = noteItem
    }
    
    func setUpTranscriber() async throws { //Asynchronous setup method that prepares transcriber and analyzer and starts listening for results.
//        print("😈😈😈😈😈😈😈😈😈😈😈48 Local.current.Identifier: \(Locale.current.identifier(.bcp47))")
//        print("😈😈😈😈😈😈😈😈😈😈😈49 static Local.current.identifier: \(locale.identifier(.bcp47))")
        print("😈😈😈😈😈😈😈😈😈😈😈53 locale.Identifier: \(locale.identifier(.bcp47))")
//       on my iPhone Device 😈😈😈😈😈😈😈😈😈😈😈48 Local.current: en_IN (fixed en_IN)
        localeCurrentIdentfier = Locale.current.identifier
        transcriber = SpeechTranscriber(locale: locale,
                                        transcriptionOptions: [],
                                        reportingOptions: [.volatileResults], //requests partial/volatile results while speaking.
                                        attributeOptions: [.audioTimeRange]) //requests time-range metadata for each result, useful to sync text with audio.

        guard let transcriber else {
            throw TranscriptionError.failedToSetupRecognitionStream //If transcriber construction failed, throw a typed error.
        }

        analyzer = SpeechAnalyzer(modules: [transcriber]) //Create a SpeechAnalyzer and register the transcriber module. The analyzer will accept AnalyzerInputs and pass audio to the transcriber.
        
        do { //Ensure the necessary speech model for the locale is available (or download it)
            try await ensureModel(transcriber: transcriber, locale: locale)
        } catch let error as TranscriptionError {
            showAudioAlertMessage = true
            audioAlertMessage = "error: \(error) and localeCurrentIdentifer is -  \(localeCurrentIdentfier)  "
            print("🦁👑😩62 error: \(error)")
            return
        }
        
        //Query the analyzer for the best audio format that’s compatible with the transcriber. Save it so you can convert mic buffers to this format.
        print("🥸🥸🥸🥸 67 calling")
        self.analyzerFormat = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber])
        (inputSequence, inputBuilder) = AsyncStream<AnalyzerInput>.makeStream()  //Creates an AsyncStream and its Continuation for AnalyzerInput. inputSequence will be passed to analyzer.start(...). If creation fails, return.
        
        guard let inputSequence else { return }
        print("🥸🥸🥸🥸 72 calling")
        recognizerTask = Task { //Start a background Task that iterates the streaming transcriber.results
            do {
                print("🤯🥳👿🥸🥸 75 calling")
                for try await case let result in transcriber.results {
                    let text = result.text // For each result: Extract result.text (an AttributedString).
                    if result.isFinal {
                        finalizedTranscript += text
                        volatileTranscript = ""
                        updateStoryWithNewText(withFinal: text) //to append final text into the Story (persist/display).
                    } else {
                        volatileTranscript = text
                        volatileTranscript.foregroundColor = .purple.opacity(0.4)
                    }
                }
            } catch {
                print("speech recognition failed")
            }
        }
        
        //Tell the analyzer to start processing inputs from inputSequence. From this point, you must yield AnalyzerInputs into inputBuilder (via inputBuilder.yield(...)) for audio to be processed.
        try await analyzer?.start(inputSequence: inputSequence)
        print("🤯🥳👿94 calling")
    }
    
    func updateStoryWithNewText(withFinal str: AttributedString) { //Appends finalized text to the bound Story’s text property. Using the Binding ensures UI updates.
        
        noteItem.text.wrappedValue!.append(str)
    }
    
    func streamAudioToTranscriber(_ buffer: AVAudioPCMBuffer) async throws { //Public method to push each mic buffer into the analyzer pipeline.
        print("100 streamAudioToTranscriber calling")
        guard let inputBuilder, let analyzerFormat else {
            throw TranscriptionError.invalidAudioDataType
        }
        print("104 calling converter.convertBuffer")
        let converted = try self.converter.convertBuffer(buffer, to: analyzerFormat) //Convert incoming buffer to the analyzer’s expected audio format using BufferConverter
        let input = AnalyzerInput(buffer: converted) //Wrap the converted buffer into AnalyzerInput and yield it to inputBuilder. The analyzer will pick it up
        print("107 yield calling")
        inputBuilder.yield(input)
        print("109 is calling")
    }
    
    public func finishTranscribing() async throws {
        inputBuilder?.finish()
        try await analyzer?.finalizeAndFinishThroughEndOfInput() //forces analyzer to process all remaining audio and finalize modules.
        
        //Cancel and nil the recognizerTask that was observing transcriber.results
        recognizerTask?.cancel()
        recognizerTask = nil
    }
}

@available(iOS 26.0, *)
extension SpokenWordTranscriber {
    
    //ensureModel checks that the locale is supported and the model is installed. If not installed, it attempts to download.
    public func ensureModel(transcriber: SpeechTranscriber, locale: Locale) async throws {
        guard await supported(locale: locale) else {
            print("137 -0000000 🥹🥹🥹🥹🥹🥹🥹🥹🥹🥹🥹🥹🥹🥹🥹🥹")
            throw TranscriptionError.localeNotSupported
        }
        
        if await installed(locale: locale) {
            print("142 -0000000 🥹🥹🥹🥹🥹🥹🥹🥹")
            return
        } else {
            try await downloadIfNeeded(for: transcriber)
        }
    }
    
    //Asks SpeechTranscriber for supported locales and checks if the given locale is present (compares identifiers in BCP47 format).
    func supported(locale: Locale) async -> Bool {
        print("🥳🥳🥳🥳🥳🥳🥳🥳🥳🥳🥳🥳🥳154 supported: \(locale.identifier)")
        let supported = await SpeechTranscriber.supportedLocales
        return supported.map { $0.identifier(.bcp47) }.contains(locale.identifier(.bcp47))
    }

    //Checks device’s already-installed transcriber locales.
    func installed(locale: Locale) async -> Bool {
        let installed = await Set(SpeechTranscriber.installedLocales)
        return installed.map { $0.identifier(.bcp47) }.contains(locale.identifier(.bcp47))
    }

    //Uses AssetInventory to request installation of required assets; if a downloader is returned:
//    store its progress (so UI can bind to it),
//    call downloadAndInstall() to fetch/install the model.
    func downloadIfNeeded(for module: SpeechTranscriber) async throws {
        print("165 downloadIfNeed calling")
        if let downloader = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
            self.downloadProgress = downloader.progress
            try await downloader.downloadAndInstall()
        }
    }
    
    //Releases reserved locales (frees device storage by releasing downloaded assets).
    func releaseLocales() async {
        let reserved = await AssetInventory.reservedLocales
        for locale in reserved {
            await AssetInventory.release(reservedLocale: locale)
        }
    }
}
