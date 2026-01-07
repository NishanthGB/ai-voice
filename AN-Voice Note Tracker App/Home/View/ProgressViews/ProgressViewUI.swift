//
//  ProgressViewUI.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 16/11/25.
//

import SwiftUI


@available(iOS 26.0, *)
struct ProgressViewUI: View {
    @Bindable var homeViewModel: HomeView.HomeViewModel

    var body: some View {
        VStack {
            Spacer()

            VStack(spacing: 40) {
                if homeViewModel.isSpeechTranscriberSupported {
                                    ProgressView()
                                        .tint(.gray)
                }else{
                    ProgressView(value: AudioManager.shared.transcriber.progress,total: 1.0)
                         .progressViewStyle(.linear)
                        .tint(.gray)
                        .padding()
                    Text("\(Int(AudioManager.shared.transcriber.progress * 100))%")
                                .font(.headline)
                }

                
                Text(homeViewModel.showRetry ? "Request Failed" : "Processing...")

                if homeViewModel.showRetry {
                    
                    Text(homeViewModel.errorMessage)
                                         .foregroundColor(.red)
                                         .font(.caption)
                                         .multilineTextAlignment(.center)
                                         .padding(.horizontal)
                    Button("Retry") {
                        Task { await homeViewModel.retrySummaryRequest() }
                    }
                    .foregroundColor(.white)
                    .padding(.vertical, 8)
                    .frame(width: 200)
                    .background(.gray)
                    .clipShape(.capsule)

                    Button("Restart") {
                        homeViewModel.showProgressView = false
                    }
                    .foregroundColor(.white)
                    .padding(.vertical, 8)
                    .frame(width: 200)
                    .background(Color.themecolor!)
                    .clipShape(.capsule)
                }
            }
            Spacer()
        }
        .alert("Error", isPresented: $homeViewModel.showErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(homeViewModel.errorMessage)
        }
    }
}


//#Preview {
//    ProgressViewUI()
//}
