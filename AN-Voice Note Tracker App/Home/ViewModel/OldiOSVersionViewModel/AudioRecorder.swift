//
//  AudioRecorder.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 11/12/25.
//

import AVFoundation
import UIKit
//starting audio recording
//stopping audio recording
//saving the recorded file
//returning the file URL
@Observable
class AudioRecorder: NSObject {
    //anywhere in your app—only one recorder exists at a time.
    static let shared = AudioRecorder()
    var recorder: AVAudioRecorder?
    var micPermissionGranted = false
//    func startRecording() throws {
//        //Tells iOS you want to record audio ,Allows Bluetooth microphones,Activates the microphone
//        let session = AVAudioSession.sharedInstance()
//        try session.setCategory(.playAndRecord, mode: .default, options: .allowBluetooth)
//        try session.setActive(true)
//
//        //The recording will be stored in the temporary folder
//        let url = FileManager.default
//            .temporaryDirectory
//            .appendingPathComponent("recording.m4a")
//
//        let settings: [String : Any] = [
//            AVFormatIDKey: kAudioFormatMPEG4AAC,
//            AVSampleRateKey: 44100,
//            AVNumberOfChannelsKey: 1,
//            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
//        ]
////Creates a new recorder object that will save to the url.
//        recorder = try AVAudioRecorder(url: url, settings: settings)
//       // allocate buffers,start capturing audio from the microphone,write audio into the file,continue recording until stopRecording() is called
//        recorder?.prepareToRecord()
//        recorder?.record()
//
//        print("🎙️ Recording started at:", url)
//    }
    func startRecording() {
            let session = AVAudioSession.sharedInstance()
        print("----------4747474747")
            switch session.recordPermission {
            case .granted:
                // Permission already granted
                print("----------51515151")
                self.micPermissionGranted = true
                startActualRecording()

            case .denied:
                // Permission denied → show settings alert
                print("575757575757--------")
                showSettingsAlert()

            case .undetermined:
                // Ask for permission (system alert)
                print("626262626262--------")
                session.requestRecordPermission { [weak self] allowed in
                    DispatchQueue.main.async {
                        if allowed {
                            self?.micPermissionGranted = true
                            self?.startActualRecording()
                        } else {
                            self?.showSettingsAlert()
                        }
                    }
                }

            @unknown default:
                break
            }
        }

        private func startActualRecording() {
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playAndRecord,
                                        mode: .default,
                                        options: [.allowBluetooth])
                try session.setActive(true)

                let url = FileManager.default
                    .temporaryDirectory
                    .appendingPathComponent("recording.m4a")

                let settings: [String: Any] = [
                    AVFormatIDKey: kAudioFormatMPEG4AAC,
                    AVSampleRateKey: 44100,
                    AVNumberOfChannelsKey: 1,
                    AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
                ]

                recorder = try AVAudioRecorder(url: url, settings: settings)
                recorder?.prepareToRecord()
                recorder?.record()

                print("🎙️ Recording started at:", url)

            } catch {
                print("❌ Failed to start recording:", error)
            }
        }

        private func showSettingsAlert() {
            guard let topVC = UIApplication.shared.keyWindow?.rootViewController else { return }

            let alert = UIAlertController(
                title: "Microphone Access Required",
                message: "Please enable microphone access from Settings to record audio.",
                preferredStyle: .alert
            )

            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            alert.addAction(UIAlertAction(title: "Open Settings", style: .default) { _ in
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            })

            topVC.present(alert, animated: true)
        }
    func stopRecording() -> URL? {
        recorder?.stop()
        return recorder?.url
    }
}

//Setting                    Meaning
//kAudioFormatMPEG4AAC    Use AAC format (very common, compressed, small file)
//44100                   Standard sample rate (CD quality)
//1 channel                 Mono (perfect for voice)
//high quality             Good recording quality
