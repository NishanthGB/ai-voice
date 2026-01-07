//
//  GlassEffect.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 15/12/25.
//

import Foundation
import SwiftUI

extension View {
    @ViewBuilder
    func glassIfAvailable() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect()
        } else {
            self
        }
    }
}
