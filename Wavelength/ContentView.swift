//
//  ContentView.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//
import SwiftUI
import SwiftData
import AVFoundation

struct ContentView: View {
    @StateObject private var audioManager = AudioPlayerManager()
    @Environment(\.modelContext) private var modelContext
    @Query private var existingTracks: [Track]
    
    var body: some View {
        TabView {
            LibraryView(audioManager: audioManager)
                .tabItem {
                    Label("Library", systemImage: "music.note.list")
                }
            
            PlaylistsView(audioManager: audioManager)
                .tabItem {
                    Label("Playlists", systemImage: "list.star")
                }
            
            PlayerView(manager: audioManager)
                .tabItem {
                    Label("Now Playing", systemImage: "play.circle")
                }
        }
        .onAppear {
            scanDocumentsForTracks()
        }
    }
    
    private func scanDocumentsForTracks() {
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let supportedExtensions = ["mp3", "m4a", "aac", "wav", "aiff", "aif", "caf"]
        
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: documentsURL,
            includingPropertiesForKeys: nil
        ) else { return }
        
        let existingFileNames = Set(existingTracks.map { $0.fileName })
        
        for fileURL in files {
            let ext = fileURL.pathExtension.lowercased()
            guard supportedExtensions.contains(ext) else { continue }
            guard !existingFileNames.contains(fileURL.lastPathComponent) else { continue }
            
            Task {
                do {
                    let asset = AVURLAsset(url: fileURL)
                    var title = fileURL.deletingPathExtension().lastPathComponent
                    var artist = "Unknown Artist"
                    var album = "Unknown Album"
                    var duration = 0.0
                    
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
                        default: break
                        }
                    }
                    
                    let track = Track(
                        title: title,
                        artist: artist,
                        album: album,
                        fileName: fileURL.lastPathComponent,
                        duration: duration
                    )
                    
                    await MainActor.run {
                        modelContext.insert(track)
                        try? modelContext.save()
                    }
                } catch {
                    print("Failed to scan \(fileURL.lastPathComponent): \(error)")
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
