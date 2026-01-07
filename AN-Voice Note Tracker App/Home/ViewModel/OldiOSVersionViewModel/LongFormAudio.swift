//
//  LongFormAudio.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 12/12/25.
//
import AVFoundation
//This class handles splitting an audio file into smaller chunks and exporting those chunks as separate .m4a files.
class AudioChunkingService {
    //splitAudioIntoChunks()
    //→ Loops through audio and calculates time ranges.
    /// Split audio file into chunks of specified duration
    ///
    static func splitAudioIntoChunks(
        sourceURL: URL,
        chunkDuration: TimeInterval = 50
    ) async throws -> [URL] {
        //check the duration,read metadata,process audio,split audio into chunks
        let asset = AVAsset(url: sourceURL)
        let duration = try await asset.load(.duration).seconds
        
        print("🎧 Full audio duration:", duration)
        
        guard duration > 0 else {
            throw AudioChunkError.invalidAudio
        }
        
        // Calculate number of chunks needed
       
       // If the audio is 130 seconds, chunkDuration = 50 seconds Then chunks = ceil(130/50) = 3 chunks
        let numChunks = Int(ceil(duration / chunkDuration))
        var chunkURLs: [URL] = []
        
        print("🔪 Splitting into \(numChunks) chunks...")
        
        for i in 0..<numChunks {
           // For example, with 50-sec chunks: Chunk 0 → start 0s, end 50s, Chunk 1 → start 50s, end 100s, Chunk 2 → start 100s, end 130s
            let start = Double(i) * chunkDuration
            let end = min(Double(i + 1) * chunkDuration, duration)
            
            let startTime = CMTime(seconds: start, preferredTimescale: 600)
            let endTime = CMTime(seconds: end, preferredTimescale: 600)
            
            print("\n--- 🎬 Chunk \(i) ---")
            print("Start:", start, "| End:", end)
            //Calls the helper function to actually write the audio chunk to a file.Collects all chunk URLs.
            if let chunkURL = try await exportAudioChunk(
                asset: asset,
                startTime: startTime,
                endTime: endTime,
                chunkIndex: i
            ) {
                
                // Check file size
                if let attrs = try? FileManager.default.attributesOfItem(atPath: chunkURL.path),
                   let fileSize = attrs[.size] as? Int {
                    print("📦 Chunk size:", fileSize, "bytes")
                } else {
                    print("⚠️ Chunk has NO size!")
                }
                
                print("📄 Saved chunk at:", chunkURL.path)
                
                chunkURLs.append(chunkURL)
            }
        }
        
        print("\n✅ Finished creating chunks:", chunkURLs.count)
        
        return chunkURLs
    }
    //exportAudioChunk()
    //→ Cuts those time ranges out and saves them as .m4a files.Cut a specific time-range from the audio and export it as a .m4a file.
    /// Export single audio chunk
    private static func exportAudioChunk(
        asset: AVAsset,
        startTime: CMTime,
        endTime: CMTime,
        chunkIndex: Int
    ) async throws -> URL? {
        
        //The chunk files will be stored here
        guard let documentsURL = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else {
            throw AudioChunkError.exportFailed
        }
        //Output file will be named like:chunk_0.m4a,chunk_1.m4a
        let chunkURL = documentsURL.appendingPathComponent("chunk_\(chunkIndex).m4a")
        
        //Remove existing file with same name
        try? FileManager.default.removeItem(at: chunkURL)
        
        //Used to export selected time range into a new audio file.
        guard let exporter = AVAssetExportSession(
            asset: asset,
            presetName: AVAssetExportPresetAppleM4A
        ) else {
            throw AudioChunkError.exporterCreationFailed
        }
        //Set output file path,Set audio type,Set the time range to extract
        exporter.outputURL = chunkURL
        exporter.outputFileType = .m4a
        exporter.timeRange = CMTimeRange(start: startTime, end: endTime)
        
        print("⏳ Exporting chunk \(chunkIndex)...")
        //They use a semaphore to make it behave synchronous:
//        exportAsynchronously runs in background.
//        Semaphore blocks the thread until export finishes → makes function synchronous.
        return try await withCheckedThrowingContinuation { continuation in
            exporter.exportAsynchronously {
                switch exporter.status {
                case .completed:
                    print("✅ Export complete for chunk \(chunkIndex)")
                    continuation.resume(returning: chunkURL)
                    
                case .failed:
                    print("❌ Export failed:", exporter.error?.localizedDescription ?? "Unknown")
                    continuation.resume(throwing: AudioChunkError.exportFailed)
                    
                case .cancelled:
                    print("⚠️ Export cancelled")
                    continuation.resume(returning: nil)
                    
                default:
                    break
                }
            }
        }
    }
    //cleanupChunks()
    //→ Deletes those temporary chunk files.Delete generated chunk files after you are done.
    /// Clean up temporary chunk files
    static func cleanupChunks(urls: [URL]) {
        for url in urls {
            try? FileManager.default.removeItem(at: url)
        }
    }
}
//AudioChunkError
//→ Custom error messages.
enum AudioChunkError: LocalizedError {
    case invalidAudio;
    case exporterCreationFailed;
    case exportFailed;
    case chunkingFailed;
    var errorDescription: String? {
        switch self {
        case .invalidAudio:
            return "Invalid audio file"
        case .exporterCreationFailed:
            return "Could not create audio exporter"
        case .exportFailed:
            return "Audio chunk export failed"
        case .chunkingFailed:
            return "Could not split audio into chunks"
        }
    }
 }
