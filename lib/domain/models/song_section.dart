/// Structural section of Hendrix's Royal Albert Hall (1969) Little Wing lesson.
library;

class SongSection {
  const SongSection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.startSec,
    required this.endSec,
    required this.startMeasure,
    required this.endMeasure,
    required this.overview,
    required this.liveDistinction,
  });

  final String id;
  final String title;
  final String subtitle;
  final double startSec;
  final double endSec;
  final int startMeasure;
  final int endMeasure;
  final String overview;

  /// Explains how the Royal Albert Hall 1969 live execution diverges from the
  /// 1967 Axis: Bold as Love studio take.
  final String liveDistinction;
}
