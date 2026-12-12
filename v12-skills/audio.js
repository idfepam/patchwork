// Sound: every sound is synthesised here, so there are no audio files.
// Mixing graph:  sfx ─┐
//                ui ──┼─► master ─► trim ─► limiter ─► out
//   music ─► duck ────┘
// The settings sliders act on the buses, never on single sounds. Music is ducked on its own
// bus, so ducking never overwrites the player's music slider.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.GameAudio = factory();
})(typeof self !== 'undefined' ? self : this, function () {
  const MUSIC_LIFT = 2.5;     // music level against the effects, set from the same measurement
  // Overall level. Measured 2026-12-11 on a 40 s offline render at the default sliders
  // (BS.1770 gated loudness): fights -24.6 LUFS, days -26.7 LUFS, sample peak -3.6 dBFS.
  // Target: -24 LUFS (+/-2), peak at or under -1 dB. Measure again after changing any sound.
  const TRIM = 1.0;
  const BPM = 96, BEAT = 60 / BPM, BAR = BEAT * 4;
  const MAX_VOICES = 4;       // of one sound at once; more are dropped, not stacked
  const dB = (x) => Math.pow(10, x / 20);
  // Chords, one per bar: A minor, F, C, G. Frequencies in Hz.
  const CHORDS = [[110, 130.81, 164.81], [87.31, 110, 130.81], [130.81, 164.81, 196], [98, 123.47, 146.83]];
  const SPARKLE = [440, 523.25, 587.33, 659.25, 783.99]; // A minor pentatonic

  // ctx: an AudioContext or OfflineAudioContext. rnd: source of variation (Math.random in play).
  function create(ctx, rnd) {
    rnd = rnd || Math.random;
    const node = (v) => { const g = ctx.createGain(); g.gain.value = v; return g; };
    const limiter = ctx.createDynamicsCompressor();
    limiter.threshold.value = -3; limiter.knee.value = 0; limiter.ratio.value = 20; limiter.attack.value = 0.003; limiter.release.value = 0.1;
    const bus = { master: node(1), music: node(1), duck: node(1), sfx: node(1), ui: node(1) };
    const trim = node(TRIM);
    bus.music.connect(bus.duck); bus.duck.connect(bus.master);
    bus.sfx.connect(bus.master); bus.ui.connect(bus.master);
    bus.master.connect(trim); trim.connect(limiter); limiter.connect(ctx.destination);

    const noiseBuf = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
    { const d = noiseBuf.getChannelData(0); let s = 12345; for (let i = 0; i < d.length; i++) { s = (Math.imul(s, 1664525) + 1013904223) | 0; d[i] = (s >>> 0) / 2147483648 - 1; } }

    // A settings slider (0..1) to bus gain. Squared, so the change is spread over the whole
    // travel instead of bunched at the bottom; 0 is true silence.
    function setVolume(name, slider) {
      const g = Math.min(1, Math.max(0, slider));
      bus[name].gain.setTargetAtTime(g * g, ctx.currentTime, 0.02);
    }
    function out(to, pan) {
      if (!pan || !ctx.createStereoPanner) return bus[to];
      const p = ctx.createStereoPanner(); p.pan.value = pan; p.connect(bus[to]); return p;
    }
    const voices = {};
    function claim(name, at, dur) {
      const list = (voices[name] = (voices[name] || []).filter((end) => end > at));
      if (list.length >= MAX_VOICES) return false;
      list.push(at + dur);
      return true;
    }
    // One enveloped oscillator, optionally gliding from f0 to f1.
    function tone(o) {
      const t = o.at, osc = ctx.createOscillator(), g = node(0);
      osc.type = o.type || 'sine';
      osc.frequency.setValueAtTime(o.f0, t);
      if (o.f1 && o.f1 !== o.f0) osc.frequency.exponentialRampToValueAtTime(o.f1, t + o.dur);
      g.gain.setValueAtTime(0, t);
      g.gain.linearRampToValueAtTime(o.vol, t + (o.attack || 0.005));
      g.gain.exponentialRampToValueAtTime(0.0001, t + o.dur);
      let last = g;
      if (o.lowpass) { const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = o.lowpass; g.connect(f); last = f; }
      osc.connect(g); last.connect(o.to);
      osc.start(t); osc.stop(t + o.dur + 0.02);
    }
    // One burst of filtered noise.
    function noise(o) {
      const t = o.at, src = ctx.createBufferSource(), f = ctx.createBiquadFilter(), g = node(0);
      src.buffer = noiseBuf; src.loop = true;
      f.type = o.kind || 'bandpass'; f.Q.value = o.q || 1;
      f.frequency.setValueAtTime(o.f0, t);
      if (o.f1) f.frequency.exponentialRampToValueAtTime(o.f1, t + o.dur);
      g.gain.setValueAtTime(0, t);
      g.gain.linearRampToValueAtTime(o.vol, t + (o.attack || 0.003));
      g.gain.exponentialRampToValueAtTime(0.0001, t + o.dur);
      src.connect(f); f.connect(g); g.connect(o.to);
      src.start(t, rnd() * 0.5); src.stop(t + o.dur + 0.02);
    }

    // Every sound: (at, to, p, v) -> plays. p: pitch factor, v: volume factor, both varied per play.
    const SOUNDS = {
      hit: [0.16, (t, to, p, v) => { noise({ at: t, to, dur: 0.09, f0: 1400 * p, f1: 500, q: 0.8, vol: 0.5 * v }); tone({ at: t, to, f0: 150 * p, f1: 60, dur: 0.14, vol: 0.55 * v }); }],
      crit: [0.3, (t, to, p, v) => { noise({ at: t, to, dur: 0.12, f0: 2200 * p, f1: 500, q: 0.7, vol: 0.6 * v }); tone({ at: t, to, f0: 130 * p, f1: 45, dur: 0.22, vol: 0.7 * v }); tone({ at: t + 0.01, to, type: 'triangle', f0: 1320 * p, f1: 1980 * p, dur: 0.18, vol: 0.22 * v }); }],
      miss: [0.18, (t, to, p, v) => noise({ at: t, to, dur: 0.16, f0: 500 * p, f1: 2600 * p, q: 2.5, vol: 0.22 * v, attack: 0.04 })],
      blood: [0.2, (t, to, p, v) => { tone({ at: t, to, f0: 200 * p, f1: 90, dur: 0.16, vol: 0.4 * v }); noise({ at: t, to, dur: 0.12, f0: 500, q: 1.5, vol: 0.2 * v }); }],
      toxin: [0.24, (t, to, p, v) => { for (let k = 0; k < 3; k++) tone({ at: t + k * 0.05, to, f0: (300 + k * 130) * p, f1: (520 + k * 130) * p, dur: 0.07, vol: 0.26 * v }); }],
      charge: [0.2, (t, to, p, v) => { tone({ at: t, to, type: 'sawtooth', f0: 1500 * p, f1: 240, dur: 0.14, vol: 0.2 * v, lowpass: 3500 }); noise({ at: t, to, dur: 0.06, f0: 5000, q: 0.6, vol: 0.2 * v, kind: 'highpass' }); }],
      reflect: [0.14, (t, to, p, v) => tone({ at: t, to, type: 'square', f0: 620 * p, f1: 310, dur: 0.1, vol: 0.14 * v, lowpass: 2500 })],
      sever: [0.5, (t, to, p, v) => { noise({ at: t, to, dur: 0.3, f0: 900 * p, f1: 150, q: 0.6, vol: 0.75 * v }); tone({ at: t, to, type: 'sawtooth', f0: 220 * p, f1: 40, dur: 0.4, vol: 0.5 * v, lowpass: 1200 }); tone({ at: t + 0.02, to, f0: 80, f1: 35, dur: 0.35, vol: 0.7 * v }); }],
      regrow: [0.4, (t, to, p, v) => { [0, 4, 7].forEach((s, k) => tone({ at: t + k * 0.07, to, type: 'triangle', f0: 392 * p * Math.pow(2, s / 12), dur: 0.2, vol: 0.2 * v })); }],
      start: [0.5, (t, to, p, v) => { tone({ at: t, to, f0: 70, f1: 140, dur: 0.4, vol: 0.5 * v, attack: 0.05 }); noise({ at: t, to, dur: 0.4, f0: 300, f1: 2400, q: 1.2, vol: 0.18 * v, attack: 0.2 }); }],
      win: [1.2, (t, to, p, v) => { [0, 4, 7, 12].forEach((s, k) => tone({ at: t + k * 0.11, to, type: 'triangle', f0: 440 * Math.pow(2, s / 12), dur: 0.5, vol: 0.3 * v })); }],
      lose: [1.3, (t, to, p, v) => { [0, -3, -7, -12].forEach((s, k) => tone({ at: t + k * 0.16, to, type: 'triangle', f0: 330 * Math.pow(2, s / 12), dur: 0.6, vol: 0.3 * v, lowpass: 1500 })); }],
      click: [0.05, (t, to, p, v) => tone({ at: t, to, type: 'triangle', f0: 900 * p, f1: 700 * p, dur: 0.04, vol: 0.2 * v })],
      pick: [0.2, (t, to, p, v) => { tone({ at: t, to, type: 'triangle', f0: 520 * p, dur: 0.16, vol: 0.28 * v }); tone({ at: t + 0.05, to, type: 'triangle', f0: 780 * p, dur: 0.14, vol: 0.2 * v }); }],
      grow: [0.3, (t, to, p, v) => tone({ at: t, to, type: 'sine', f0: 330 * p, f1: 660 * p, dur: 0.26, vol: 0.3 * v, attack: 0.03 })],
      splice: [0.5, (t, to, p, v) => { tone({ at: t, to, type: 'sawtooth', f0: 220 * p, f1: 330 * p, dur: 0.4, vol: 0.16 * v, lowpass: 1800 }); tone({ at: t, to, type: 'sawtooth', f0: 495 * p, f1: 330 * p, dur: 0.4, vol: 0.16 * v, lowpass: 1800 }); tone({ at: t + 0.38, to, type: 'triangle', f0: 660 * p, dur: 0.2, vol: 0.25 * v }); }],
      deny: [0.14, (t, to, p, v) => tone({ at: t, to, type: 'square', f0: 160, f1: 120, dur: 0.12, vol: 0.14 * v, lowpass: 900 })],
    };
    // Play a sound on a bus. Repeats never sound identical: up to a semitone of pitch and 2 dB
    // of volume either way. opts: { bus: 'sfx' | 'ui', pan: -1..1, at: seconds from now }.
    function play(name, opts) {
      opts = opts || {};
      const s = SOUNDS[name];
      if (!s) return false;
      const at = ctx.currentTime + (opts.at || 0);
      if (!claim(name, at, s[0])) return false;
      const p = Math.pow(2, (rnd() * 2 - 1) / 12), v = dB((rnd() * 2 - 1) * 2);
      s[1](at, out(opts.bus || 'sfx', opts.pan), p, v);
      return true;
    }
    // Dip the music under something important, then let it back up. A slow release, so it
    // does not pump.
    function duck(depthDb, hold) {
      const t = ctx.currentTime, g = bus.duck.gain;
      g.cancelScheduledValues(t);
      g.setTargetAtTime(dB(depthDb || -12), t, 0.03);
      g.setTargetAtTime(1, t + (hold || 0.4), 0.18);
    }

    // ---- music: a pad that is always there, and a pulse layer that joins during fights ----
    // Layers change on bar lines only, because each bar is scheduled whole on the audio clock.
    const musicIn = node(MUSIC_LIFT); musicIn.connect(bus.music);
    let intensity = 0, nextBar = 0, barIndex = 0, timer = null;
    function scheduleBar(t, index, level) {
      const chord = CHORDS[index % CHORDS.length], to = musicIn;
      for (const f of chord) for (const cents of [-5, 5]) {
        tone({ at: t, to, type: 'triangle', f0: f * 2 * Math.pow(2, cents / 1200), dur: BAR + 0.6, vol: 0.05, attack: 0.7, lowpass: 900 });
      }
      tone({ at: t, to, f0: chord[0] / 2, dur: BAR + 0.2, vol: 0.12, attack: 0.3 });
      if (!level) {
        // By day: a few high notes, never the same bar twice.
        for (let k = 0; k < 8; k++) if (rnd() < 0.22) tone({ at: t + k * BEAT / 2, to, type: 'sine', f0: SPARKLE[Math.floor(rnd() * SPARKLE.length)], dur: 0.9, vol: 0.05, attack: 0.02 });
        return;
      }
      // In a fight: a pulse on every beat and ticks between.
      for (let b = 0; b < 4; b++) {
        tone({ at: t + b * BEAT, to, type: 'sawtooth', f0: chord[0] * (b === 2 ? 1.5 : 1), dur: BEAT * 0.5, vol: 0.13, lowpass: 500 });
        tone({ at: t + b * BEAT, to, f0: 95, f1: 42, dur: 0.16, vol: b % 2 ? 0.16 : 0.26 });
        noise({ at: t + b * BEAT + BEAT / 2, to, dur: 0.04, f0: 7000, q: 0.7, vol: 0.05, kind: 'highpass' });
      }
    }
    function tick() {
      while (nextBar < ctx.currentTime + 0.3) { scheduleBar(nextBar, barIndex++, intensity); nextBar += BAR; }
    }
    return {
      ctx, bus, setVolume, play, duck, scheduleBar, SOUNDS,
      startMusic() { if (timer) return; nextBar = ctx.currentTime + 0.1; tick(); timer = setInterval(tick, 100); },
      stopMusic() { clearInterval(timer); timer = null; },
      // 0: day, 1: fight. Takes effect at the next bar line.
      setIntensity(level) { intensity = level; },
    };
  }
  return { create, BPM, BEAT, BAR, TRIM, MAX_VOICES };
});
