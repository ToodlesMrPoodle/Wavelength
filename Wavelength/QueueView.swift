//
//  QueueView.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import SwiftUI
import SwiftData

struct QueueView: View {
    @ObservedObject var manager: AudioPlayerManager
    @Environment(\.dismiss) var dismiss
    @Query(sort: \Track.title) private var allTracks: [Track]
    @State private var showAddToQueue = false
    
    var body: some View {
        NavigationStack {
            List {
                if manager.queue.isEmpty {
                    ContentUnavailableView(
                        "Queue is Empty",
                        systemImage: "list.bullet",
                        description: Text("Play some tracks to build a queue")
                    )
                } else {
                    ForEach(Array(manager.queue.enumerated()), id: \.element.id) { index, item in
                        HStack(spacing: 12) {
                            if index == manager.currentIndex {
                                Image(systemName: "waveform")
                                    .foregroundColor(.accentColor)
                                    .frame(width: 20)
                            } else {
                                Text("\(index + 1)")
                                    .foregroundColor(.secondary)
                                    .frame(width: 20)
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.track.title)
                                    .fontWeight(index == manager.currentIndex ? .semibold : .regular)
                                    .foregroundColor(index == manager.currentIndex ? .accentColor : .primary)
                                    .lineLimit(1)
                                
                                Text(item.track.artist)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            
                            Spacer()
                            
                            Text(formatDuration(item.track.duration))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            manager.currentIndex = index
                            if let url = item.track.fileURL {
                                manager.loadAudio(url: url)
                                manager.play()
                            }
                        }
                        // Swipe left to remove from queue
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            if index != manager.currentIndex {
                                Button(role: .destructive) {
                                    manager.removeFromQueue(at: IndexSet([index]))
                                } label: {
                                    Label("Remove", systemImage: "minus.circle")
                                }
                            }
                        }
                    }
                    .onMove { source, destination in
                        manager.moveInQueue(from: source, to: destination)
                    }
                }
            }
            .navigationTitle("Up Next")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        Button(action: { showAddToQueue = true }) {
                            Image(systemName: "plus")
                        }
                        EditButton()
                    }
                }
            }
            .sheet(isPresented: $showAddToQueue) {
                AddToQueueView(manager: manager)
            }
        }
    }
    
    func formatDuration(_ seconds: Double) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
