//
//  WavelengthApp.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/20/26.
//

import SwiftUI
import SwiftData

@main
struct WavelengthApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Track.self, Playlist.self])
    }
}
