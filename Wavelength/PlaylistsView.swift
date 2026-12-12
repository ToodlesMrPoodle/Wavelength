//
//  PlaylistsView.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import SwiftUI
import SwiftData

struct PlaylistsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Playlist.dateCreated, order: .reverse) private var playlists: [Playlist]
    @ObservedObject var audioManager: AudioPlayerManager
    
    @State private var showCreatePlaylist = false
    @State private var newPlaylistName = ""
    
    var body: some View {
        NavigationStack {
            List {
                if playlists.isEmpty {
                    ContentUnavailableView(
                        "No Playlists Yet",
                        systemImage: "music.note.list",
                        description: Text("Tap + to create your first playlist")
                    )
                } else {
                    ForEach(playlists) { playlist in
                        NavigationLink(destination: PlaylistDetailView(
                            playlist: playlist,
                            audioManager: audioManager
                        )) {
                            PlaylistRowView(playlist: playlist)
                        }
                    }
                    .onDelete(perform: deletePlaylists)
                }
            }
            .navigationTitle("Playlists")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showCreatePlaylist = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .alert("New Playlist", isPresented: $showCreatePlaylist) {
                TextField("Playlist name", text: $newPlaylistName)
                Button("Create") {
                    guard !newPlaylistName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    let playlist = Playlist(name: newPlaylistName)
                    modelContext.insert(playlist)
                    try? modelContext.save()
                    newPlaylistName = ""
                }
                Button("Cancel", role: .cancel) {
                    newPlaylistName = ""
                }
            } message: {
                Text("Enter a name for your playlist")
            }
        }
    }
    
    private func deletePlaylists(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(playlists[index])
        }
        try? modelContext.save()
    }
}
