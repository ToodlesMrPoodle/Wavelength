# Wavelength

A native iOS music player for the audio files you already own. Import songs from the Files app, organize them into playlists, and play them with a full play queue. No streaming service or account needed.

Built with **Swift**, **SwiftUI**, **SwiftData** and **AVFoundation**.

<p>
  <img src="docs/library.png" width="250" alt="Library">
  <img src="docs/player.png" width="250" alt="Now Playing">
  <img src="docs/queue.png" width="250" alt="Up Next queue">
</p>

<sub>Screenshots use generated demo tracks and artwork; the artists and albums are fictional.</sub>

## Features

- **Import local audio** (MP3, M4A, AAC, WAV, AIFF, CAF) from the Files app. Files are copied into the app's sandbox, so they stay available.
- **Automatic metadata**: title, artist, album and album art are read from the file. If one tag format is missing, it falls back to common, ID3, iTunes or QuickTime metadata.
- **Library** with search, swipe to add to queue or remove, and sorting by date added, title or artist.
- **Playlists**: create, rename, add a description and cover photo (PhotosPicker), drag to reorder, swipe to delete, and sort by custom order, title or artist.
- **Now Playing**: album art, scrubbing, play/pause, next/previous (previous restarts the track if you're more than 3 s in).
- **Play queue**:
  - "Play next" insertion and drag-to-reorder;
  - shuffle that restores the original order when turned off;
  - repeat off / all / one;
  - tracks whose files are missing are skipped automatically.

## Architecture

```
Wavelength/
├── WavelengthApp.swift        App entry; SwiftData container for Track + Playlist
├── Models
│   ├── Track.swift            @Model: metadata + file name in Documents/
│   ├── Playlist.swift         @Model: tracks, custom order, description, cover image
│   └── QueueItem.swift        Queue slot (unique ID per slot, so a track can appear twice)
├── Playback
│   ├── AudioPlayerManager.swift  ObservableObject wrapping AVAudioPlayer: queue,
│   │                             shuffle/repeat, progress timer, async metadata loading
│   └── FileImporter.swift        Security-scoped import → copy to sandbox → read metadata
└── Views
    ├── ContentView.swift      Tabs: Library · Playlists · Now Playing
    ├── LibraryView.swift, TrackRowView.swift
    ├── PlaylistsView.swift, PlaylistDetailView.swift, PlaylistRowView.swift, EditPlaylistView.swift
    ├── PlayerView.swift, QueueView.swift
    └── AddTracksView.swift, AddToQueueView.swift
```

How the pieces fit:
- **SwiftData** persists the library and playlists. Views read them with `@Query`.
- A single **`AudioPlayerManager`** owns playback state and publishes it to SwiftUI through `@Published` properties.
- Imported files get **UUID file names**, so two songs called `track01.mp3` never collide. `Track` stores only the file name and rebuilds the full URL when it's needed, so the library survives app-container path changes between installs.
- Metadata and artwork load with **async/await `AVAsset` APIs**. UI updates are sent back to the main actor.

## Running it

Requirements: Xcode 26+, iOS 26.2+.

1. Open `Wavelength.xcodeproj` in Xcode.
2. Select an iPhone simulator or a connected device and press **Run**.
3. In the Library tab, tap **+** and pick some audio files. On the simulator, drag files into the Files app first.

## Roadmap

- Background playback and lock-screen controls (`audio` background mode, `MPNowPlayingInfoCenter`, `MPRemoteCommandCenter`)
- Unit tests for queue logic (shuffle/repeat/reorder)
- Albums and artists views
