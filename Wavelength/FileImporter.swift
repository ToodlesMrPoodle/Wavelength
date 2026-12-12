//
//  FileImporter.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import AVFoundation
import SwiftUI
import UIKit

class FileImporter {
    
    static func importTrack(url: URL) async throws -> Track {
        // Get access to the file (required for files from Files app)
        guard url.startAccessingSecurityScopedResource() else {
            throw ImportError.accessDenied
        }
        defer { url.stopAccessingSecurityScopedResource() }
        
        // Generate a unique filename to avoid collisions
        let uniqueFileName = UUID().uuidString + "." + url.pathExtension
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let destinationURL = documentsURL.appendingPathComponent(uniqueFileName)
        
        // Copy file into app's Documents directory
        try FileManager.default.copyItem(at: url, to: destinationURL)
        
        // Read metadata from the copied file
        let asset = AVURLAsset(url: destinationURL)
        var title = url.deletingPathExtension().lastPathComponent
        var artist = "Unknown Artist"
        var album = "Unknown Album"
        var duration = 0.0
        
        do {
            let durationValue = try await asset.load(.duration)
            duration = CMTimeGetSeconds(durationValue)
            
            let metadata = try await asset.load(.commonMetadata)
            for item in metadata {
                let value = try await item.load(.value)
                switch item.commonKey {
                case .commonKeyTitle:
                    if let t = value as? String { title = t }
                case .commonKeyArtist:
                    if let a = value as? String { artist = a }
                case .commonKeyAlbumName:
                    if let a = value as? String { album = a }
                default:
                    break
                }
            }
            
            // ID3 fallback
            let id3 = try await asset.loadMetadata(for: .id3Metadata)
            for item in id3 {
                let value = try await item.load(.value)
                switch item.identifier {
                case .id3MetadataTitleDescription:
                    if let t = value as? String, title == url.deletingPathExtension().lastPathComponent { title = t }
                case .id3MetadataLeadPerformer:
                    if let a = value as? String, artist == "Unknown Artist" { artist = a }
                case .id3MetadataAlbumTitle:
                    if let a = value as? String, album == "Unknown Album" { album = a }
                default:
                    break
                }
            }
        }
        
        return Track(title: title, artist: artist, album: album, fileName: uniqueFileName, duration: duration)
    }
    
    enum ImportError: Error {
        case accessDenied
        case unsupportedFormat
    }
}
