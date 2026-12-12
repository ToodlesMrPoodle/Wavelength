//
//  TrackRowView.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import SwiftUI
import AVFoundation
import UIKit

struct TrackRowView: View {
    let track: Track
    let isPlaying: Bool
    @State private var artwork: UIImage? = nil
    
    var body: some View {
        HStack(spacing: 12) {
            // Album art thumbnail
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 48, height: 48)
                
                if let art = artwork {
                    Image(uiImage: art)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 48, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                } else {
                    Image(systemName: isPlaying ? "waveform" : "music.note")
                        .foregroundColor(isPlaying ? .accentColor : .gray)
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(track.title)
                    .font(.body)
                    .fontWeight(.medium)
                    .lineLimit(1)
                    .foregroundColor(isPlaying ? .accentColor : .primary)
                
                Text(track.artist)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            Text(formatDuration(track.duration))
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
        .task {
            await loadArtwork()
        }
    }
    
    private func loadArtwork() async {
        guard let url = track.fileURL else { return }
        let asset = AVURLAsset(url: url)
        
        // Try common metadata first
        if let metadata = try? await asset.load(.commonMetadata) {
            for item in metadata {
                if item.commonKey == .commonKeyArtwork,
                   let value = try? await item.load(.value) {
                    if let data = value as? Data, let image = UIImage(data: data) {
                        await MainActor.run { artwork = image }
                        return
                    }
                }
            }
        }
        
        // ID3 fallback
        if let id3 = try? await asset.loadMetadata(for: .id3Metadata) {
            for item in id3 {
                if item.identifier == .id3MetadataAttachedPicture,
                   let value = try? await item.load(.value) {
                    if let data = value as? Data, let image = UIImage(data: data) {
                        await MainActor.run { artwork = image }
                        return
                    } else if let dict = value as? [String: Any],
                              let data = dict["data"] as? Data,
                              let image = UIImage(data: data) {
                        await MainActor.run { artwork = image }
                        return
                    }
                }
            }
        }
        
        // iTunes fallback
        if let itunes = try? await asset.loadMetadata(for: .iTunesMetadata) {
            for item in itunes {
                if let value = try? await item.load(.value),
                   let data = value as? Data,
                   let image = UIImage(data: data) {
                    await MainActor.run { artwork = image }
                    return
                }
            }
        }
    }
    
    func formatDuration(_ seconds: Double) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
