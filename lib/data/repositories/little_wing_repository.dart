/// Curated musical data repository for Jimi Hendrix's live "Little Wing"
/// (Royal Albert Hall, London, February 24, 1969, 3:15 / 194.98s).
///
/// Uses 420 canonical polyphonic Hendrix lead-guitar notes locked to real
/// acoustic transients from the Royal Albert Hall 1969 master recording via
/// exact 10ms Intro peak alignment and pitch-aware Viterbi forced alignment.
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
      WarpAnchor(scoreSec: 18.05, mediaSec: 18.05, label: 'Intro II'),
      WarpAnchor(scoreSec: 33.88, mediaSec: 33.88, label: 'Verse 1'),
      WarpAnchor(scoreSec: 68.0, mediaSec: 68.0, label: 'Verse 2'),
      WarpAnchor(scoreSec: 102.0, mediaSec: 102.0, label: 'Solo I'),
      WarpAnchor(scoreSec: 134.0, mediaSec: 134.0, label: 'Solo II'),
      WarpAnchor(scoreSec: 172.0, mediaSec: 172.0, label: 'Coda'),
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
        description: 'Official Royal Albert Hall (Feb 24, 1969) live concert video synced via edge-triggered 60fps vsync PLL to 420 Viterbi audio-aligned Hendrix lead-guitar notes. Use ±25ms or PIN to fine-tune.',
      ),
      PerformanceSource(
        id: 'rah_1969_master_audio',
        title: 'Royal Albert Hall \'69 (0ms-Locked Live Audio)',
        venueDate: 'London, UK • Feb 24, 1969 • Exact Synced Master',
        mode: PerformanceMode.directAudioStage,
        directAudioUrl: rah1969MasterAudioUrl,
        defaultSyncOffsetSec: 0.0,
        warpMap: _rah1969WarpMap,
        description: 'Streams the exact Royal Albert Hall Feb 24, 1969 live master audio synced at 0ms to all 420 Viterbi audio-aligned Hendrix lead-guitar notes.',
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
        endSec: 18.05,
        startMeasure: 1,
        endMeasure: 5,
        overview: 'Every individual note attack from Hendrix\'s solo guitar intro: opening rake, 12\\ slide-down, open low Eb, arpeggiated thumb-over G6/9 ornaments, Am9/11 trills, and the Bm7→Bbm7 chromatic descent.',
        liveDistinction: 'Measured directly from the Royal Albert Hall master: Bar 2 G hits at 3.20s, Am at 7.53s, Em at 10.60s, Bm7 thumb bass at 14.59s, and Bbm7 at 17.17s.',
      ),
      SongSection(
        id: 'intro_2',
        title: 'Intro II: Fmaj9, Dadd11 & Drum Entry',
        subtitle: 'Am7 → C → G → Fmaj9 → C → Dadd11 • 0:18–0:34',
        startSec: 18.05,
        endSec: 33.88,
        startMeasure: 6,
        endMeasure: 10,
        overview: 'Chromatic landing on Am7 (18.05s), C pivot (19.78s), G walkdown (21.47s), signature Fmaj9 (23.36s), C (25.01s), Dadd11 (26.76s), and 12th-fret harmonics as Mitch Mitchell rolls in (30.56s).',
        liveDistinction: 'Hendrix plays a 4-note pickup lick (33.15s–33.70s) over Mitch\'s drum roll landing directly on the Verse 1 open low Eb downbeat at 33.88s.',
      ),
      SongSection(
        id: 'verse_1',
        title: 'Verse 1: Vocal Call & Response',
        subtitle: '"Well she\'s walking through the clouds..." • 0:34–1:08',
        startSec: 33.88,
        endSec: 68.0,
        startMeasure: 11,
        endMeasure: 20,
        overview: 'Individual single-note & dyad fills woven between vocal lines as Hendrix rolls his Strat volume down to ~7 for glassy headroom.',
        liveDistinction: 'Runs exactly 33.6 seconds live (34.4s to 68.0s), with crisp upper-register fills replacing the studio glockenspiel.',
      ),
      SongSection(
        id: 'verse_2',
        title: 'Verse 2: Dynamic Swell to Solo',
        subtitle: '"When I\'m sad she comes to me..." • 1:08–1:42',
        startSec: 68.0,
        endSec: 102.0,
        startMeasure: 21,
        endMeasure: 30,
        overview: 'Progressive volume swell from 8.5 to 10 across Em → G → Am → Em → Bm → Bbm → Am → C → G → Fmaj9 → C → D launching straight into the solo.',
        liveDistinction: 'Watch the RMS dynamics climb from mp/mf to ff as Hendrix sweeps his Strat volume knob wide open right before 1:42.',
      ),
      SongSection(
        id: 'solo_1',
        title: 'RAH \'69 Solo I: Bends & Guide Tones',
        subtitle: 'First Extended Live Solo Chorus • 1:42–2:14',
        startSec: 102.0,
        endSec: 134.0,
        startMeasure: 31,
        endMeasure: 39,
        overview: 'Every single picked & bent note in Hendrix\'s first Royal Albert Hall solo chorus: vocal full bends, quarter-tone curls, pentatonic cascades, and chromatic Bm→Bbm→Am guide tones.',
        liveDistinction: 'Mitch pushes the tempo up slightly (32 seconds for the full 10-bar solo cycle from 1:42 to 2:14) as energy surges.',
      ),
      SongSection(
        id: 'solo_2',
        title: 'RAH \'69 Solo II: Sky Bends & Climax',
        subtitle: 'Second Live Solo Chorus (Absent on Studio LP) • 2:14–2:52',
        startSec: 134.0,
        endSec: 172.0,
        startMeasure: 41,
        endMeasure: 49,
        overview: 'Soaring upper-register live improvisation reaching maximum Marshall sustain, oblique double-stop bends, and thematic callbacks.',
        liveDistinction: 'This entire chorus is unique to live Hendrix: the 1967 Axis studio recording fades out before reaching this peak.',
      ),
      SongSection(
        id: 'coda',
        title: 'RAH \'69 Finale & Em9 Harp Coda',
        subtitle: 'Volume Roll-Off Descent & Applause • 2:52–3:15',
        startSec: 172.0,
        endSec: totalDurationSec,
        startMeasure: 51,
        endMeasure: 53,
        overview: 'Graceful volume roll-off cascade tapering from roaring overdrive back to a quiet harp-arpeggiated Em9 chord dissolving into Royal Albert Hall applause.',
        liveDistinction: 'Completes the full dynamic circle cleanly without a studio fade-out.',
      ),
    ];
  }

  List<TabEvent> getTabEvents() => buildMeasuredRah1969Events();

  /// Independent per-string polyphonic lead-guitar notes with real acoustic
  /// sustain durations for 60fps vsync fretboard & timeline tab rendering.
  List<PolyNote> getPolyNotes() => buildRah1969PolyNotes();
}
