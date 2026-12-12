//
//  LibraryView.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import SwiftUI
import SwiftData
internal import UniformTypeIdentifiers

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Track.dateAdded, order: .reverse) private var tracks: [Track]
    @ObservedObject var audioManager: AudioPlayerManager
    
    @State private var showFilePicker = false
    @State private var isImporting = false
    @State private var importError: String? = nil
    @State private var sortOrder: LibrarySortOrder = .dateAdded
    
    enum LibrarySortOrder {
        case dateAdded, title, artist
    }
    
    var sortedTracks: [Track] {
        switch sortOrder {
        case .dateAdded: return tracks
        case .title: return tracks.sorted { $0.title < $1.title }
        case .artist: return tracks.sorted { $0.artist < $1.artist }
        }
    }
    
    // Tracks the currently playing track by matching queue index
    var nowPlayingTrack: Track? {
        guard !audioManager.queue.isEmpty,
              audioManager.currentIndex < audioManager.queue.count else { return nil }
        return audioManager.queue[audioManager.currentIndex].track
    }
    
    var body: some View {
        NavigationStack {
            List {
                if tracks.isEmpty {
                    ContentUnavailableView(
                        "No Tracks Yet",
                        systemImage: "music.note",
                        description: Text("Tap the + button to import audio files")
                    )
                } else {
                    ForEach(sortedTracks) { track in
                        TrackRowView(
                            track: track,
                            isPlaying: nowPlayingTrack?.id == track.id && audioManager.isPlaying
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            play(track: track)
                        }
                        // Swipe right — add to queue
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            Button {
                                audioManager.addToQueue(track)
                            } label: {
                                Label("Add to Queue", systemImage: "text.badge.plus")
                            }
                            .tint(.blue)
                        }
                        // Swipe left — remove from library (NOT from disk)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                removeFromLibrary(track: track)
                            } label: {
                                Label("Remove", systemImage: "minus.circle")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Library")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button(action: { sortOrder = .dateAdded }) {
                            HStack {
                                Text("Date Added")
                                if sortOrder == .dateAdded { Image(systemName: "checkmark") }
                            }
                        }
                        Button(action: { sortOrder = .title }) {
                            HStack {
                                Text("Title")
                                if sortOrder == .title { Image(systemName: "checkmark") }
                            }
                        }
                        Button(action: { sortOrder = .artist }) {
                            HStack {
                                Text("Artist")
                                if sortOrder == .artist { Image(systemName: "checkmark") }
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showFilePicker = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .overlay {
                if isImporting {
                    ZStack {
                        Color.black.opacity(0.3).ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView()
                            Text("Importing...")
                                .foregroundColor(.white)
                        }
                        .padding(24)
                        .background(Color.gray.opacity(0.8))
                        .cornerRadius(16)
                    }
                }
            }
            .fileImporter(
                isPresented: $showFilePicker,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: true
            ) { result in
                handleImport(result: result)
            }
            .alert("Import Error", isPresented: .constant(importError != nil)) {
                Button("OK") { importError = nil }
            } message: {
                Text(importError ?? "")
            }
        }
    }
    
    // MARK: - Play
    private func play(track: Track) {
        guard let index = sortedTracks.firstIndex(where: { $0.id == track.id }) else { return }
        audioManager.loadQueue(tracks: Array(sortedTracks), startingAt: index)
    }
    
    // MARK: - Remove from library only — file stays on disk
    private func removeFromLibrary(track: Track) {
        // Remove from queue if present — compare against nested track id
        audioManager.queue.removeAll { $0.track.id == track.id }
        audioManager.originalQueue.removeAll { $0.track.id == track.id }
        // Adjust currentIndex if needed
        if audioManager.currentIndex >= audioManager.queue.count {
            audioManager.currentIndex = max(audioManager.queue.count - 1, 0)
        }
        // Remove from SwiftData only — NOT from disk
        modelContext.delete(track)
        try? modelContext.save()
    }
    
    // MARK: - Import
    private func handleImport(result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            isImporting = true
            Task {
                for url in urls {
                    do {
                        let track = try await FileImporter.importTrack(url: url)
                        await MainActor.run {
                            modelContext.insert(track)
                        }
                    } catch {
                        await MainActor.run {
                            importError = "Failed to import \(url.lastPathComponent)"
                        }
                    }
                }
                await MainActor.run {
                    isImporting = false
                }
            }
        case .failure(let error):
            importError = error.localizedDescription
        }
    }
}
