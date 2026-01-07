//
//  HeaderViewOlderVersion.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 17/12/25.
//

import SwiftUI

struct HeaderViewOlderVersion: View {
    @Bindable var mainViewModel : MainViewModel
    var body: some View {
        VStack(alignment: .leading,spacing:20){
            HeaderComponent(title: "Ai Voice Note")
            if !mainViewModel.showTranscript{
                BannerView()
            }
            
        }
    }
}

//#Preview {
//    HeaderViewOlderVersion()
//}
