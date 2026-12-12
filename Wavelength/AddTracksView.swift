//
//  AddTracksView.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import SwiftUI
import SwiftData

struct AddTracksView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) var dismiss
    @Query(sort: \Track.title) private var allTracks: [Track]
    @Bindable var playlist: Playlist
    
    @State private var searchText = ""
    @State private var selectedTracks: Set<UUID> = []
    @State private var duplicateWarnings: Set<UUID> = []
    
    var filteredTracks: [Track] {
        if searchText.isEmpty { return allTracks }
        return allTracks.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.artist.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        NavigationStack {
            List(filteredTracks) { track in
                HStack(spacing: 12) {
                    // Checkmark selection
                    Image(systemName: selectedTracks.contains(track.id) ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(selectedTracks.contains(track.id) ? .accentColor : .secondary)
                        .font(.system(size: 22))
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(track.title)
                            .fontWeight(.medium)
                            .lineLimit(1)
                        
                        HStack(spacing: 4) {
                            Text(track.artist)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            // Duplicate warning
                            if duplicateWarnings.contains(track.id) {
                                Text("· Already in playlist")
                                    .font(.caption)
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                    
                    Spacer()
                    
                    Text(formatDuration(track.duration))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    toggleSelection(track: track)
                }
            }
            .searchable(text: $searchText, prompt: "Search tracks")
            .navigationTitle("Add Tracks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add \(selectedTracks.isEmpty ? "" : "(\(selectedTracks.count))")") {
                        addSelectedTracks()
                        dismiss()
                    }
                    .disabled(selectedTracks.isEmpty)
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                // Mark tracks already in the playlist
                let existingFileNames = Set(playlist.tracks.map { $0.fileName })
                duplicateWarnings = Set(
                    allTracks.filter { existingFileNames.contains($0.fileName) }.map { $0.id }
                )
            }
        }
    }
    
    private func toggleSelection(track: Track) {
        if selectedTracks.contains(track.id) {
            selectedTracks.remove(track.id)
        } else {
            selectedTracks.insert(track.id)
        }
    }
    
    private func addSelectedTracks() {
        let tracksToAdd = allTracks.filter { selectedTracks.contains($0.id) }
        for track in tracksToAdd {
            // Skip if already in playlist
            if !playlist.tracks.contains(where: { $0.id == track.id }) {
                playlist.tracks.append(track)
                playlist.trackOrder.append(track.fileName)
            }
        }
        try? modelContext.save()
    }
    
    func formatDuration(_ seconds: Double) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
