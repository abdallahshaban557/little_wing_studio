import 'package:flutter/widgets.dart';

import 'video_bridge_service.dart';

class _StubVideoBridgeService implements VideoBridgeService {
  @override
  bool get supportsEmbeddedVideo => false;

  @override
  void mountDirectAudio(String audioUrl) {}

  @override
  Widget buildYoutubeView({required String videoId}) => const SizedBox.shrink();

  @override
  Widget buildLocalVideoView({required String blobUrl}) =>
      const SizedBox.shrink();

  @override
  void pickLocalVideoFile(
    void Function(String blobUrl, String fileName) onPicked,
  ) {}

  @override
  void play() {}

  @override
  void pause() {}

  @override
  void seekTo(double seconds) {}

  @override
  void setPlaybackRate(double rate) {}

  @override
  double? getCurrentTime() => null;

  @override
  double? getDuration() => null;

  @override
  ExternalMediaState get mediaState => ExternalMediaState.unstarted;

  @override
  bool get isMediaPlaying => false;
}

VideoBridgeService createPlatformVideoBridge() => _StubVideoBridgeService();
