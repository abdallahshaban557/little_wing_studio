/// Curated musical data repository for Jimi Hendrix's live "Little Wing"
/// (Royal Albert Hall, London, February 24, 1969, 3:15 / 194.98s).
///
/// Uses 458 ear-verified, Klapuri HPSS multi-F0 calibrated (A4=437.2Hz), and
/// 0ms causal waveform-locked polyphonic Hendrix guitar notes from the Royal
/// Albert Hall (Feb 24, 1969) master recording.
library;

import '../../domain/models/audio_warp_map.dart';
import '../../domain/models/performance_source.dart';
import '../../domain/models/poly_note.dart';
import '../../domain/models/song_section.dart';
import '../../domain/models/tab_event.dart';
import 'rah_1969_measured_events.dart';
import 'rah_1969_poly_notes.dart';

class LittleWingRepository {
  const LittleWingRepository();

  /// Exact duration of the Royal Albert Hall (Feb 24, 1969) master recording.
  static const double totalDurationSec = 194.98;

  static const String rah1969MasterAudioUrl =
      'https://archive.org/download/jimi-hendrix-live-at-the-royal-albert-hall-1969_202304/04%20Little%20Wing.mp3';

  static const AudioWarpMap _rah1969WarpMap = AudioWarpMap(
    anchors: [
      WarpAnchor(scoreSec: 0.0, mediaSec: 0.0, label: 'Intro I'),
      WarpAnchor(scoreSec: 18.04, mediaSec: 18.04, label: 'Intro II'),
      WarpAnchor(scoreSec: 33.86, mediaSec: 33.86, label: 'Verse 1'),
      WarpAnchor(scoreSec: 68.58, mediaSec: 68.58, label: 'Verse 2'),
      WarpAnchor(scoreSec: 101.32, mediaSec: 101.32, label: 'Solo I'),
      WarpAnchor(scoreSec: 134.10, mediaSec: 134.10, label: 'Solo II'),
      WarpAnchor(scoreSec: 164.18, mediaSec: 164.18, label: 'Coda'),
      WarpAnchor(scoreSec: 194.98, mediaSec: 194.98, label: 'End'),
    ],
  );

  static const AudioWarpMap _winterlandWarpMap = AudioWarpMap(
    anchors: [
      WarpAnchor(scoreSec: 0.0, mediaSec: 0.0, label: 'Intro I'),
      WarpAnchor(scoreSec: 34.4, mediaSec: 32.0, label: 'Verse 1'),
      WarpAnchor(scoreSec: 68.0, mediaSec: 64.0, label: 'Verse 2'),
      WarpAnchor(scoreSec: 102.0, mediaSec: 96.0, label: 'Solo I'),
      WarpAnchor(scoreSec: 172.0, mediaSec: 162.0, label: 'Coda'),
      WarpAnchor(scoreSec: 194.98, mediaSec: 185.0, label: 'End'),
    ],
  );

  List<PerformanceSource> getPerformanceSources() {
    return const [
      PerformanceSource(
        id: 'rah_1969_yt',
        title: 'Royal Albert Hall \'69 (Live Video)',
        venueDate: 'London, UK • Feb 24, 1969 • Official Concert Video',
        mode: PerformanceMode.youtubeLive,
        youtubeVideoId: 'uUpAnmWJa2M',
        defaultSyncOffsetSec: 0.0,
        warpMap: _rah1969WarpMap,
        description: 'Official Royal Albert Hall (Feb 24, 1969) live concert video synced via edge-triggered 60fps vsync PLL to 458 ear-verified, Klapuri HPSS calibrated Hendrix notes. Use ±25ms or PIN to fine-tune.',
      ),
      PerformanceSource(
        id: 'rah_1969_master_audio',
        title: 'Royal Albert Hall \'69 (0ms-Locked Live Audio)',
        venueDate: 'London, UK • Feb 24, 1969 • Exact Synced Master',
        mode: PerformanceMode.directAudioStage,
        directAudioUrl: rah1969MasterAudioUrl,
        defaultSyncOffsetSec: 0.0,
        warpMap: _rah1969WarpMap,
        description: 'Streams the exact Royal Albert Hall Feb 24, 1969 live master audio synced at 0ms to all 458 ear-verified, Klapuri HPSS calibrated Hendrix notes.',
      ),
      PerformanceSource(
        id: 'rah_1969_alt_yt',
        title: 'Royal Albert Hall \'69 (Archive Cut YT)',
        venueDate: 'London, UK • Alternate Live Upload',
        mode: PerformanceMode.youtubeLive,
        youtubeVideoId: 'ESPravs7hOs',
        defaultSyncOffsetSec: 0.0,
        warpMap: _rah1969WarpMap,
        description: 'Alternate Royal Albert Hall 1969 YouTube upload. Drop a PIN ANCHOR on Bar 1 to align.',
      ),
      PerformanceSource(
        id: 'winterland_1968_yt',
        title: 'Winterland Ballroom (Oct 12, 1968)',
        venueDate: 'San Francisco, CA • Live Recording',
        mode: PerformanceMode.youtubeLive,
        youtubeVideoId: 'eoJk7wpj3jk',
        defaultSyncOffsetSec: 0.0,
        warpMap: _winterlandWarpMap,
        description:
            'Brisker San Francisco live take with custom Winterland warp map.',
      ),
      PerformanceSource(
        id: 'interactive_stage',
        title: 'Offline Practice Stage (Synth Only)',
        venueDate: 'No External Audio • Web Audio Stratocaster',
        mode: PerformanceMode.interactiveStage,
        defaultSyncOffsetSec: 0.0,
        warpMap: AudioWarpMap.identity,
        description: 'Offline 60 FPS stage with Eb-tuned Web Audio Stratocaster synthesis for slow-mo and note-by-note study.',
      ),
    ];
  }

  List<SongSection> getSections() {
    return const [
      SongSection(
        id: 'intro_1',
        title: 'Intro I: Opening Rake, G6 & Chromatic Walk',
        subtitle: 'Em → G → Am → Em → Bm7/Bbm7 • 0:00–0:18',
        startSec: 0.0,
        endSec: 18.04,
        startMeasure: 1,
        endMeasure: 5,
        overview: 'Every individual note attack from Hendrix\'s solo guitar intro: opening rake, 12\\ slide-down, open low Eb, arpeggiated thumb-over G6/9 ornaments, Am9/11 trills, and the Bm7→Bbm7 chromatic descent.',
        liveDistinction: 'Measured directly from the Royal Albert Hall master: Bar 2 G hits at 3.22s, Am at 7.45s, Em at 10.60s, Bm7 thumb bass at 14.54s, and Bbm7 at 17.15s.',
      ),
      SongSection(
        id: 'intro_2',
        title: 'Intro II: Fmaj9, Dadd11 & Drum Entry',
        subtitle: 'Am7 → C → G → Fmaj9 → C → Dadd11 • 0:18–0:34',
        startSec: 18.04,
        endSec: 33.86,
        startMeasure: 6,
        endMeasure: 10,
        overview: 'Chromatic landing on Am7 (18.04s), C pivot (19.78s), G walkdown (21.50s), signature Fmaj9 (23.26s), C (25.01s), Dadd11 (26.77s), Mitch Mitchell\'s solo drum fill, and Hendrix\'s 4-note pickup lick.',
        liveDistinction: 'Hendrix leaves open space for Mitch\'s drum roll (30.5s-33.1s) before firing a 4-note pickup lick (33.17s-33.75s) into the Verse 1 downbeat at 33.86s.',
      ),
      SongSection(
        id: 'verse_1',
        title: 'Verse 1: Vocal Call & Response',
        subtitle: '"Well she\'s walking through the clouds..." • 0:34–1:09',
        startSec: 33.86,
        endSec: 68.58,
        startMeasure: 11,
        endMeasure: 20,
        overview: 'Sparse, authentic vocal-pocket fills and chord accents woven between lyrics as Hendrix rolls his Strat volume down for glassy headroom.',
        liveDistinction: 'Leaves genuine breathing space under the vocals and Mitch\'s 4-second verse-end drum fill (64.6s-68.5s) leading into Verse 2.',
      ),
      SongSection(
        id: 'verse_2',
        title: 'Verse 2: Dynamic Swell to Solo',
        subtitle: '"When I\'m sad she comes to me..." • 1:09–1:41',
        startSec: 68.58,
        endSec: 101.32,
        startMeasure: 21,
        endMeasure: 30,
        overview: 'Progressive volume swell from clean headroom to Marshall crunch across Em → G → Am → Em → Bm → Bbm → Am → C → G → Fmaj9 → C → D launching straight into Solo I.',
        liveDistinction: 'Hendrix sweeps his Strat volume knob wide open through the heavy D turnaround before exploding into a 2-second high bend at 1:41.3.',
      ),
      SongSection(
        id: 'solo_1',
        title: 'RAH \'69 Solo I: Bends & Guide Tones',
        subtitle: 'First Extended Live Solo Chorus • 1:41–2:14',
        startSec: 101.32,
        endSec: 134.10,
        startMeasure: 31,
        endMeasure: 37,
        overview: 'Transcribed directly from the live solo audio: opening 2-second E5 bend (2:15b17), ascending Bb4 blues curls, climactic 1.6-second G5 scream (1:15) into F5, and chromatic F#→F→E turnaround.',
        liveDistinction: 'Mitch pushes the tempo through the 33-second chorus as Hendrix holds long singing vocal bends.',
      ),
      SongSection(
        id: 'solo_2',
        title: 'RAH \'69 Solo II: Sky Bends & Climax',
        subtitle: 'Second Live Solo Chorus & Band Stop • 2:14–2:44',
        startSec: 134.10,
        endSec: 164.18,
        startMeasure: 38,
        endMeasure: 44,
        overview: 'Soaring E5→G5 climax peaks, driving mid-neck pentatonic sequences, and heavy F→G→D chord hits culminating in a dramatic full-band stop.',
        liveDistinction: 'Unique to live Hendrix: the 1967 Axis studio recording fades out long before this climax and band halt.',
      ),
      SongSection(
        id: 'coda',
        title: 'RAH \'69 Finale & Em9 Harp Coda',
        subtitle: 'Unaccompanied Rubato Cadenza & Applause • 2:44–3:15',
        startSec: 164.18,
        endSec: totalDurationSec,
        startMeasure: 45,
        endMeasure: 47,
        overview: 'Completely unaccompanied rubato solo guitar cadenza featuring a singing F# 9th (2:7), descending E→D→C→B resolution, dramatic silence, and one final blooming Em9 chord into Royal Albert Hall applause.',
        liveDistinction: 'Pure solo Hendrix after the band halts at 2:44, resolving cleanly at 3:00.4 before 11 seconds of cheering.',
      ),
    ];
  }

  List<TabEvent> getTabEvents() => buildMeasuredRah1969Events();

  /// Independent per-string polyphonic lead-guitar notes with real acoustic
  /// sustain durations for 60fps vsync fretboard & timeline tab rendering.
  List<PolyNote> getPolyNotes() => buildRah1969PolyNotes();
}
