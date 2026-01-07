//
//  BufferConversion.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 07/11/25.
//

import Foundation
import AVFoundation

//When you record audio from the microphone, the audio format is not always the format required by:
//SpeechAnalyzer
//SpeechTranscriber
//Different systems need audio in specific formats
@available(iOS 26.0, *)
class BufferConverter { //This class converts one audio format to another.This class converts one audio format to another.
    enum Error: Swift.Error {
        case failedToCreateConverter
        case failedToCreateConversionBuffer
        case conversionFailed(NSError?)
    }
    
    private var converter: AVAudioConverter? //Apple requires certain audio formats for speech recognition, so you must convert mic audio before sending it to the transcriber.
    func convertBuffer(_ buffer: AVAudioPCMBuffer, to format: AVAudioFormat) throws -> AVAudioPCMBuffer { //buffer = input audio (from microphone)        format = desired output format (what speech recognizer wants)
        let inputFormat = buffer.format
        guard inputFormat != format else {
            return buffer
        }
        
        if converter == nil || converter?.outputFormat != format { //if it's the first time if output format changed
            converter = AVAudioConverter(from: inputFormat, to: format)
            converter?.primeMethod = .none // start immediately, don’t wait for extra samples.Useful for live audio.
        }
        
        guard let converter else { //Make sure converter exists
            throw Error.failedToCreateConverter
        }
        
        //Calculate buffer size for output
        let sampleRateRatio = converter.outputFormat.sampleRate / converter.inputFormat.sampleRate
        let scaledInputFrameLength = Double(buffer.frameLength) * sampleRateRatio
        let frameCapacity = AVAudioFrameCount(scaledInputFrameLength.rounded(.up))
        guard let conversionBuffer = AVAudioPCMBuffer(pcmFormat: converter.outputFormat, frameCapacity: frameCapacity) else {
            throw Error.failedToCreateConversionBuffer //Calculate buffer size for output
        }
        
        var nsError: NSError? //nsError → will store Apple converter errors
        var bufferProcessed = false //nsError → will store Apple converter errors
        
        //What this closure does: The converter calls this closure to ask: “Do you have audio for me?”
        let status = converter.convert(to: conversionBuffer, error: &nsError) { packetCount, inputStatusPointer in
            defer { bufferProcessed = true } // This closure can be called multiple times, but it only offers a single buffer.
            inputStatusPointer.pointee = bufferProcessed ? .noDataNow : .haveData //.haveData = here is audio .noDataNow = no more audio
            return bufferProcessed ? nil : buffer
        }
        
        guard status != .error else {
            throw Error.conversionFailed(nsError)
        }
        
        return conversionBuffer
    }
}


//Takes your microphone audio buffer
//Checks if format matches required format
//If not → creates an Apple audio converter
//Calculates output size
//Converts audio from one format to another
//Returns the new buffer
