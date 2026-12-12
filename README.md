# Little Wing Studio

An interactive Flutter educational masterclass built for pro guitarists studying **Jimi Hendrix's live performance of "Little Wing" (Royal Albert Hall, London, February 24, 1969)**.

It pairs elegant, broadcast-style video annotations floating directly over the live performance with a **live synced 22-fret Stratocaster fretboard**, **auto-scrolling 6-string tablature**, **A-B loop engine**, **slow-motion practice speeds**, and **note-by-note stepping** with built-in Eb-tuned Web Audio Stratocaster reference playback.

## Key Capabilities

- **Live Performance Video & Stage Modes**:
  - **Royal Albert Hall (Feb 24, 1969)** and **Winterland Ballroom (Oct 12, 1968)** embedded live streams via the YouTube IFrame Player API on Web.
  - **Custom YouTube URL Loader**: Paste any YouTube concert footage link or 11-character ID and align annotations frame-by-frame with the **Sync Offset** tuner (`-0.2s` / `+0.2s`).
  - **Local Video File Support**: Open your own `.mp4`, `.mov`, or `.webm` concert footage directly in the browser with synced annotations, fretboard, and tablature.
  - **Interactive Stage Synth Mode**: Offline-ready 60 FPS animated stage canvas paired with a Web Audio Stratocaster synthesizer tuned a half-step down (`Eb Ab Db Gb Bb eb`) for slow-motion (`0.5x`, `0.75x`, `0.85x`) and note-by-note dissection.
- **Broadcast-Style Video Annotations**:
  - Live chord symbol, harmonic function, and bar/beat HUD.
  - Floating focal reticle and pointer labels highlighting Hendrix's thumb-over anchors, 12th-fret natural harmonics, unison bends, and pickup/volume transitions.
  - Real-time rig and hand telemetry (`Pickup / Volume`, `Left-Hand Grip`, `Right-Hand Attack`, and `Dynamics`).
- **Synced 22-Fret Stratocaster Fretboard**:
  - Displays active notes with color-coded techniques (thumb-over bass `T`, full/1.5-step bends, slides, hammer-ons/pull-offs, natural harmonic diamonds, and vibrato).
  - Switchable node labels: **Fingers (`T, 1, 2, 3, 4`)**, **Intervals (`R, b3, 5, 9, 11`)**, **Eb Concert Pitch**, or **Relative Standard Pitch**.
  - Toggleable **Scale Ghost Map** (`E Minor Pentatonic`, `E Aeolian`, `G Major Pentatonic`, `A Dorian`, `F Lydian`) and **Next-Event Read-Ahead Ghosts**.
  - Tap any string/fret to audition the exact Eb-tuned pitch.
- **Synced Scrolling 6-String Tablature**:
  - Auto-centers on the active beat with measure dividers, chord symbols, articulation tokens (`12\`, `5h7`, `15b17`, `<12>`, `x`), and `T-BASS` markers.
  - Click any column to seek the video, annotations, and fretboard immediately.
- **Pro Masterclass Inspector & Chapters**:
  - Note-by-note interactive table (click any single note to audition it), deep pro insights comparing Royal Albert Hall '69 live choices against the 1967 *Axis: Bold as Love* studio recording, and one-click section jumping and looping across all 5 chapters (Intro I, Intro II, Verse 1, Verse 2, and the Royal Albert Hall '69 Solo).

## Keyboard Shortcuts

- `Space`: Play / Pause
- `Left Arrow` / `Right Arrow`: Step note-by-note backward / forward
- `[` / `]`: Set A-B loop start / end at current position
- `L`: Toggle A-B loop
- `A`: Audition current voicing or lick

## Architecture

Structured with Flutter MVVM + Repository layering:

```text
lib/
├── main.dart
├── app.dart
├── domain/models/       # GuitarNote, TabEvent, SongSection, VideoCallout, PerformanceSource, StudioPlaybackState
├── data/
│   ├── repositories/    # LittleWingRepository (50-event Royal Albert Hall '69 note-by-note transcription)
│   └── services/        # Platform-aware VideoBridgeService & Web Audio GuitarSynthService
└── ui/
    ├── core/theme/      # StudioColors & StudioTheme ("1969 Electric Lady" console palette)
    └── features/lesson_studio/
        ├── view_models/ # LessonStudioViewModel (clock sync, A-B loop, stepping, auditioning)
        └── views/       # LessonStudioScreen + modular stage, overlay, fretboard, tab & inspector widgets
```

## Running Locally

```bash
flutter pub get
flutter run -d chrome
```

To run tests and static analysis:

```bash
dart analyze
flutter test
flutter build web --release
```
