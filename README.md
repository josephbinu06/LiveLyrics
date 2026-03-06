# LiveLyrics

A native iOS app that displays **synced lyrics on your Lock Screen** as a Live Activity while you listen to music on Apple Music.

## Features

- **Live Activity on Lock Screen** -- real-time synced lyrics appear as a Live Activity, updating as the song plays
- **Dynamic Island support** -- lyrics show in both compact and expanded Dynamic Island views
- **In-app karaoke view** -- scrolling, animated lyrics with highlighting, scale, and blur effects
- **Background execution** -- lyrics keep syncing even when the app is in the background or the phone is locked
- **Seamless song transitions** -- the Live Activity updates in-place when songs change (no restart needed)
- **Automatic lyric fetching** -- uses [LRCLIB](https://lrclib.net), a free API for time-synced LRC lyrics

## Architecture

```
Apple Music (MPMusicPlayerController)
    │
    ├── NowPlayingMonitor ──── detects song + playback state
    │
    ├── LRCLIBService ──────── fetches synced lyrics from lrclib.net
    │
    ├── LRCParser ──────────── parses LRC format into timed lines
    │
    ├── LyricSyncEngine ────── matches playback time to lyric lines
    │
    ├── LyricsActivityManager ─ pushes updates to ActivityKit
    │
    └── LiveLyricsCoordinator ─ orchestrates everything (background-safe)
```

## Project Structure

```
LiveLyrics/
├── LiveLyricsApp.swift              # App entry point
├── ContentView.swift                # Main UI (karaoke view, toggle)
├── Models/
│   └── LyricsActivityAttributes.swift   # ActivityKit data model
├── Activity/
│   └── LyricsActivityManager.swift      # Live Activity lifecycle
├── Services/
│   ├── NowPlayingMonitor.swift          # Apple Music playback observer
│   ├── LRCLIBService.swift              # Lyrics API client
│   ├── LRCParser.swift                  # LRC format parser
│   ├── LyricSyncEngine.swift            # Playback-to-lyric sync
│   ├── LiveLyricsCoordinator.swift      # Background-safe coordinator
│   └── BackgroundAudioPlayer.swift      # Silent audio for background execution
│
LiveLyricsWidget/
├── LiveLyricsWidgetBundle.swift     # Widget extension entry point
└── LyricsLiveActivity.swift         # Lock Screen + Dynamic Island UI
```

## Requirements

- iOS 18.0+
- Xcode 16.0+
- Physical iPhone (Live Activities don't work in the simulator)
- Apple Music (Spotify support not yet implemented)

## Setup

1. Clone the repository
2. Open `LiveLyrics.xcodeproj` in Xcode
3. Select your **development team** under Signing & Capabilities for both the `LiveLyrics` and `LiveLyricsWidgetExtension` targets
4. Connect your iPhone, select it as the run destination
5. Build and run (Cmd+R)

## Usage

1. Open the app and grant Apple Music access when prompted
2. Play a song in Apple Music
3. Tap **"Start Lock Screen Lyrics"** to enable the Live Activity
4. Lock your phone -- lyrics appear on your Lock Screen and Dynamic Island

## How It Works

- **Background execution**: A silent audio session (8kHz, near-zero volume, mixed with Apple Music) keeps the app alive indefinitely in the background using the `audio` background mode.
- **GCD timers**: Uses `DispatchSourceTimer` instead of `Timer` for reliable background execution -- RunLoop-based timers stop firing when the app is suspended, but GCD timers don't.
- **Smart scheduling**: The sync engine calculates the exact timestamp of the next lyric line and only wakes up then, rather than polling at a fixed interval.
- **NotificationCenter observers**: Song changes and playback state are detected via `MPMusicPlayerController` notifications (not SwiftUI `onChange`), so they fire even when the app is fully backgrounded.

## Limitations

- **Always-On Display**: iOS throttles Live Activity updates on AOD (1Hz refresh). Lyrics update less frequently when the screen is dimmed but catch up instantly when you wake the phone.
- **Lyrics availability**: Not every song has synced lyrics on LRCLIB. The app shows a fallback message when lyrics aren't found.
- **Apple Music only**: Currently uses `MPMusicPlayerController.systemMusicPlayer`. Spotify support could be added via `MPNowPlayingInfoCenter`.

## License

MIT
