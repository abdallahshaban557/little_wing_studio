import 'package:flutter_test/flutter_test.dart';
import 'package:little_wing_studio/data/repositories/little_wing_repository.dart';
import 'package:little_wing_studio/domain/models/guitar_note.dart';
import 'package:little_wing_studio/domain/models/performance_source.dart';

void main() {
  group('LittleWingRepository', () {
    const repo = LittleWingRepository();

    test('provides contiguous, non-overlapping events spanning 3:15 with zero duplicate strings per event', () {
      final sections = repo.getSections();
      final events = repo.getTabEvents();

      expect(sections.length, 6);
      expect(events.length, greaterThanOrEqualTo(75));
      expect(events.first.startSec, closeTo(0.0, 0.001));
      expect(
        events.last.endSec,
        closeTo(LittleWingRepository.totalDurationSec, 0.01),
      );

      final sectionIds = sections.map((s) => s.id).toSet();
      for (var i = 0; i < events.length; i++) {
        final ev = events[i];
        expect(sectionIds.contains(ev.sectionId), isTrue);
        expect(ev.notes, isNotEmpty);
        expect(ev.durationSec, greaterThan(0));

        // Strict invariant: no TabEvent may have two notes on the same string
        // (otherwise tab stave rendering would drop/overwrite one).
        final stringSet = ev.notes.map((n) => n.stringNumber).toSet();
        expect(
          stringSet.length,
          ev.notes.length,
          reason: 'Duplicate string detected in ${ev.id} (${ev.chordSymbol})',
        );

        if (i > 0) {
          expect(
            ev.startSec,
            closeTo(events[i - 1].endSec, 0.01),
            reason: 'Timing gap/overlap before ${ev.id}',
          );
        }
      }

      for (final section in sections) {
        final sectionEvents = events
            .where((e) => e.sectionId == section.id)
            .toList();
        expect(sectionEvents.length, greaterThanOrEqualTo(10));
        expect(
          sectionEvents.first.startSec,
          closeTo(section.startSec, 0.05),
          reason: 'Start boundary mismatch for ${section.id}',
        );
        expect(
          sectionEvents.last.endSec,
          closeTo(section.endSec, 0.05),
          reason: 'End boundary mismatch for ${section.id}',
        );
      }
    });

    test(
      'computes Eb concert pitches and standard relative pitches accurately',
      () {
        const openLowE = GuitarNote(stringNumber: 6, fret: 0);
        expect(openLowE.midiPitchEb, 39);
        expect(openLowE.concertNoteName, 'Eb');
        expect(openLowE.relativeNoteName, 'E');

        const gThumbRoot = GuitarNote(
          stringNumber: 6,
          fret: 3,
          finger: FretFinger.thumb,
          technique: GuitarTechnique.thumbBass,
        );
        expect(gThumbRoot.concertNoteName, 'Gb');
        expect(gThumbRoot.relativeNoteName, 'G');
        expect(gThumbRoot.fingerBadge, 'T');

        const twelfthHarmonic = GuitarNote(
          stringNumber: 1,
          fret: 12,
          technique: GuitarTechnique.harmonic,
        );
        expect(twelfthHarmonic.tabToken, '<12>');
      },
    );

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
