//
//  AppLifecycleObserver.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 21/12/25.
//

import UIKit

final class AppLifecycleObserver {

    static let shared = AppLifecycleObserver()
    private init() {}

    func appMovedToBackground() {
        UserManager.shared.updateLastActive()
    }
}
