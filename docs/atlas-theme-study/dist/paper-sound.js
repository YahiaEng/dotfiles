// Each cue is synthesized from a quiet filtered texture and a short tone.
const cues = {
  index: { length: .085, pitch: 550, finish: 465, noise: 1550, level: .028 },
  open: { length: .19, pitch: 305, finish: 395, noise: 1200, level: .035 },
  close: { length: .14, pitch: 340, finish: 232, noise: 940, level: .031 },
  pin: { length: .23, pitch: 440, finish: 585, noise: 1700, level: .038 },
};

export const paperSound = {
  enabled: false,
  unavailable: false,
  context: null,
  lastStart: -1,
  lastCue: "",

  async toggle() {
    if (this.enabled) {
      this.enabled = false;
      await this.context.suspend();
      return false;
    }
    try {
      this.context ??= new AudioContext();
      await this.context.resume();
      this.enabled = this.context.state === "running";
      this.unavailable = !this.enabled;
      if (this.enabled) this.play("index");
    } catch {
      this.enabled = false;
      this.unavailable = true;
    }
    return this.enabled;
  },

  play(name) {
    const context = this.context;
    if (!this.enabled || context.state !== "running") return;
    const now = context.currentTime;
    if (name === this.lastCue && now - this.lastStart < .036) return;
    this.lastStart = now;
    this.lastCue = name;
    const { length, pitch, finish, noise, level } = cues[name];
    const end = now + length;
    const out = context.createGain();
    out.gain.setValueAtTime(.0001, now);
    out.gain.exponentialRampToValueAtTime(level, now + .012);
    out.gain.exponentialRampToValueAtTime(.0001, end);
    out.connect(context.destination);

    const tone = context.createOscillator();
    const toneLevel = context.createGain();
    tone.type = "sine";
    tone.frequency.setValueAtTime(pitch, now);
    tone.frequency.exponentialRampToValueAtTime(finish, end);
    toneLevel.gain.value = .28;
    tone.connect(toneLevel).connect(out);

    const samples = context.createBuffer(1, Math.ceil(context.sampleRate * length), context.sampleRate);
    const channel = samples.getChannelData(0);
    for (let i = 0; i < channel.length; i++) channel[i] = (Math.random() * 2 - 1);
    const grit = context.createBufferSource();
    const filter = context.createBiquadFilter();
    grit.buffer = samples;
    filter.type = "bandpass";
    filter.frequency.value = noise;
    filter.Q.value = .65;
    grit.connect(filter).connect(out);
    tone.start(now);
    grit.start(now);
    tone.stop(end);
    tone.onended = () => { tone.disconnect(); grit.disconnect(); filter.disconnect(); toneLevel.disconnect(); out.disconnect(); };
  },
};
