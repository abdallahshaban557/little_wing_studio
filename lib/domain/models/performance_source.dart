/// Video / audio playback sources supported by Little Wing Studio, each with
/// its own calibrated live [AudioWarpMap].
library;

import 'audio_warp_map.dart';

enum PerformanceMode {
  directAudioStage,
  youtubeLive,
  localVideo,
  interactiveStage,
}

class PerformanceSource {
  const PerformanceSource({
    required this.id,
    required this.title,
    required this.venueDate,
    required this.mode,
    required this.description,
    this.youtubeVideoId,
    this.directAudioUrl,
    this.defaultSyncOffsetSec = 0.0,
    this.warpMap = AudioWarpMap.identity,
    this.localBlobUrl,
  });

  final String id;
  final String title;
  final String venueDate;
  final PerformanceMode mode;
  final String description;
  final String? youtubeVideoId;
  final String? directAudioUrl;
  final double defaultSyncOffsetSec;
  final AudioWarpMap warpMap;
  final String? localBlobUrl;

  /// Extracts a YouTube video ID from a full URL or bare 11-char ID.
  static String? parseYoutubeId(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;

    final idPattern = RegExp(r'^[A-Za-z0-9_-]{11}$');
    if (idPattern.hasMatch(trimmed)) return trimmed;

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;

    if (uri.host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
      final candidate = uri.pathSegments.first;
      return idPattern.hasMatch(candidate) ? candidate : null;
    }

    final vParam = uri.queryParameters['v'];
    if (vParam != null && idPattern.hasMatch(vParam)) {
      return vParam;
    }

    final embedIdx = uri.pathSegments.indexOf('embed');
    if (embedIdx != -1 && embedIdx + 1 < uri.pathSegments.length) {
      final candidate = uri.pathSegments[embedIdx + 1];
      return idPattern.hasMatch(candidate) ? candidate : null;
    }

    return null;
  }
}
