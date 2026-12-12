//
//  AudioPlayerManager.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import AVFoundation
import Combine
import SwiftUI

enum RepeatMode {
    case off, one, all
}

class AudioPlayerManager: NSObject, ObservableObject, AVAudioPlayerDelegate {
    
    private var player: AVAudioPlayer?
    private var currentURL: URL?
    private var timer: Timer?
    
    // MARK: - Queue
    @Published var queue: [QueueItem] = []
    @Published var currentIndex: Int = 0
    @Published var isShuffled: Bool = false
    @Published var repeatMode: RepeatMode = .off
    var originalQueue: [QueueItem] = []
    
    @Published var isPlaying: Bool = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    @Published var currentTrackName: String = "No Track Loaded"
    @Published var albumArt: UIImage? = nil
    @Published var artistName: String = "Unknown Artist"
    @Published var albumName: String = "Unknown Album"
    
    var isScrubbing: Bool = false
    
    static let supportedFormats = ["mp3", "m4a", "aac", "wav", "aiff", "aif", "caf"]
    
    override init() {
        super.init()
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Audio session error: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Queue Management
    func loadQueue(tracks: [Track], startingAt index: Int) {
        originalQueue = tracks.map { QueueItem(track: $0) }
        queue = originalQueue
        currentIndex = index
        if isShuffled {
            shuffleQueue(keepingCurrentAt: index)
        }
        guard currentIndex < queue.count else { return }
        loadAudio(url: queue[currentIndex].track.fileURL!)
        play()
    }
    
    func addToQueue(_ track: Track) {
        let item = QueueItem(track: track)
        let insertIndex = min(currentIndex + 1, queue.count)
        queue.insert(item, at: insertIndex)
        originalQueue.insert(item, at: insertIndex)
    }
    
    func removeFromQueue(at offsets: IndexSet) {
        // Don't allow removing currently playing item
        let filtered = offsets.filter { $0 != currentIndex }
        queue.remove(atOffsets: IndexSet(filtered))
        originalQueue.remove(atOffsets: IndexSet(filtered))
        // Adjust currentIndex if items removed before it
        let removedBefore = filtered.filter { $0 < currentIndex }.count
        currentIndex -= removedBefore
    }
    
    func moveInQueue(from source: IndexSet, to destination: Int) {
        // Save the ID of the currently playing item before moving
        let playingID = currentIndex < queue.count ? queue[currentIndex].id : nil
        
        queue.move(fromOffsets: source, toOffset: destination)
        originalQueue.move(fromOffsets: source, toOffset: destination)
        
        // Find where the playing item ended up after the move
        if let playingID,
           let newIndex = queue.firstIndex(where: { $0.id == playingID }) {
            currentIndex = newIndex
        }
    }
    
    // MARK: - Current Track
    var currentTrack: Track? {
        guard !queue.isEmpty, currentIndex < queue.count else { return nil }
        return queue[currentIndex].track
    }
    
    func skipToNext() {
        guard !queue.isEmpty else { return }
        
        switch repeatMode {
        case .one:
            player?.currentTime = 0
            currentTime = 0
            player?.play()
            return
        case .all:
            currentIndex = (currentIndex + 1) % queue.count
        case .off:
            if currentIndex < queue.count - 1 {
                currentIndex += 1
            } else {
                isPlaying = false
                currentTime = 0
                stopTimer()
                return
            }
        }
        
        while currentIndex < queue.count {
            if let url = queue[currentIndex].track.fileURL,
               FileManager.default.fileExists(atPath: url.path) {
                break
            }
            queue.remove(at: currentIndex)
            if currentIndex >= queue.count {
                isPlaying = false
                currentTime = 0
                stopTimer()
                return
            }
        }
        
        guard let url = queue[currentIndex].track.fileURL else { return }
        loadAudio(url: url)
        play()
    }
    
    func skipToPrevious() {
        guard !queue.isEmpty else { return }
        
        if currentTime > 3 {
            player?.currentTime = 0
            currentTime = 0
            return
        }
        
        if currentIndex > 0 {
            currentIndex -= 1
        } else if repeatMode == .all {
            currentIndex = queue.count - 1
        } else {
            player?.currentTime = 0
            currentTime = 0
            return
        }
        
        guard let url = queue[currentIndex].track.fileURL else { return }
        loadAudio(url: url)
        play()
    }
    
    // MARK: - Shuffle
    func toggleShuffle() {
        guard !queue.isEmpty else { return }
        isShuffled.toggle()
        if isShuffled {
            shuffleQueue(keepingCurrentAt: currentIndex)
        } else {
            let currentItem = queue[currentIndex]
            queue = originalQueue
            currentIndex = queue.firstIndex(where: { $0.id == currentItem.id }) ?? 0
        }
    }
    
    private func shuffleQueue(keepingCurrentAt index: Int) {
        guard !queue.isEmpty else { return }
        let currentItem = queue[index]
        var rest = queue.filter { $0.id != currentItem.id }
        rest.shuffle()
        queue = [currentItem] + rest
        currentIndex = 0
    }
    
    // MARK: - Repeat
    func toggleRepeat() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
    }
    
    // MARK: - Load Audio
    func loadAudio(url: URL) {
        do {
            currentURL = url
            player = try AVAudioPlayer(contentsOf: url)
            player?.delegate = self
            player?.prepareToPlay()
            duration = player?.duration ?? 0
            currentTime = 0
            currentTrackName = url.deletingPathExtension().lastPathComponent
            albumArt = nil
            artistName = "Unknown Artist"
            albumName = "Unknown Album"
            loadMetadata(url: url)
        } catch {
            print("Error loading audio: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Controls
    func play() {
        if currentTime >= duration - 0.5 {
            player?.currentTime = 0
            currentTime = 0
        }
        player?.play()
        isPlaying = true
        startTimer()
    }
    
    func pause() {
        player?.pause()
        isPlaying = false
        stopTimer()
    }
    
    func togglePlayPause() {
        isPlaying ? pause() : play()
    }
    
    func seek(to time: Double) {
        let wasPlaying = isPlaying
        let clampedTime = min(max(time, 0), duration - 0.1)
        player?.currentTime = clampedTime
        currentTime = clampedTime
        if wasPlaying {
            player?.play()
        }
    }
    
    // MARK: - Timer
    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            guard let self, let player = self.player else { return }
            DispatchQueue.main.async {
                guard !self.isScrubbing, player.isPlaying else { return }
                let time = player.currentTime
                if time != self.currentTime {
                    self.currentTime = time
                }
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    // MARK: - AVAudioPlayerDelegate
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            self.stopTimer()
            self.skipToNext()
        }
    }
    
    // MARK: - Metadata
    func loadMetadata(url: URL) {
        let asset = AVURLAsset(url: url)
        Task {
            do {
                let metadata = try await asset.load(.commonMetadata)
                for item in metadata {
                    let value = try await item.load(.value)
                    switch item.commonKey {
                    case .commonKeyTitle:
                        if let title = value as? String {
                            await MainActor.run { self.currentTrackName = title }
                        }
                    case .commonKeyArtist:
                        if let artist = value as? String {
                            await MainActor.run { self.artistName = artist }
                        }
                    case .commonKeyAlbumName:
                        if let album = value as? String {
                            await MainActor.run { self.albumName = album }
                        }
                    case .commonKeyArtwork:
                        if let data = value as? Data, let image = UIImage(data: data) {
                            await MainActor.run { self.albumArt = image }
                        } else if let dataValue = value as? AVMetadataItem,
                                  let data = dataValue.dataValue,
                                  let image = UIImage(data: data) {
                            await MainActor.run { self.albumArt = image }
                        }
                    default:
                        break
                    }
                }
                
                let id3Metadata = try await asset.loadMetadata(for: .id3Metadata)
                for item in id3Metadata {
                    let value = try await item.load(.value)
                    switch item.identifier {
                    case .id3MetadataTitleDescription:
                        if let title = value as? String,
                           self.currentTrackName == url.deletingPathExtension().lastPathComponent {
                            await MainActor.run { self.currentTrackName = title }
                        }
                    case .id3MetadataLeadPerformer:
                        if let artist = value as? String, self.artistName == "Unknown Artist" {
                            await MainActor.run { self.artistName = artist }
                        }
                    case .id3MetadataAlbumTitle:
                        if let album = value as? String, self.albumName == "Unknown Album" {
                            await MainActor.run { self.albumName = album }
                        }
                    case .id3MetadataAttachedPicture:
                        if let data = value as? Data, let image = UIImage(data: data) {
                            await MainActor.run { if self.albumArt == nil { self.albumArt = image } }
                        } else if let dict = value as? [String: Any],
                                  let data = dict["data"] as? Data,
                                  let image = UIImage(data: data) {
                            await MainActor.run { if self.albumArt == nil { self.albumArt = image } }
                        }
                    default:
                        break
                    }
                }
                
                if await self.albumArt == nil {
                    await self.extractArtwork(url: url)
                }
                
            } catch {
                print("Metadata error: \(error.localizedDescription)")
            }
        }
    }
    
    func extractArtwork(url: URL) async {
        let asset = AVURLAsset(url: url)
        let formats: [AVMetadataFormat] = [.id3Metadata, .iTunesMetadata, .quickTimeMetadata]
        for format in formats {
            guard let formatMetadata = try? await asset.loadMetadata(for: format) else { continue }
            for item in formatMetadata {
                guard let value = try? await item.load(.value) else { continue }
                var imageData: Data? = nil
                if let data = value as? Data {
                    imageData = data
                } else if let dict = value as? [String: Any] {
                    imageData = dict["data"] as? Data
                }
                if let data = imageData, let image = UIImage(data: data) {
                    await MainActor.run { self.albumArt = image }
                    return
                }
            }
        }
    }
}
