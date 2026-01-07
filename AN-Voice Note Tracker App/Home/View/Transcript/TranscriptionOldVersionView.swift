//
//  TranscriptionOldVersionView.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 17/12/25.
//

import SwiftUI
import StoreKit
struct TranscriptionOldVersionView: View {
    @Environment(\.colorScheme) var colorScheme
    @Bindable var mainViewModel : MainViewModel
//    @State var speechTranscriber: SpokenWordTranscriber
    @Environment(\.requestReview) var requestReview
    @State private var isEditingTitle = false
    var body: some View {
        Group{
            VStack{
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {

                        if isEditingTitle {
                            TextField("Title", text: $mainViewModel.title, onCommit: {
                                isEditingTitle = false
                            })
                            .font(.title)
                            .bold()
                            .textFieldStyle(.plain)
                            .onDisappear { isEditingTitle = false }
                            .autocorrectionDisabled(true)
                            .textInputAutocapitalization(.sentences)
                        } else {
                            Text(mainViewModel.title.isEmpty ? "Title" : mainViewModel.title)
                                .font(.title)
                                .bold()
                                .foregroundColor(mainViewModel.title.isEmpty ? .gray : .primary)
                                .onTapGesture {
                                    isEditingTitle = true
                                }
                        }

                        // ✅ Transcription UI switch
                        
                            Text(mainViewModel.sFSpeechRecognizerTranscription)
                        
                    }
                }

                .frame(maxHeight: .infinity)
                HStack{
                    Button{
                        mainViewModel.showDiscardAlert()
                    } label: {
                        DiscardButton()
                    }
                    Button{
                        Task{
                            await mainViewModel.saveNoteResponse()
                         
                        }
                        mainViewModel.notesCount += 1
                        if mainViewModel.notesCount >= 2{
                            requestReview()
                        }
                    } label: {
                        SaveButton()
                    }
                }
            }
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(16)
            .padding(.horizontal)
            
        }
        .alert("Delete note?",isPresented: $mainViewModel.showDiscard){
            Button("Cancel"){
                mainViewModel.cancelTranscriptionDiscard()
            }
            Button("Delete"){
                mainViewModel.deleteTranscriptionDiscard()
            }
        }
        .alert("\(mainViewModel.saveResponseAlertMessage)",isPresented: $mainViewModel.saveNoteResponseAlert){
            Button("OK"){
                mainViewModel.saveNoteResponseSuccessFull()
            }
        }
    }
}

//#Preview {
//    TranscriptionOldVersionView()
//}
