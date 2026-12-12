// Little Wing Studio Web Bridge:
// 1) YouTube IFrame Player API controller (with safe load/seek/rate/time polling)
// 2) Local HTML5 <video> file loader (Blob URL) with synced playback controls
// 3) Warm Web Audio API Stratocaster-inspired synthesizer for note-by-note study
(function () {
  if (window.LittleWingBridge) return;

  let ytApiReady = false;
  let ytApiLoading = false;
  let pendingInit = null;
  let ytPlayer = null;
  let htmlVideo = null;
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
  }

  function mountYouTube(containerId, videoId) {
    activeMode = 'youtube';
    htmlVideo = null;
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
            window.dispatchEvent(new CustomEvent('lw_yt_ready'));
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
    v.controls = false;
    v.playsInline = true;
    v.style.width = '100%';
    v.style.height = '100%';
    v.style.objectFit = 'contain';
    v.style.backgroundColor = '#08070a';
    container.appendChild(v);
    htmlVideo = v;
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
      return htmlVideo.currentTime || 0;
    }
    return -1;
  }

  function isPlaying() {
    if (activeMode === 'youtube' && ytPlayer && ytPlayer.getPlayerState) {
      return ytPlayer.getPlayerState() === 1;
    }
    if (activeMode === 'local' && htmlVideo) {
      return !htmlVideo.paused && !htmlVideo.ended;
    }
    return false;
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
    const dur = Math.max(0.35, Math.min(durationSec || 1.2, 3.8));

    midis.forEach(function (midi, idx) {
      if (!midi || isNaN(midi)) return;
      const tech = techs[idx] || 'normal';
      const targetMidi = targets[idx] || midi;
      const startTime = now + idx * 0.022; // gentle natural strum stagger

      const osc1 = ctx.createOscillator();
      const osc2 = ctx.createOscillator();
      const filter = ctx.createBiquadFilter();
      const gain = ctx.createGain();

      const baseFreq = midiToFreq(midi);
      const targetFreq = midiToFreq(targetMidi);

      if (tech === 'deadMute' || tech === 'rake') {
        // Short woody percussive click
        osc1.type = 'triangle';
        osc1.frequency.setValueAtTime(140 + idx * 35, startTime);
        filter.type = 'bandpass';
        filter.frequency.setValueAtTime(600, startTime);
        gain.gain.setValueAtTime(0.001, startTime);
        gain.gain.linearRampToValueAtTime(0.08, startTime + 0.008);
        gain.gain.exponentialRampToValueAtTime(0.0001, startTime + 0.065);
        osc1.connect(filter);
        filter.connect(gain);
        gain.connect(ctx.destination);
        osc1.start(startTime);
        osc1.stop(startTime + 0.08);
        return;
      }

      if (tech === 'harmonic') {
        // Bell-like 12th-fret harmonic overtone
        osc1.type = 'sine';
        osc2.type = 'triangle';
        osc1.frequency.setValueAtTime(baseFreq * 2, startTime);
        osc2.frequency.setValueAtTime(baseFreq * 4, startTime);
      } else {
        // Warm Stratocaster neck pickup blend
        osc1.type = 'triangle';
        osc2.type = 'sawtooth';
        osc1.frequency.setValueAtTime(baseFreq, startTime);
        osc2.frequency.setValueAtTime(baseFreq * 1.0018, startTime);
      }

      // Expressive pitch curves for bends, slides, hammer-ons, pull-offs
      if (
        tech === 'bendHalf' ||
        tech === 'bendFull' ||
        tech === 'bendOneHalf'
      ) {
        osc1.frequency.exponentialRampToValueAtTime(targetFreq, startTime + 0.24);
        osc2.frequency.exponentialRampToValueAtTime(targetFreq * 1.0018, startTime + 0.24);
      } else if (tech === 'preBendRelease') {
        osc1.frequency.setValueAtTime(targetFreq, startTime);
        osc2.frequency.setValueAtTime(targetFreq * 1.0018, startTime);
        osc1.frequency.exponentialRampToValueAtTime(baseFreq, startTime + 0.34);
        osc2.frequency.exponentialRampToValueAtTime(baseFreq * 1.0018, startTime + 0.34);
      } else if (tech === 'slideUp' || tech === 'slideDown') {
        osc1.frequency.exponentialRampToValueAtTime(targetFreq, startTime + 0.16);
        osc2.frequency.exponentialRampToValueAtTime(targetFreq * 1.0018, startTime + 0.16);
      } else if (tech === 'hammerOn' || tech === 'pullOff') {
        osc1.frequency.setValueAtTime(targetFreq, startTime + 0.12);
        osc2.frequency.setValueAtTime(targetFreq * 1.0018, startTime + 0.12);
      }

      // Subtle warm vibrato on held notes & bends
      if (
        tech === 'vibrato' ||
        tech === 'bendFull' ||
        tech === 'bendOneHalf'
      ) {
        const lfo = ctx.createOscillator();
        const lfoGain = ctx.createGain();
        lfo.frequency.setValueAtTime(5.6, startTime);
        lfoGain.gain.setValueAtTime(baseFreq * 0.012, startTime + 0.25);
        lfo.connect(lfoGain);
        lfoGain.connect(osc1.frequency);
        lfoGain.connect(osc2.frequency);
        lfo.start(startTime + 0.22);
        lfo.stop(startTime + dur);
      }

      // Low-pass filter envelope simulates plucked string warmth
      filter.type = 'lowpass';
      filter.Q.setValueAtTime(1.4, startTime);
      filter.frequency.setValueAtTime(tech === 'harmonic' ? 5200 : 2800, startTime);
      filter.frequency.exponentialRampToValueAtTime(950, startTime + dur * 0.75);

      const peak = Math.min(0.14, 0.24 / Math.max(1, midis.length));
      const osc2Gain = ctx.createGain();
      osc2Gain.gain.setValueAtTime(tech === 'harmonic' ? 0.18 : 0.28, startTime);

      gain.gain.setValueAtTime(0.0008, startTime);
      gain.gain.linearRampToValueAtTime(peak, startTime + 0.014);
      gain.gain.exponentialRampToValueAtTime(peak * 0.45, startTime + 0.25);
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
    isPlaying: isPlaying,
    playGuitarNotes: playGuitarNotes,
  };
})();
