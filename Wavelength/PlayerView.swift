//
//  PlayerView.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import SwiftUI

struct PlayerView: View {
    @ObservedObject var manager: AudioPlayerManager
    @State private var isScrubbing: Bool = false
    @State private var scrubTime: Double = 0
    @State private var showQueue = false
    
    var body: some View {
        VStack(spacing: 24) {
            
            Spacer()
            
            // Album art
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 280, height: 280)
                
                if let art = manager.albumArt {
                    Image(uiImage: art)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 280, height: 280)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                } else {
                    Image(systemName: "music.note")
                        .font(.system(size: 80))
                        .foregroundColor(.gray)
                }
            }
            .shadow(radius: 10)
            
            // Metadata
            VStack(spacing: 4) {
                Text(manager.currentTrackName)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                
                Text(manager.artistName)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                Text(manager.albumName)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal)
            
            // Scrubber
            VStack(spacing: 4) {
                Slider(
                    value: Binding(
                        get: { isScrubbing ? scrubTime : manager.currentTime },
                        set: { scrubTime = $0 }
                    ),
                    in: 0...max(manager.duration, 1),
                    onEditingChanged: { editing in
                        isScrubbing = editing
                        manager.isScrubbing = editing
                        if !editing {
                            let clamped = min(max(scrubTime, 0), manager.duration - 0.1)
                            manager.seek(to: clamped)
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                isScrubbing = false
                                manager.isScrubbing = false
                                scrubTime = manager.currentTime
                            }
                        }
                    }
                )
                .tint(.primary)
                
                HStack {
                    Text(formatTime(isScrubbing ? scrubTime : manager.currentTime))
                    Spacer()
                    Text(formatTime(manager.duration))
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            
            // Main controls
            HStack(spacing: 40) {
                
                // Shuffle Button
                Button(action: { manager.toggleShuffle() }) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 20))
                        .foregroundColor(manager.isShuffled ? .accentColor : .secondary)
                }
                
                // Skip Before Button
                Button(action: { manager.skipToPrevious() }) {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 28))
                }
                
                // Play Pause Button
                Button(action: { manager.togglePlayPause() }) {
                    Image(systemName: manager.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 64))
                }
                
                // Skip Next Button
                Button(action: { manager.skipToNext() }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 28))
                }
                
                // Repeat Button
                Button(action: { manager.toggleRepeat() }) {
                    Image(systemName: manager.repeatMode == .one ? "repeat.1" : "repeat")
                        .font(.system(size: 20))
                        .foregroundColor(manager.repeatMode == .off ? .secondary : .accentColor)
                }
            }
            .foregroundColor(.primary)
            
            // Queue button
            Button(action: { showQueue = true }) {
                Image(systemName: "list.bullet")
                    .font(.system(size: 20))
                    .foregroundColor(.secondary)
            }
            .sheet(isPresented: $showQueue) {
                QueueView(manager: manager)
            }
            
            Spacer()
        }
        .padding()
    }
    
    func formatTime(_ seconds: Double) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
