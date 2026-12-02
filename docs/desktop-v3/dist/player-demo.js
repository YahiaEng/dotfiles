(() => {
  'use strict';

  const lengthSeconds = 12;
  const rate = 48000;
  const bands = [
    {hz:31, label:'31 Hz', type:'lowshelf'},
    {hz:63, label:'63 Hz', type:'peaking'},
    {hz:125, label:'125 Hz', type:'peaking'},
    {hz:250, label:'250 Hz', type:'peaking'},
    {hz:500, label:'500 Hz', type:'peaking'},
    {hz:1000, label:'1 kHz', type:'peaking'},
    {hz:2000, label:'2 kHz', type:'peaking'},
    {hz:4000, label:'4 kHz', type:'peaking'},
    {hz:8000, label:'8 kHz', type:'peaking'},
    {hz:16000, label:'16 kHz', type:'highshelf'}
  ];
  const mounted = new WeakMap();
  const secondsText = value => '0:' + String(Math.floor(value)).padStart(2, '0');

  // An original four-bar arrangement, kept in memory only during playback.
  function createLoop(context) {
    const buffer = context.createBuffer(1, rate * lengthSeconds, rate);
    const samples = buffer.getChannelData(0);
    const chords = [[50,57,62,65,69],[46,53,58,62,65],[53,60,65,69,72],[48,55,60,64,67]];
    const circle = Math.PI * 2;
    let seed = 20437;

    function tone(at, duration, note, level, attack, decay) {
      const start = Math.round(at * rate);
      const count = Math.min(Math.round(rate * duration), samples.length - start);
      const step = circle * 440 * 2 ** ((note - 69) / 12) / rate;
      for (let i = 0; i < count; i++) {
        const t = i / rate;
        const env = Math.min(1, t / attack, (count - i) / (rate * .045)) * Math.exp(-t * decay);
        const phase = i * step;
        const oscillation = Math.sin(phase) + .25 * Math.sin(2 * phase) + .085 * Math.sin(4 * phase);
        samples[start + i] += level * env * oscillation;
      }
    }
    function brush(at, level) {
      const start = Math.round(at * rate);
      let previous = 0;
      for (let i = 0; i < rate * .12 && start + i < samples.length; i++) {
        seed = (Math.imul(1664525, seed) + 1013904223) | 0;
        const noise = seed / 2147483648;
        const t = i / rate;
        samples[start + i] += level * Math.min(1, t / .006) * Math.exp(-t * 57) * (noise - previous);
        previous = noise;
      }
    }
    chords.forEach((chord, bar) => {
      const at = bar * 3;
      tone(at, 2.9, chord[0] - 12, .19, .032, 1.35);
      chord.slice(1).forEach(note => tone(at, 2.95, note, .031, .27, .65));
      [2,3,4,1,3,2].forEach((degree, index) => {
        tone(at + index * .5, .88, chord[degree] + 12, .063, .009, 4.2);
      });
      for (let beat = 0; beat < 8; beat++) brush(at + beat * .375, beat % 2 ? .045 : .024);
    });
    return buffer;
  }

  window.mountStudyPlayer = function mountStudyPlayer(container) {
    mounted.get(container)?.();
    const root = document.createElement('div');
    root.className = 'study-player';
    root.innerHTML = `
      <div class="study-player-track">
        <div class="study-player-record" aria-hidden="true"><img src="assets/alternate1.webp" alt="" width="32" height="32"></div>
        <div class="study-player-title"><strong>Northbound</strong><span>Original synth loop · 12 seconds</span></div>
        <button class="study-player-transport" type="button" aria-label="Play Northbound">Play</button>
      </div>
      <canvas class="study-player-scope" height="46" aria-hidden="true"></canvas>
      <div class="study-player-time"><span>0:00</span><progress max="12" value="0" aria-label="Track progress"></progress><span>0:12</span></div>
      <div class="study-player-eqhead"><strong>Equalizer</strong><div>
        <button class="study-player-bypass" type="button" aria-pressed="false">Bypass</button>
        <button class="study-player-reset" type="button">Reset</button>
      </div></div>
      <div class="study-player-bands"></div>
      <span class="study-player-message" role="status"></span>`;
    container.replaceChildren(root);
    const get = selector => root.querySelector(selector);
    const transport = get('.study-player-transport');
    const message = get('.study-player-message');
    const bypassButton = get('.study-player-bypass');
    const time = get('.study-player-time span');
    const progress = get('progress');
    const canvas = get('canvas');
    const drawing = canvas.getContext('2d');
    const motion = window.matchMedia('(prefers-reduced-motion: reduce)');
    const settings = bands.map(() => 0);
    let bypass = false;
    let session = null;
    let offset = 0;
    let frame = 0;
    let tick = 0;
    let disposed = false;

    function applyBand(index) {
      const value = settings[index];
      const {input, output} = controls[index];
      const display = (value > 0 ? '+' : '') + value + ' dB';
      input.value = value;
      input.disabled = bypass;
      input.setAttribute('aria-valuetext', display);
      output.textContent = display;
      const current = session;
      current?.filters[index].gain.setTargetAtTime(bypass ? 0 : value, current.context.currentTime, .02);
    }
    const controls = bands.map((band, index) => {
      const label = document.createElement('label');
      label.className = 'study-player-band';
      const bandName = document.createElement('span');
      bandName.textContent = band.label;
      const input = document.createElement('input');
      Object.assign(input, {type:'range', min:-12, max:12, value:0, step:1});
      input.setAttribute('aria-label', band.label + ' gain');
      input.setAttribute('aria-orientation', 'vertical');
      const output = document.createElement('span');
      output.className = 'study-player-value';
      label.append(bandName, input, output);
      get('.study-player-bands').append(label);
      input.addEventListener('input', () => { settings[index] = Number(input.value); applyBand(index); });
      return {input, output};
    });
    controls.forEach((_, index) => applyBand(index));
    function configureBypass(value) {
      bypass = value;
      bypassButton.setAttribute('aria-pressed', String(bypass));
      controls.forEach((_, index) => applyBand(index));
    }
    bypassButton.onclick = () => configureBypass(!bypass);
    get('.study-player-reset').onclick = () => {
      settings.fill(0);
      configureBypass(false);
      message.textContent = 'Flat EQ restored.';
    };

    function draw(values) {
      if (!drawing) return;
      const {width, height} = canvas;
      drawing.clearRect(0, 0, width, height);
      const columns = Math.min(42, Math.max(20, Math.floor(width / 8)));
      const space = width / columns;
      drawing.fillStyle = values ? '#c0e9b5' : '#657f69';
      for (let i = 0; i < columns; i++) {
        const bin = values ? Math.round(2 * (values.length / 2) ** (i / (columns - 1))) : 0;
        const amplitude = values ? values[Math.min(values.length - 1, bin)] / 255 : 0;
        const h = Math.max(2, amplitude * height);
        drawing.fillRect(Math.floor(i * space), height - h, Math.max(1, Math.floor(space) - 2), h);
      }
    }
    function resizeScope() {
      const scale = Math.min(2, window.devicePixelRatio || 1);
      canvas.width = Math.max(1, Math.round(canvas.clientWidth * scale));
      canvas.height = Math.max(1, Math.round(canvas.clientHeight * scale));
      draw(null);
    }
    const resize = new ResizeObserver(resizeScope);
    resize.observe(canvas);
    function position() {
      return session?.started ? (offset + session.context.currentTime - session.startTime) % lengthSeconds : offset;
    }
    function showPosition(value) {
      progress.value = value;
      const label = secondsText(value);
      if (time.textContent !== label) time.textContent = label;
    }
    function stopRendering() {
      cancelAnimationFrame(frame);
      clearTimeout(tick);
    }
    function render(now = performance.now()) {
      stopRendering();
      if (!session?.started) return;
      if (motion.matches) {
        showPosition(position());
        draw(null);
        tick = setTimeout(render, 1000);
      } else {
        if (now - session.lastDraw >= 40) {
          showPosition(position());
          session.analyser.getByteFrequencyData(session.spectrum);
          draw(session.spectrum);
          session.lastDraw = now;
        }
        frame = requestAnimationFrame(render);
      }
    }
    function pause() {
      stopRendering();
      if (!session) return;
      offset = Math.max(0, position());
      const current = session;
      session = null;
      if (current.started) current.source.stop();
      current.source.disconnect();
      current.context.close().catch(() => {});
      showPosition(offset);
      draw(null);
      transport.textContent = 'Play';
      transport.setAttribute('aria-label', 'Play Northbound');
      root.classList.remove('study-player-playing');
    }
    async function play() {
      if (session) { pause(); return; }
      const Audio = window.AudioContext || window.webkitAudioContext;
      if (!Audio) { message.textContent = 'This browser does not provide Web Audio playback.'; return; }
      let current;
      let context;
      try {
        context = new Audio();
        const source = context.createBufferSource();
        const filters = bands.map(band => {
          const filter = context.createBiquadFilter();
          filter.type = band.type;
          filter.frequency.value = band.hz;
          filter.Q.value = .85;
          return filter;
        });
        const headroom = context.createGain();
        headroom.gain.value = .47;
        const analyser = context.createAnalyser();
        analyser.fftSize = 2048;
        analyser.smoothingTimeConstant = .76;
        [headroom, ...filters, analyser, context.destination].reduce((a, b) => { a.connect(b); return b; }, source);
        current = {context, source, filters, analyser, spectrum:new Uint8Array(analyser.frequencyBinCount), started:false, lastDraw:0};
        session = current;
        controls.forEach((_, index) => applyBand(index));
        await context.resume();
        if (disposed || current !== session) return;
        source.buffer = createLoop(context);
        source.loop = true;
        current.startTime = context.currentTime;
        source.start(0, offset);
        current.started = true;
        message.textContent = '';
        transport.textContent = 'Pause';
        transport.setAttribute('aria-label', 'Pause Northbound');
        root.classList.add('study-player-playing');
        render();
      } catch {
        if (session === current && session) pause();
        else if (!current && context) context.close().catch(() => {});
        if (!disposed) message.textContent = 'Playback could not start. Try Play again.';
      }
    }
    transport.onclick = play;
    function onVisibility() { if (document.hidden) pause(); }
    document.addEventListener('visibilitychange', onVisibility);
    window.addEventListener('pagehide', pause);
    motion.addEventListener('change', render);
    const visibility = new IntersectionObserver(entries => {
      if (!entries[entries.length - 1].isIntersecting) pause();
    });
    visibility.observe(root);

    function cleanup() {
      disposed = true;
      pause();
      resize.disconnect();
      visibility.disconnect();
      document.removeEventListener('visibilitychange', onVisibility);
      window.removeEventListener('pagehide', pause);
      motion.removeEventListener('change', render);
      mounted.delete(container);
      root.remove();
    }
    mounted.set(container, cleanup);
    return cleanup;
  };
})();
