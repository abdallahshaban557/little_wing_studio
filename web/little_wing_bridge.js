// Little Wing Studio Web Bridge:
// 1) YouTube IFrame Player API controller with live playerState + duration + time sync
// 2) Local HTML5 <video> file loader (Blob URL) with identical state/time telemetry
// 3) Expressive Web Audio API Stratocaster synthesizer supporting micro-intonation
//    (quarter-tone curls, 55ms grace hammers/pulls, bend-and-release, ghost notes,
//     cents micro-tuning, and realistic wrist vibrato)
(function () {
  if (window.LittleWingBridge) return;

  let ytApiReady = false;
  let ytApiLoading = false;
  let pendingInit = null;
  let ytPlayer = null;
  let ytStateCode = -1;
  let htmlVideo = null;
  let htmlVideoState = 'unstarted';
  let htmlAudio = null;
  let htmlAudioState = 'unstarted';
  let activeMode = 'none'; // 'youtube' | 'local' | 'audio' | 'none'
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

  function destroyDirectAudio() {
    if (htmlAudio) {
      try {
        htmlAudio.pause();
        htmlAudio.src = '';
      } catch (_) {}
    }
    htmlAudio = null;
    htmlAudioState = 'unstarted';
  }

  function mountDirectAudio(audioUrl) {
    activeMode = 'audio';
    destroyYoutube();
    htmlVideo = null;
    htmlVideoState = 'unstarted';
    destroyDirectAudio();
    const a = new Audio();
    a.crossOrigin = 'anonymous';
    a.preload = 'auto';
    a.src = audioUrl;
    a.addEventListener('playing', function () {
      htmlAudioState = 'playing';
    });
    a.addEventListener('pause', function () {
      htmlAudioState = 'paused';
    });
    a.addEventListener('waiting', function () {
      htmlAudioState = 'buffering';
    });
    a.addEventListener('ended', function () {
      htmlAudioState = 'ended';
    });
    htmlAudio = a;
    htmlAudioState = 'paused';
  }

  function mountYouTube(containerId, videoId) {
    activeMode = 'youtube';
    destroyDirectAudio();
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
    destroyDirectAudio();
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
    input.accept = 'video/*,audio/*';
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
    } else if (activeMode === 'audio' && htmlAudio) {
      htmlAudio.play().catch(function () {});
    }
  }

  function pause() {
    if (activeMode === 'youtube' && ytPlayer && ytPlayer.pauseVideo) {
      ytPlayer.pauseVideo();
    } else if (activeMode === 'local' && htmlVideo) {
      htmlVideo.pause();
    } else if (activeMode === 'audio' && htmlAudio) {
      htmlAudio.pause();
    }
  }

  function seekTo(seconds) {
    if (activeMode === 'youtube' && ytPlayer && ytPlayer.seekTo) {
      ytPlayer.seekTo(Math.max(0, seconds), true);
    } else if (activeMode === 'local' && htmlVideo) {
      htmlVideo.currentTime = Math.max(0, seconds);
    } else if (activeMode === 'audio' && htmlAudio) {
      htmlAudio.currentTime = Math.max(0, seconds);
    }
  }

  function setPlaybackRate(rate) {
    if (activeMode === 'youtube' && ytPlayer && ytPlayer.setPlaybackRate) {
      ytPlayer.setPlaybackRate(rate);
    } else if (activeMode === 'local' && htmlVideo) {
      htmlVideo.playbackRate = rate;
    } else if (activeMode === 'audio' && htmlAudio) {
      htmlAudio.playbackRate = rate;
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
    if (activeMode === 'audio' && htmlAudio) {
      return typeof htmlAudio.currentTime === 'number'
        ? htmlAudio.currentTime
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
    if (activeMode === 'audio' && htmlAudio) {
      const d = htmlAudio.duration;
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
    if (activeMode === 'audio' && htmlAudio) {
      if (htmlAudio.ended) return 'ended';
      if (htmlAudio.paused) return 'paused';
      return htmlAudioState === 'buffering' ? 'buffering' : 'playing';
    }
    return 'unstarted';
  }

  function isPlaying() {
    return getPlayerState() === 'playing';
  }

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

  function playGuitarNotesDetailed(
    midiCsv,
    targetMidiCsv,
    techCsv,
    vibHzCsv,
    vibCentsCsv,
    durationSec
  ) {
    const ctx = ensureAudioContext();
    if (!ctx || !midiCsv) return;

    const midis = midiCsv.split(',').map(Number);
    const targets = targetMidiCsv ? targetMidiCsv.split(',').map(Number) : [];
    const techs = techCsv ? techCsv.split(',') : [];
    const vibHzs = vibHzCsv ? vibHzCsv.split(',').map(Number) : [];
    const vibCentsList = vibCentsCsv ? vibCentsCsv.split(',').map(Number) : [];

    const now = ctx.currentTime;
    const dur = Math.max(0.22, Math.min(durationSec || 0.85, 3.6));

    midis.forEach(function (midi, idx) {
      if (!midi || isNaN(midi)) return;
      const tech = techs[idx] || 'normal';
      const targetMidi = !isNaN(targets[idx]) ? targets[idx] : midi;
      const vibHz = !isNaN(vibHzs[idx]) && vibHzs[idx] > 0 ? vibHzs[idx] : 5.6;
      const vibCents =
        !isNaN(vibCentsList[idx]) && vibCentsList[idx] > 0
          ? vibCentsList[idx]
          : 0;
      const startTime = now + idx * 0.014;

      const osc1 = ctx.createOscillator();
      const osc2 = ctx.createOscillator();
      const filter = ctx.createBiquadFilter();
      const gain = ctx.createGain();

      const baseFreq = midiToFreq(midi);
      const targetFreq = midiToFreq(targetMidi);

      // Percussive mutes, rakes & 16th-note ghost brushes
      if (tech === 'deadMute' || tech === 'rake' || tech === 'ghostNote') {
        const isSoft = tech === 'ghostNote';
        osc1.type = 'triangle';
        osc1.frequency.setValueAtTime(140 + idx * 32, startTime);
        filter.type = 'bandpass';
        filter.frequency.setValueAtTime(isSoft ? 480 : 660, startTime);
        gain.gain.setValueAtTime(0.001, startTime);
        gain.gain.linearRampToValueAtTime(isSoft ? 0.045 : 0.085, startTime + 0.006);
        gain.gain.exponentialRampToValueAtTime(0.0001, startTime + (isSoft ? 0.045 : 0.065));
        osc1.connect(filter);
        filter.connect(gain);
        gain.connect(ctx.destination);
        osc1.start(startTime);
        osc1.stop(startTime + 0.08);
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

      // Expressive micro-intonation pitch curves
      if (tech === 'bendQuarter') {
        // Quick bluesy +50c curl
        const curlTime = Math.min(0.14, dur * 0.45);
        osc1.frequency.exponentialRampToValueAtTime(targetFreq, startTime + curlTime);
        osc2.frequency.exponentialRampToValueAtTime(targetFreq * 1.0018, startTime + curlTime);
      } else if (
        tech === 'bendHalf' ||
        tech === 'bendFull' ||
        tech === 'bendOneHalf'
      ) {
        const bendTime = Math.min(0.24, dur * 0.42);
        osc1.frequency.exponentialRampToValueAtTime(targetFreq, startTime + bendTime);
        osc2.frequency.exponentialRampToValueAtTime(targetFreq * 1.0018, startTime + bendTime);
      } else if (tech === 'bendAndRelease') {
        const peakAt = Math.min(0.22, dur * 0.38);
        const releaseAt = Math.min(0.48, dur * 0.8);
        osc1.frequency.exponentialRampToValueAtTime(targetFreq, startTime + peakAt);
        osc2.frequency.exponentialRampToValueAtTime(targetFreq * 1.0018, startTime + peakAt);
        osc1.frequency.exponentialRampToValueAtTime(baseFreq, startTime + releaseAt);
        osc2.frequency.exponentialRampToValueAtTime(baseFreq * 1.0018, startTime + releaseAt);
      } else if (tech === 'preBendRelease') {
        osc1.frequency.setValueAtTime(targetFreq, startTime);
        osc2.frequency.setValueAtTime(targetFreq * 1.0018, startTime);
        const relAt = Math.min(0.32, dur * 0.6);
        osc1.frequency.exponentialRampToValueAtTime(baseFreq, startTime + relAt);
        osc2.frequency.exponentialRampToValueAtTime(baseFreq * 1.0018, startTime + relAt);
      } else if (tech === 'graceSlideIn') {
        // Quick 60ms slide-in from 2 semitones below
        const belowFreq = midiToFreq(midi - 2);
        osc1.frequency.setValueAtTime(belowFreq, startTime);
        osc2.frequency.setValueAtTime(belowFreq * 1.0018, startTime);
        osc1.frequency.exponentialRampToValueAtTime(baseFreq, startTime + 0.065);
        osc2.frequency.exponentialRampToValueAtTime(baseFreq * 1.0018, startTime + 0.065);
      } else if (tech === 'slideUp' || tech === 'slideDown') {
        const slideAt = Math.min(0.16, dur * 0.4);
        osc1.frequency.exponentialRampToValueAtTime(targetFreq, startTime + slideAt);
        osc2.frequency.exponentialRampToValueAtTime(targetFreq * 1.0018, startTime + slideAt);
      } else if (tech === 'graceHammer' || tech === 'gracePull') {
        // Lightning-fast 55ms 32nd-note grace flick
        const slurAt = startTime + 0.055;
        osc1.frequency.setValueAtTime(targetFreq, slurAt);
        osc2.frequency.setValueAtTime(targetFreq * 1.0018, slurAt);
      } else if (tech === 'hammerOn' || tech === 'pullOff') {
        const slurAt = startTime + Math.min(0.13, dur * 0.38);
        osc1.frequency.setValueAtTime(targetFreq, slurAt);
        osc2.frequency.setValueAtTime(targetFreq * 1.0018, slurAt);
      } else if (Math.abs(targetMidi - midi) > 0.05) {
        // Subtle micro-intonation pitch lean (e.g. +35c blue 3rd)
        osc1.frequency.exponentialRampToValueAtTime(targetFreq, startTime + 0.12);
        osc2.frequency.exponentialRampToValueAtTime(targetFreq * 1.0018, startTime + 0.12);
      }

      // Expressive wrist vibrato LFO
      const shouldVibrato =
        vibCents > 0 ||
        tech === 'vibrato' ||
        tech === 'bendFull' ||
        tech === 'bendOneHalf';
      if (shouldVibrato && dur > 0.25) {
        const centsDepth = vibCents > 0 ? vibCents : 22;
        const freqDeviation = targetFreq * (Math.pow(2, centsDepth / 1200) - 1);
        const lfo = ctx.createOscillator();
        const lfoGain = ctx.createGain();
        lfo.frequency.setValueAtTime(vibHz, startTime);
        lfoGain.gain.setValueAtTime(0.001, startTime + 0.14);
        lfoGain.gain.linearRampToValueAtTime(freqDeviation, startTime + 0.28);
        lfo.connect(lfoGain);
        lfoGain.connect(osc1.frequency);
        lfoGain.connect(osc2.frequency);
        lfo.start(startTime + 0.14);
        lfo.stop(startTime + dur);
      }

      filter.type = 'lowpass';
      filter.Q.setValueAtTime(1.4, startTime);
      filter.frequency.setValueAtTime(
        tech === 'harmonic' ? 5200 : 2850,
        startTime
      );
      filter.frequency.exponentialRampToValueAtTime(920, startTime + dur * 0.78);

      const peak = Math.min(0.14, 0.24 / Math.max(1, midis.length));
      const osc2Gain = ctx.createGain();
      osc2Gain.gain.setValueAtTime(tech === 'harmonic' ? 0.18 : 0.28, startTime);

      gain.gain.setValueAtTime(0.0008, startTime);
      gain.gain.linearRampToValueAtTime(peak, startTime + 0.011);
      gain.gain.exponentialRampToValueAtTime(peak * 0.45, startTime + Math.min(0.2, dur * 0.45));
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
    mountDirectAudio: mountDirectAudio,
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
    playGuitarNotesDetailed: playGuitarNotesDetailed,
  };
})();
