//
//  MainView.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 17/12/25.
//

import SwiftUI
import AVFoundation
import StoreKit

struct MainView: View {
    @State var mainViewModel = MainViewModel()
    var body: some View {
        NavigationStack{
            VStack{
                HeaderViewOlderVersion(mainViewModel: mainViewModel)
                if mainViewModel.showProgressView && !mainViewModel.showTranscript{
                 ProgressOlderVersionView(mainViewModel: mainViewModel)
                       
                }else if mainViewModel.showProgressView && mainViewModel.showTranscript{
                   TranscriptionOldVersionView(mainViewModel: mainViewModel)

               }else{
                   RecordingViewOlderDevice(mainViewModel: mainViewModel)
                  }
            }
            .padding(.vertical)
            .alert("Error",isPresented: $mainViewModel.showRecordingErrorAlert){
                Button("Ok"){}
            } message: {
                Text(mainViewModel.recordingErrorAlertMessage)
            }
            .onAppear {
               mainViewModel.detectSpeechTranscriberSupport()
            }

        }
    }
}

#Preview {
    MainView()
}
