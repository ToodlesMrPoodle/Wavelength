//
//  Playlist.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import Foundation
import SwiftData
import UIKit

@Model
class Playlist {
    var id: UUID
    var name: String
    var dateCreated: Date
    var trackOrder: [String]
    var playlistDescription: String
    var coverImageData: Data?  // stored as raw Data
    
    @Relationship(deleteRule: .nullify) var tracks: [Track]
    
    init(name: String) {
        self.id = UUID()
        self.name = name
        self.dateCreated = Date()
        self.tracks = []
        self.trackOrder = []
        self.playlistDescription = ""
        self.coverImageData = nil
    }
    
    var coverImage: UIImage? {
        guard let data = coverImageData else { return nil }
        return UIImage(data: data)
    }
    
    var orderedTracks: [Track] {
        trackOrder.compactMap { fileName in
            tracks.first { $0.fileName == fileName }
        }
    }
}
