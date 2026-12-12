import 'package:flutter_test/flutter_test.dart';
import 'package:little_wing_studio/data/repositories/little_wing_repository.dart';
import 'package:little_wing_studio/domain/models/audio_warp_map.dart';
import 'package:little_wing_studio/domain/models/guitar_note.dart';
import 'package:little_wing_studio/domain/models/performance_source.dart';

void main() {
  group('LittleWingRepository', () {
    const repo = LittleWingRepository();

    test('provides contiguous, audio-onset-locked single-note/dyad 3:15 events with zero duplicate strings and rich micro-intonation', () {
      final sections = repo.getSections();
      final events = repo.getTabEvents();

      expect(sections.length, 7);
      expect(events.length, greaterThanOrEqualTo(480));
      expect(events.first.startSec, closeTo(0.0, 0.001));
      expect(
        events.last.endSec,
        closeTo(LittleWingRepository.totalDurationSec, 0.05),
      );

      final sectionIds = sections.map((s) => s.id).toSet();
      final seenTechniques = <GuitarTechnique>{};
      var singleOrDyadCount = 0;

      for (var i = 0; i < events.length; i++) {
        final ev = events[i];
        expect(sectionIds.contains(ev.sectionId), isTrue);
        expect(ev.notes, isNotEmpty);
        expect(ev.durationSec, greaterThan(0));
        if (ev.notes.length <= 2) {
          singleOrDyadCount++;
        }

        final stringSet = ev.notes.map((n) => n.stringNumber).toSet();
        expect(
          stringSet.length,
          ev.notes.length,
          reason: 'Duplicate string detected in ${ev.id} (${ev.chordSymbol})',
        );

        for (final n in ev.notes) {
          seenTechniques.add(n.technique);
          // Verify lead-guitar-only isolation during full-band sections (no bass/kick strings).
          if (ev.sectionId.startsWith('solo')) {
            expect(
              n.stringNumber,
              lessThanOrEqualTo(3),
              reason: 'Solo lead note should stay on strings 1-3 in ${ev.id}',
            );
          } else if (ev.sectionId.startsWith('verse')) {
            expect(
              n.stringNumber,
              lessThanOrEqualTo(4),
              reason:
                  'Verse lead guitar should exclude bass strings 5-6 in ${ev.id}',
            );
          }
        }

        if (i > 0) {
          expect(
            ev.startSec,
            closeTo(events[i - 1].endSec, 0.02),
            reason: 'Timing gap/overlap before ${ev.id}',
          );
        }
      }

      // Ensure events are true single-note/dyad attacks rather than grouped 4-5 note chord blocks.
      expect(singleOrDyadCount / events.length, greaterThanOrEqualTo(0.95));

      // Verify micro-intonation & ornament vocabulary is actively used.
      expect(seenTechniques, contains(GuitarTechnique.bendQuarter));
      expect(seenTechniques, contains(GuitarTechnique.bendHalf));
      expect(seenTechniques, contains(GuitarTechnique.bendFull));
      expect(seenTechniques, contains(GuitarTechnique.vibrato));
      expect(seenTechniques, contains(GuitarTechnique.rake));

      for (final section in sections) {
        final sectionEvents = events
            .where((e) => e.sectionId == section.id)
            .toList();
        expect(sectionEvents.length, greaterThanOrEqualTo(30));
        expect(
          sectionEvents.first.startSec,
          closeTo(section.startSec, 0.5),
          reason: 'Start boundary mismatch for ${section.id}',
        );
        expect(
          sectionEvents.last.endSec,
          closeTo(section.endSec, 0.5),
          reason: 'End boundary mismatch for ${section.id}',
        );
      }
    });

    test('computes Eb concert pitches, fractional quarter-bend targets, and tokens accurately', () {
      const openLowE = GuitarNote(stringNumber: 6, fret: 0);
      expect(openLowE.midiPitchEb, 39);
      expect(openLowE.concertNoteName, 'Eb');
      expect(openLowE.relativeNoteName, 'E');

      const quarterCurl = GuitarNote(
        stringNumber: 3,
        fret: 12,
        technique: GuitarTechnique.bendQuarter,
        centsOffset: 40,
      );
      expect(quarterCurl.tabToken, '12b¼');
      expect(quarterCurl.targetMidiPitchEb, closeTo(66.4, 0.01));

      const graceHammer = GuitarNote(
        stringNumber: 4,
        fret: 5,
        targetFret: 7,
        technique: GuitarTechnique.graceHammer,
        isGraceNote: true,
      );
      expect(graceHammer.tabToken, '^5h7');
    });

    test('AudioWarpMap interpolates piecewise anchors cleanly across rubato live tempo changes', () {
      const map = AudioWarpMap(
        anchors: [
          WarpAnchor(scoreSec: 0.0, mediaSec: 2.0, label: 'Intro'),
          WarpAnchor(scoreSec: 44.0, mediaSec: 46.0, label: 'Verse 1'),
          WarpAnchor(scoreSec: 116.0, mediaSec: 122.0, label: 'Solo I'),
        ],
      );

      // Midpoint between Intro and Verse 1 (1:1 speed, +2s offset)
      expect(map.mediaToScore(24.0), closeTo(22.0, 0.01));
      expect(map.scoreToMedia(22.0), closeTo(24.0, 0.01));

      // Midpoint between Verse 1 and Solo I (media spans 76s for 72s score)
      expect(map.mediaToScore(84.0), closeTo(80.0, 0.01));
      expect(map.scoreToMedia(80.0), closeTo(84.0, 0.01));

      // Pinning a new anchor preserves monotonicity and updates mapping
      final updated = map.withPinnedAnchor(
        scoreSec: 80.0,
        mediaSec: 86.0,
        label: 'Verse 2',
      );
      expect(updated.mediaToScore(86.0), closeTo(80.0, 0.01));
    });

    test('provides dense polyphonic per-string lead guitar tracks with genuine overlapping sustains', () {
      final poly = repo.getPolyNotes();
      expect(poly.length, greaterThanOrEqualTo(850));

      var overlapCount = 0;
      for (var i = 1; i < poly.length; i++) {
        final prev = poly[i - 1];
        final curr = poly[i];
        expect(curr.startSec, greaterThanOrEqualTo(prev.startSec));
        expect(curr.durationSec, greaterThan(0));
        if (curr.startSec < prev.endSec &&
            curr.stringNumber != prev.stringNumber) {
          overlapCount++;
        }
        // Verify lead-guitar-only string bounds in Solos and Verses.
        if (curr.startSec >= 102.0 && curr.startSec < 172.0) {
          expect(curr.stringNumber, lessThanOrEqualTo(3));
        } else if (curr.startSec >= 34.0 && curr.startSec < 102.0) {
          expect(curr.stringNumber, lessThanOrEqualTo(4));
        }
      }
      expect(overlapCount, greaterThan(150));
    });

    test(
      'parses YouTube video IDs from standard, short, embed, and raw formats',
      () {
        expect(
          PerformanceSource.parseYoutubeId(
            'https://www.youtube.com/watch?v=uUpAnmWJa2M',
          ),
          'uUpAnmWJa2M',
        );
        expect(
          PerformanceSource.parseYoutubeId('https://youtu.be/eoJk7wpj3jk'),
          'eoJk7wpj3jk',
        );
        expect(
          PerformanceSource.parseYoutubeId(
            'https://www.youtube.com/embed/ESPravs7hOs?rel=0',
          ),
          'ESPravs7hOs',
        );
        expect(PerformanceSource.parseYoutubeId('uUpAnmWJa2M'), 'uUpAnmWJa2M');
        expect(PerformanceSource.parseYoutubeId('not-a-valid-id'), isNull);
      },
    );
  });
}
