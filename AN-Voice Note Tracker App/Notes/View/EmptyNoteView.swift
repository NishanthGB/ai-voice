//
//  EmptyNoteView.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 20/12/25.
//

import SwiftUI
import Lottie

struct EmptyNoteView: View {
    var body: some View {
        VStack(spacing:0){
            LottieView(
                       animationName: "Not_Found",
                       loopMode: .loop
                   )
                   .frame(width: 272, height: 272)
            VStack(spacing:10){
                Text("No Notes Yet")
                    .font(.system(size: 20))
                    .fontWeight(.semibold)
                Text("Start recording your thoughts and ideas by tapping the microphone button on Home Screen")
                    .font(.system(size: 16))
                    .foregroundStyle(.gray)
//                    .fontWeight(.semibold)
                    .multilineTextAlignment(.center)
            }
            .frame(width: 260, height: 120 )
        }
    }
}

#Preview {
    EmptyNoteView()
}
