//
//  PlaylistDetailView.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//
import SwiftUI
import SwiftData

struct PlaylistDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var playlist: Playlist
    @ObservedObject var audioManager: AudioPlayerManager
    @State private var showEditPlaylist = false
    @State private var showAddTracks = false
    @State private var sortOrder: SortOrder = .custom
    
    enum SortOrder {
        case custom, title, artist
    }
    
    var sortedTracks: [Track] {
        switch sortOrder {
        case .custom:
            return playlist.orderedTracks
        case .title:
            return playlist.orderedTracks.sorted { $0.title < $1.title }
        case .artist:
            return playlist.orderedTracks.sorted { $0.artist < $1.artist }
        }
    }
    
    var body: some View {
        ZStack {
            if playlist.tracks.isEmpty {
                ContentUnavailableView(
                    "No Tracks",
                    systemImage: "music.note",
                    description: Text("Tap + to add tracks to this playlist")
                )
            } else {
                trackList
            }
        }
        .navigationTitle(playlist.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar(content: playlistToolbar)
        .sheet(isPresented: $showAddTracks) {
            AddTracksView(playlist: playlist)
        }
        .sheet(isPresented: $showEditPlaylist) {
            EditPlaylistView(playlist: playlist)
        }
    }

    private var trackList: some View {
        List {
            ForEach(sortedTracks, id: \.id) { track in
                rowView(for: track)
            }
            .onDelete(perform: removeTracks)
            .onMove(perform: moveTracks)
        }
    }

    private func rowView(for track: Track) -> some View {
        TrackRowView(
            track: track,
            isPlaying: audioManager.currentTrack?.id == track.id && audioManager.isPlaying
        )
        .contentShape(Rectangle())
        .onTapGesture {
            play(track: track)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                audioManager.addToQueue(track)
            } label: {
                Label("Add to Queue", systemImage: "text.badge.plus")
            }
            .tint(.blue)
        }
    }
    
    @ToolbarContentBuilder
    func playlistToolbar() -> some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            HStack(spacing: 16) {
                // Sort menu
                Menu {
                    Button(action: { sortOrder = .custom }) {
                        HStack {
                            Text("Custom Order")
                            if sortOrder == .custom {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                    Button(action: { sortOrder = .title }) {
                        HStack {
                            Text("Sort by Title")
                            if sortOrder == .title {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                    Button(action: { sortOrder = .artist }) {
                        HStack {
                            Text("Sort by Artist")
                            if sortOrder == .artist {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }
                
                // Edit playlist (name, description, image)
                Button(action: { showEditPlaylist = true }) {
                    Image(systemName: "pencil")
                }
                
                // Add tracks
                Button(action: { showAddTracks = true }) {
                    Image(systemName: "plus")
                }
                
                // Reorder mode
                EditButton()
            }
        }
    }
    
    private func play(track: Track) {
        let tracks = sortedTracks
        guard let index = tracks.firstIndex(where: { $0.id == track.id }) else { return }
        audioManager.loadQueue(tracks: tracks, startingAt: index)
    }
    
    private func removeTracks(at offsets: IndexSet) {
        let tracksToRemove = offsets.map { sortedTracks[$0] }
        for track in tracksToRemove {
            playlist.tracks.removeAll { $0.id == track.id }
            playlist.trackOrder.removeAll { $0 == track.fileName }
        }
        try? modelContext.save()
    }
    
    private func moveTracks(from source: IndexSet, to destination: Int) {
        guard sortOrder == .custom else { return }
        var order = playlist.trackOrder
        order.move(fromOffsets: source, toOffset: destination)
        playlist.trackOrder = order
        try? modelContext.save()
    }
}
