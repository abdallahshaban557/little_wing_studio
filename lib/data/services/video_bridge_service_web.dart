import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'video_bridge_service.dart';

@JS('LittleWingBridge.mountYouTube')
external void _jsMountYouTube(JSString containerId, JSString videoId);

@JS('LittleWingBridge.mountLocalVideo')
external void _jsMountLocalVideo(JSString containerId, JSString blobUrl);

@JS('LittleWingBridge.pickLocalVideoFile')
external void _jsPickLocalVideoFile(JSFunction callback);

@JS('LittleWingBridge.play')
external void _jsPlay();

@JS('LittleWingBridge.pause')
external void _jsPause();

@JS('LittleWingBridge.seekTo')
external void _jsSeekTo(JSNumber seconds);

@JS('LittleWingBridge.setPlaybackRate')
external void _jsSetPlaybackRate(JSNumber rate);

@JS('LittleWingBridge.getCurrentTime')
external JSNumber _jsGetCurrentTime();

@JS('LittleWingBridge.getDuration')
external JSNumber _jsGetDuration();

@JS('LittleWingBridge.getPlayerState')
external JSString _jsGetPlayerState();

class _WebVideoBridgeService implements VideoBridgeService {
  final Set<String> _registeredViews = {};

  @override
  bool get supportsEmbeddedVideo => true;

  @override
  Widget buildYoutubeView({required String videoId}) {
    final viewType = 'lw-yt-$videoId';
    if (!_registeredViews.contains(viewType)) {
      _registeredViews.add(viewType);
      ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
        final containerId = '${viewType}_$viewId';
        final div = web.document.createElement('div') as web.HTMLDivElement;
        div.id = containerId;
        div.style.width = '100%';
        div.style.height = '100%';
        div.style.backgroundColor = '#08070a';
        Future<void>.delayed(const Duration(milliseconds: 50), () {
          try {
            _jsMountYouTube(containerId.toJS, videoId.toJS);
          } catch (_) {}
        });
        return div;
      });
    }
    return HtmlElementView(key: ValueKey(viewType), viewType: viewType);
  }

  @override
  Widget buildLocalVideoView({required String blobUrl}) {
    final viewType = 'lw-local-${blobUrl.hashCode}';
    if (!_registeredViews.contains(viewType)) {
      _registeredViews.add(viewType);
      ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
        final containerId = '${viewType}_$viewId';
        final div = web.document.createElement('div') as web.HTMLDivElement;
        div.id = containerId;
        div.style.width = '100%';
        div.style.height = '100%';
        div.style.backgroundColor = '#08070a';
        Future<void>.delayed(const Duration(milliseconds: 50), () {
          try {
            _jsMountLocalVideo(containerId.toJS, blobUrl.toJS);
          } catch (_) {}
        });
        return div;
      });
    }
    return HtmlElementView(key: ValueKey(viewType), viewType: viewType);
  }

  @override
  void pickLocalVideoFile(
    void Function(String blobUrl, String fileName) onPicked,
  ) {
    try {
      final jsCb = ((JSString blobUrl, JSString fileName) {
        onPicked(blobUrl.toDart, fileName.toDart);
      }).toJS;
      _jsPickLocalVideoFile(jsCb);
    } catch (_) {}
  }

  @override
  void play() {
    try {
      _jsPlay();
    } catch (_) {}
  }

  @override
  void pause() {
    try {
      _jsPause();
    } catch (_) {}
  }

  @override
  void seekTo(double seconds) {
    try {
      _jsSeekTo(seconds.toJS);
    } catch (_) {}
  }

  @override
  void setPlaybackRate(double rate) {
    try {
      _jsSetPlaybackRate(rate.toJS);
    } catch (_) {}
  }

  @override
  double? getCurrentTime() {
    try {
      final value = _jsGetCurrentTime().toDartDouble;
      return value >= 0 ? value : null;
    } catch (_) {
      return null;
    }
  }

  @override
  double? getDuration() {
    try {
      final value = _jsGetDuration().toDartDouble;
      return value > 0 ? value : null;
    } catch (_) {
      return null;
    }
  }

  @override
  ExternalMediaState get mediaState {
    try {
      return switch (_jsGetPlayerState().toDart) {
        'playing' => ExternalMediaState.playing,
        'paused' => ExternalMediaState.paused,
        'buffering' => ExternalMediaState.buffering,
        'ended' => ExternalMediaState.ended,
        _ => ExternalMediaState.unstarted,
      };
    } catch (_) {
      return ExternalMediaState.unstarted;
    }
  }

  @override
  bool get isMediaPlaying => mediaState == ExternalMediaState.playing;
}

VideoBridgeService createPlatformVideoBridge() => _WebVideoBridgeService();
