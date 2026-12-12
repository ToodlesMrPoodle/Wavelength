//
//  AddToQueueView.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import SwiftUI
import SwiftData

struct AddToQueueView: View {
    @Environment(\.dismiss) var dismiss
    @Query(sort: \Track.title) private var allTracks: [Track]
    @ObservedObject var manager: AudioPlayerManager
    @State private var searchText = ""
    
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
                    VStack(alignment: .leading, spacing: 4) {
                        Text(track.title)
                            .fontWeight(.medium)
                            .lineLimit(1)
                        Text(track.artist)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Button(action: {
                        manager.addToQueue(track)
                    }) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(.accentColor)
                            .font(.system(size: 24))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
            }
            .searchable(text: $searchText, prompt: "Search tracks")
            .navigationTitle("Add to Queue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
