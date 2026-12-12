// Little Wing Studio Web Bridge:
// 1) YouTube IFrame Player API controller with live playerState + duration + time sync
// 2) Local HTML5 <video> file loader (Blob URL) with identical state/time telemetry
// 3) Warm Web Audio API Stratocaster-inspired synthesizer for note-by-note study
(function () {
  if (window.LittleWingBridge) return;

  let ytApiReady = false;
  let ytApiLoading = false;
  let pendingInit = null;
  let ytPlayer = null;
  let ytStateCode = -1; // -1 unstarted, 0 ended, 1 playing, 2 paused, 3 buffering, 5 cued
  let htmlVideo = null;
  let htmlVideoState = 'unstarted';
  let activeMode = 'none'; // 'youtube' | 'local' | 'none'
  let audioCtx = null;

  function ensureYouTubeApi(cb) {
    if (ytApiReady && window.YT && window.YT.Player) {
      cb();
      return;
    }
    pendingInit = cb;
    if (ytApiLoading) return;
    ytApiLoading = true;
    const prev = window.onYouTubeIframeAPIReady;
    window.onYouTubeIframeAPIReady = function () {
      ytApiReady = true;
      if (typeof prev === 'function') prev();
      if (pendingInit) {
        const fn = pendingInit;
        pendingInit = null;
        fn();
      }
    };
    const tag = document.createElement('script');
    tag.src = 'https://www.youtube.com/iframe_api';
    document.head.appendChild(tag);
  }

  function destroyYoutube() {
    if (ytPlayer && typeof ytPlayer.destroy === 'function') {
      try {
        ytPlayer.destroy();
      } catch (_) {}
    }
    ytPlayer = null;
    ytStateCode = -1;
  }

  function mountYouTube(containerId, videoId) {
    activeMode = 'youtube';
    htmlVideo = null;
    htmlVideoState = 'unstarted';
    ensureYouTubeApi(function () {
      const container = document.getElementById(containerId);
      if (!container) return;
      destroyYoutube();
      container.innerHTML = '';
      const target = document.createElement('div');
      target.id = containerId + '_yt_target';
      target.style.width = '100%';
      target.style.height = '100%';
      container.appendChild(target);

      ytPlayer = new window.YT.Player(target.id, {
        width: '100%',
        height: '100%',
        videoId: videoId,
        playerVars: {
          rel: 0,
          modestbranding: 1,
          playsinline: 1,
          enablejsapi: 1,
          origin: window.location.origin,
        },
        events: {
          onReady: function () {
            ytStateCode = 5;
            window.dispatchEvent(new CustomEvent('lw_yt_ready'));
          },
          onStateChange: function (event) {
            if (event && typeof event.data === 'number') {
              ytStateCode = event.data;
            }
          },
        },
      });
    });
  }

  function loadYouTubeVideo(videoId) {
    activeMode = 'youtube';
    if (ytPlayer && typeof ytPlayer.loadVideoById === 'function') {
      ytPlayer.loadVideoById(videoId);
    }
  }

  function mountLocalVideo(containerId, blobUrl) {
    activeMode = 'local';
    destroyYoutube();
    const container = document.getElementById(containerId);
    if (!container) return;
    container.innerHTML = '';
    const v = document.createElement('video');
    v.src = blobUrl;
    v.controls = true;
    v.playsInline = true;
    v.style.width = '100%';
    v.style.height = '100%';
    v.style.objectFit = 'contain';
    v.style.backgroundColor = '#08070a';
    v.addEventListener('playing', function () {
      htmlVideoState = 'playing';
    });
    v.addEventListener('pause', function () {
      htmlVideoState = 'paused';
    });
    v.addEventListener('waiting', function () {
      htmlVideoState = 'buffering';
    });
    v.addEventListener('ended', function () {
      htmlVideoState = 'ended';
    });
    container.appendChild(v);
    htmlVideo = v;
    htmlVideoState = 'paused';
  }

  function pickLocalVideoFile(callback) {
    const input = document.createElement('input');
    input.type = 'file';
    input.accept = 'video/*';
    input.onchange = function (e) {
      const file = e.target.files && e.target.files[0];
      if (!file) return;
      const url = URL.createObjectURL(file);
      callback(url, file.name);
    };
    input.click();
  }

  function play() {
    if (activeMode === 'youtube' && ytPlayer && ytPlayer.playVideo) {
      ytPlayer.playVideo();
    } else if (activeMode === 'local' && htmlVideo) {
      htmlVideo.play().catch(function () {});
    }
  }

  function pause() {
    if (activeMode === 'youtube' && ytPlayer && ytPlayer.pauseVideo) {
      ytPlayer.pauseVideo();
    } else if (activeMode === 'local' && htmlVideo) {
      htmlVideo.pause();
    }
  }

  function seekTo(seconds) {
    if (activeMode === 'youtube' && ytPlayer && ytPlayer.seekTo) {
      ytPlayer.seekTo(Math.max(0, seconds), true);
    } else if (activeMode === 'local' && htmlVideo) {
      htmlVideo.currentTime = Math.max(0, seconds);
    }
  }

  function setPlaybackRate(rate) {
    if (activeMode === 'youtube' && ytPlayer && ytPlayer.setPlaybackRate) {
      ytPlayer.setPlaybackRate(rate);
    } else if (activeMode === 'local' && htmlVideo) {
      htmlVideo.playbackRate = rate;
    }
  }

  function getCurrentTime() {
    if (activeMode === 'youtube' && ytPlayer && ytPlayer.getCurrentTime) {
      const t = ytPlayer.getCurrentTime();
      return typeof t === 'number' && !isNaN(t) ? t : -1;
    }
    if (activeMode === 'local' && htmlVideo) {
      return typeof htmlVideo.currentTime === 'number'
        ? htmlVideo.currentTime
        : 0;
    }
    return -1;
  }

  function getDuration() {
    if (activeMode === 'youtube' && ytPlayer && ytPlayer.getDuration) {
      const d = ytPlayer.getDuration();
      return typeof d === 'number' && !isNaN(d) && d > 0 ? d : -1;
    }
    if (activeMode === 'local' && htmlVideo) {
      const d = htmlVideo.duration;
      return typeof d === 'number' && !isNaN(d) && d > 0 ? d : -1;
    }
    return -1;
  }

  function getPlayerState() {
    if (activeMode === 'youtube') {
      let code = ytStateCode;
      if (ytPlayer && typeof ytPlayer.getPlayerState === 'function') {
        try {
          const liveCode = ytPlayer.getPlayerState();
          if (typeof liveCode === 'number') code = liveCode;
        } catch (_) {}
      }
      if (code === 1) return 'playing';
      if (code === 2) return 'paused';
      if (code === 3) return 'buffering';
      if (code === 0) return 'ended';
      return 'unstarted';
    }
    if (activeMode === 'local' && htmlVideo) {
      if (htmlVideo.ended) return 'ended';
      if (htmlVideo.paused) return 'paused';
      return htmlVideoState === 'buffering' ? 'buffering' : 'playing';
    }
    return 'unstarted';
  }

  function isPlaying() {
    return getPlayerState() === 'playing';
  }

  // Warm Stratocaster Neck-Pickup Web Audio Synthesizer
  function ensureAudioContext() {
    if (!audioCtx) {
      const Ctx = window.AudioContext || window.webkitAudioContext;
      if (!Ctx) return null;
      audioCtx = new Ctx();
    }
    if (audioCtx.state === 'suspended') {
      audioCtx.resume().catch(function () {});
    }
    return audioCtx;
  }

  function midiToFreq(midi) {
    return 440 * Math.pow(2, (midi - 69) / 12);
  }

  function playGuitarNotes(midiCsv, targetCsv, techCsv, durationSec) {
    const ctx = ensureAudioContext();
    if (!ctx || !midiCsv) return;

    const midis = midiCsv.split(',').map(Number);
    const targets = targetCsv ? targetCsv.split(',').map(Number) : [];
    const techs = techCsv ? techCsv.split(',') : [];
    const now = ctx.currentTime;
    const dur = Math.max(0.32, Math.min(durationSec || 1.0, 3.6));

    midis.forEach(function (midi, idx) {
      if (!midi || isNaN(midi)) return;
      const tech = techs[idx] || 'normal';
      const targetMidi = targets[idx] || midi;
      const startTime = now + idx * 0.018;

      const osc1 = ctx.createOscillator();
      const osc2 = ctx.createOscillator();
      const filter = ctx.createBiquadFilter();
      const gain = ctx.createGain();

      const baseFreq = midiToFreq(midi);
      const targetFreq = midiToFreq(targetMidi);

      if (tech === 'deadMute' || tech === 'rake') {
        osc1.type = 'triangle';
        osc1.frequency.setValueAtTime(145 + idx * 32, startTime);
        filter.type = 'bandpass';
        filter.frequency.setValueAtTime(620, startTime);
        gain.gain.setValueAtTime(0.001, startTime);
        gain.gain.linearRampToValueAtTime(0.08, startTime + 0.007);
        gain.gain.exponentialRampToValueAtTime(0.0001, startTime + 0.06);
        osc1.connect(filter);
        filter.connect(gain);
        gain.connect(ctx.destination);
        osc1.start(startTime);
        osc1.stop(startTime + 0.075);
        return;
      }

      if (tech === 'harmonic') {
        osc1.type = 'sine';
        osc2.type = 'triangle';
        osc1.frequency.setValueAtTime(baseFreq * 2, startTime);
        osc2.frequency.setValueAtTime(baseFreq * 4, startTime);
      } else {
        osc1.type = 'triangle';
        osc2.type = 'sawtooth';
        osc1.frequency.setValueAtTime(baseFreq, startTime);
        osc2.frequency.setValueAtTime(baseFreq * 1.0018, startTime);
      }

      if (
        tech === 'bendHalf' ||
        tech === 'bendFull' ||
        tech === 'bendOneHalf'
      ) {
        osc1.frequency.exponentialRampToValueAtTime(
          targetFreq,
          startTime + Math.min(0.24, dur * 0.4)
        );
        osc2.frequency.exponentialRampToValueAtTime(
          targetFreq * 1.0018,
          startTime + Math.min(0.24, dur * 0.4)
        );
      } else if (tech === 'preBendRelease') {
        osc1.frequency.setValueAtTime(targetFreq, startTime);
        osc2.frequency.setValueAtTime(targetFreq * 1.0018, startTime);
        osc1.frequency.exponentialRampToValueAtTime(
          baseFreq,
          startTime + Math.min(0.32, dur * 0.55)
        );
        osc2.frequency.exponentialRampToValueAtTime(
          baseFreq * 1.0018,
          startTime + Math.min(0.32, dur * 0.55)
        );
      } else if (tech === 'slideUp' || tech === 'slideDown') {
        osc1.frequency.exponentialRampToValueAtTime(
          targetFreq,
          startTime + Math.min(0.16, dur * 0.35)
        );
        osc2.frequency.exponentialRampToValueAtTime(
          targetFreq * 1.0018,
          startTime + Math.min(0.16, dur * 0.35)
        );
      } else if (tech === 'hammerOn' || tech === 'pullOff') {
        const slurAt = startTime + Math.min(0.14, dur * 0.38);
        osc1.frequency.setValueAtTime(targetFreq, slurAt);
        osc2.frequency.setValueAtTime(targetFreq * 1.0018, slurAt);
      }

      if (
        tech === 'vibrato' ||
        tech === 'bendFull' ||
        tech === 'bendOneHalf'
      ) {
        const lfo = ctx.createOscillator();
        const lfoGain = ctx.createGain();
        lfo.frequency.setValueAtTime(5.6, startTime);
        lfoGain.gain.setValueAtTime(baseFreq * 0.012, startTime + 0.2);
        lfo.connect(lfoGain);
        lfoGain.connect(osc1.frequency);
        lfoGain.connect(osc2.frequency);
        lfo.start(startTime + 0.18);
        lfo.stop(startTime + dur);
      }

      filter.type = 'lowpass';
      filter.Q.setValueAtTime(1.4, startTime);
      filter.frequency.setValueAtTime(
        tech === 'harmonic' ? 5200 : 2800,
        startTime
      );
      filter.frequency.exponentialRampToValueAtTime(950, startTime + dur * 0.75);

      const peak = Math.min(0.14, 0.24 / Math.max(1, midis.length));
      const osc2Gain = ctx.createGain();
      osc2Gain.gain.setValueAtTime(tech === 'harmonic' ? 0.18 : 0.28, startTime);

      gain.gain.setValueAtTime(0.0008, startTime);
      gain.gain.linearRampToValueAtTime(peak, startTime + 0.012);
      gain.gain.exponentialRampToValueAtTime(peak * 0.45, startTime + 0.22);
      gain.gain.exponentialRampToValueAtTime(0.0001, startTime + dur);

      osc1.connect(filter);
      osc2.connect(osc2Gain);
      osc2Gain.connect(filter);
      filter.connect(gain);
      gain.connect(ctx.destination);

      osc1.start(startTime);
      osc2.start(startTime);
      osc1.stop(startTime + dur + 0.04);
      osc2.stop(startTime + dur + 0.04);
    });
  }

  window.LittleWingBridge = {
    mountYouTube: mountYouTube,
    loadYouTubeVideo: loadYouTubeVideo,
    mountLocalVideo: mountLocalVideo,
    pickLocalVideoFile: pickLocalVideoFile,
    play: play,
    pause: pause,
    seekTo: seekTo,
    setPlaybackRate: setPlaybackRate,
    getCurrentTime: getCurrentTime,
    getDuration: getDuration,
    getPlayerState: getPlayerState,
    isPlaying: isPlaying,
    playGuitarNotes: playGuitarNotes,
  };
})();
