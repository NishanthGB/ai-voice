//
//  TimerViewOlderDevice.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 17/12/25.
//

import SwiftUI

struct TimerViewOlderDevice: View {
    @Bindable var mainViewModel: MainViewModel
    var body: some View {
        Group{
            Text(mainViewModel.formatTime(mainViewModel.speechTimer.elapsed))
                          .font(.system(size: 24, design: .monospaced))
        }
    }
}

//#Preview {
//    TimerViewOlderDevice()
//}
