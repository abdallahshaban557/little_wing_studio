/// Platform-agnostic video bridge supporting YouTube IFrame API & local video
/// files on Web, with graceful fallback on native desktop/mobile.
library;

import 'package:flutter/widgets.dart';

import 'video_bridge_service_stub.dart'
    if (dart.library.js_interop) 'video_bridge_service_web.dart';

enum ExternalMediaState { unstarted, playing, paused, buffering, ended }

abstract class VideoBridgeService {
  bool get supportsEmbeddedVideo;

  void mountDirectAudio(String audioUrl);

  Widget buildYoutubeView({required String videoId});

  Widget buildLocalVideoView({required String blobUrl});

  void pickLocalVideoFile(
    void Function(String blobUrl, String fileName) onPicked,
  );

  void play();

  void pause();

  void seekTo(double seconds);

  void setPlaybackRate(double rate);

  /// Returns current media timestamp in seconds, or `null` if unavailable.
  double? getCurrentTime();

  /// Returns current media duration in seconds, or `null` if unavailable.
  double? getDuration();

  ExternalMediaState get mediaState;

  bool get isMediaPlaying => mediaState == ExternalMediaState.playing;
}

VideoBridgeService createVideoBridgeService() => createPlatformVideoBridge();
