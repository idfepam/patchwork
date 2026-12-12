// Fight feel: screen shake from decaying trauma, hit-stop, and a limit on flashes.
// It only ever moves the picture and slows the playback clock; the fight itself is decided
// before playback starts and is never touched. Time is passed in, so this runs in tests too.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.Feel = factory();
})(typeof self !== 'undefined' ? self : this, function () {
  // One bundle per size of event, so the whole fight stays in proportion.
  // trauma 0..1, stop in seconds, flash: whether the picture may flash.
  const TIERS = {
    small: { trauma: 0.14, stop: 0, flash: false, pop: 0.05 },   // a spill, a miss
    hit: { trauma: 0.22, stop: 0, flash: false, pop: 0.09 },     // an ordinary hit: the routine event, kept light
    medium: { trauma: 0.45, stop: 0.05, flash: true, pop: 0.14 }, // a crit, a part growing back
    large: { trauma: 0.85, stop: 0.12, flash: true, pop: 0.2 },   // a part cut off, a creature dying
  };
  const DECAY = 1.6;        // trauma lost per real second
  const MAX_STOP = 0.15;    // a freeze never lasts longer than this, however many hits overlap
  const REST = 0.25;        // real seconds after a freeze before another may start
  const SLOW = 0.05;        // playback speed during a freeze
  const MAX = { x: 9, y: 6, roll: 2.2 }; // pixels, pixels, degrees at full trauma
  const FLASHES_PER_SECOND = 3; // WCAG 2.3.1: three flashes or below in any second

  function create() {
    const trauma = [0, 0];
    let phase = 0, stopStart = -9, stopEnd = -9;
    const flashes = [];
    return {
      trauma,
      // Hits add up; they do not reset the shake.
      addTrauma(i, amount) { trauma[i] = Math.min(1, trauma[i] + amount); },
      // Advance by real seconds (never by slowed fight time, or the shake would hang off-centre
      // during a freeze). Returns the offset of each picture: { x, y, roll }.
      step(dt, strength) {
        phase += dt * 30;
        return trauma.map((t, i) => {
          trauma[i] = Math.max(0, t - DECAY * dt);
          const s = trauma[i] * trauma[i] * strength; // squared: light hits barely move, heavy ones punch
          if (!s) return { x: 0, y: 0, roll: 0 };
          // Sines at unrelated rates: smooth, not a per-frame random buzz.
          const p = phase + i * 11;
          return { x: MAX.x * s * Math.sin(p * 1.7), y: MAX.y * s * Math.sin(p * 2.3), roll: MAX.roll * s * Math.sin(p * 1.1) };
        });
      },
      resting() { return trauma[0] === 0 && trauma[1] === 0; },
      // Freeze the playback clock for a moment. Overlapping freezes share one end, and the
      // total is capped, so a burst of hits can never lock the fight.
      hitStop(now, seconds) {
        if (!seconds) return;
        if (now >= stopEnd) {
          if (now - stopEnd < REST) return; // the fight must run for a while between freezes
          stopStart = now;
        }
        stopEnd = Math.min(Math.max(stopEnd, now + seconds), stopStart + MAX_STOP);
      },
      // How fast the fight clock runs right now: SLOW during a freeze, else 1.
      scale(now) { return now < stopEnd ? SLOW : 1; },
      // Whether one more flash is allowed right now. Records it when it is.
      mayFlash(now) {
        while (flashes.length && now - flashes[0] >= 1) flashes.shift();
        if (flashes.length >= FLASHES_PER_SECOND) return false;
        flashes.push(now);
        return true;
      },
      reset() { trauma[0] = trauma[1] = 0; stopStart = stopEnd = -9; flashes.length = 0; },
    };
  }
  return { TIERS, DECAY, MAX_STOP, REST, SLOW, FLASHES_PER_SECOND, create };
});
