//
//  ProgressOlderVersionView.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 17/12/25.
//

import SwiftUI

struct ProgressOlderVersionView: View {
    @Bindable var mainViewModel: MainViewModel

    var body: some View {
        VStack {
            Spacer()

            VStack(spacing: 40) {

                ProgressView(value: mainViewModel.transCriptionService.progress)
                    .tint(.gray)

                Text(mainViewModel.showRetry ? "Request Failed" : "Processing...")

                if mainViewModel.showRetry {
                    
                    Text(mainViewModel.errorMessage)
                                         .foregroundColor(.red)
                                         .font(.caption)
                                         .multilineTextAlignment(.center)
                                         .padding(.horizontal)
                    Button("Retry") {
                        Task { await mainViewModel.retrySummaryRequest() }
                    }
                    .foregroundColor(.white)
                    .padding(.vertical, 8)
                    .frame(width: 200)
                    .background(.gray)
                    .clipShape(.capsule)

                    Button("Restart") {
                        mainViewModel.showProgressView = false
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
        .alert("Error", isPresented: $mainViewModel.showErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(mainViewModel.errorMessage)
        }
    }
}

//#Preview {
//    ProgressOlderVersionView()
//}
