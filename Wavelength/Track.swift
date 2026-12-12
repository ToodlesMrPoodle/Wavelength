//
//  Track.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import Foundation
import SwiftData

@Model
class Track {
    var id: UUID
    var title: String
    var artist: String
    var album: String
    var fileName: String      // the actual file stored in Documents
    var dateAdded: Date
    var duration: Double
    
    init(title: String, artist: String, album: String, fileName: String, duration: Double) {
        self.id = UUID()
        self.title = title
        self.artist = artist
        self.album = album
        self.fileName = fileName
        self.dateAdded = Date()
        self.duration = duration
    }
    
    // Resolves the stored fileName back to a full URL at runtime
    var fileURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent(fileName)
    }
}
