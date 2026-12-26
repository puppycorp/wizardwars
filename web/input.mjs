const byId = id => document.getElementById(id);
const keys = new Map([
  ['ShiftLeft', 225], ['ShiftRight', 229], ['ControlLeft', 224], ['ControlRight', 228],
  ['Space', 44], ['Tab', 43], ['ArrowUp', 82], ['ArrowDown', 81], ['ArrowLeft', 80], ['ArrowRight', 79],
  ['BracketLeft', 47], ['BracketRight', 48], ['Backslash', 49],
]);
for (const letter of 'WASDZQREGLFXCVBT') keys.set('Key' + letter, letter.charCodeAt(0) - 61);
for (let n = 0; n < 10; n++) keys.set('Digit' + ((n + 1) % 10), 30 + n);

export function controls(canvas, playing, wasm) {
  const guide = byId('guide');
  const active = () => playing() && !guide.open;
  const pointers = new Map();
  const stick = byId('stick');
  const thumb = stick.querySelector('i');
  const hideHint = () => {byId('aimHint').hidden = true;};
  const key = (n, down) => wasm().play_key(BigInt(n), BigInt(down));
  const mouse = (button, down) => wasm().play_mouse(BigInt(button), BigInt(down));
  const look = (x, y) => wasm().play_look(BigInt(Math.round(x)), BigInt(Math.round(y)));

  function reset() {
    pointers.clear();
    thumb.style.transform = '';
    wasm()?.web_blur();
  }

  function showGuide() {
    reset();
    if (document.pointerLockElement) document.exitPointerLock();
    byId('exitMatch').hidden = !playing();
    byId('resume').textContent = playing() ? 'Resume' : 'Back';
    guide.showModal();
  }
  byId('menu').onclick = byId('controls').onclick = showGuide;
  document.addEventListener('pointerlockchange', () => {
    document.body.classList.toggle('locked', Boolean(document.pointerLockElement));
    if (document.pointerLockElement) hideHint();
    else reset();
  });
  const lock = () => {
    if (!document.pointerLockElement && canvas.requestPointerLock) {
      // The drag handler remains available if pointer lock is denied.
      try {canvas.requestPointerLock()?.catch(() => {});} catch {}
    }
  };
  byId('resume').addEventListener('click', () => {
    if (playing() && matchMedia('(pointer: fine)').matches) lock();
  });
  for (const type of ['keydown', 'keyup']) {
    window.addEventListener(type, event => {
      if (!active() || event.metaKey || event.altKey) return;
      if (event.code === 'Escape') {
        if (type === 'keydown' && !document.pointerLockElement) showGuide();
        return;
      }
      const code = keys.get(event.code);
      if (!code) return;
      event.preventDefault();
      if (!event.repeat) key(code, type === 'keydown');
      hideHint();
    });
  }
  canvas.addEventListener('contextmenu', event => event.preventDefault());
  canvas.addEventListener('mousedown', event => {
    if (!active() || event.button > 2) return;
    event.preventDefault();
    lock();
    hideHint();
    mouse(event.button + 1, true);
  });
  window.addEventListener('mouseup', event => {
    if (active() && event.button < 3) mouse(event.button + 1, false);
  });
  window.addEventListener('mousemove', event => {
    if (active() && (document.pointerLockElement || event.buttons)) look(event.movementX, event.movementY);
  });
  canvas.addEventListener('wheel', event => {
    if (!active()) return;
    event.preventDefault();
    wasm().play_wheel(BigInt(-Math.sign(event.deltaY)));
  }, {passive: false});

  function moveStick(e) {
    const rect = stick.getBoundingClientRect();
    let x = (e.clientX - rect.x) * 2 / rect.width - 1;
    let y = (e.clientY - rect.y) * 2 / rect.height - 1;
    const length = Math.max(1, Math.hypot(x, y));
    x /= length;
    y /= length;
    thumb.style.transform = 'translate(' + 72 * x + '%, ' + 72 * y + '%)';
    key(4, x < -.28); key(7, x > .28);
    key(26, y < -.28); key(22, y > .28);
  }
  window.addEventListener('pointerdown', e => {
    if (!active() || e.pointerType === 'mouse') return;
    const target = e.target.closest('#touch button, #stick, canvas');
    if (!target) return;
    e.preventDefault();
    target.setPointerCapture(e.pointerId);
    const {button, key: code} = target.dataset;
    if (target === stick) moveStick(e);
    else if (button) mouse(button, true);
    else if (code) key(code, true);
    else if (target.id === 'nextSpell') wasm().play_wheel(-1n);
    else if (target === canvas) {
      const x = BigInt(Math.floor(e.clientX * 10000 / innerWidth));
      const y = BigInt(Math.floor(e.clientY * 10000 / innerHeight));
      if (wasm().web_tap(x, y)) return;
    }
    pointers.set(e.pointerId, {target, x: e.clientX, y: e.clientY});
  });
  window.addEventListener('pointermove', e => {
    const p = pointers.get(e.pointerId);
    if (!p || !active()) return;
    if (p.target === stick) moveStick(e);
    if (p.target === canvas) {
      look((e.clientX - p.x) * 3, (e.clientY - p.y) * 3);
      p.x = e.clientX; p.y = e.clientY;
    }
  });
  function release(e) {
    const p = pointers.get(e.pointerId);
    pointers.delete(e.pointerId);
    if (!p || !active()) return;
    if (p.target === stick) {
      for (const n of [4, 7, 26, 22]) key(n, false);
      thumb.style.transform = '';
    }
    const {button, key: code} = p.target.dataset;
    if (button) mouse(button, false);
    if (code) key(code, false);
  }
  window.addEventListener('pointerup', release);
  window.addEventListener('pointercancel', release);
  window.addEventListener('blur', reset);
  document.addEventListener('visibilitychange', reset);
  return reset;
}

// Web Audio starts on the first user gesture. Keep a short queue of 24 kHz
// stereo buffers so the simulation never has to wait on an audio callback.
export function audio(playing, wasm) {
  let context, until = 0, muted = false, listener;
  const queued = new Set();
  function stop() {
    listener?.web_audio_enabled(0n);
    listener = undefined;
    for (const source of queued) source.stop();
    queued.clear();
    until = 0;
  }
  const volume = byId('volume');
  function activate() {
    if (muted || !window.AudioContext) return;
    try {
      context ??= new AudioContext({latencyHint: 'interactive'});
      if (context.state === 'suspended') context.resume().catch(() => {});
    } catch {muted = true;}
  }
  volume.onclick = () => {
    muted = !muted;
    if (muted) {stop(); context?.suspend().catch(() => {});}
    else activate();
    volume.querySelector('use').setAttribute('href', muted ? '#mute' : '#speaker');
    volume.title = muted ? 'Enable sound' : 'Mute sound';
    volume.setAttribute('aria-label', volume.title);
  };
  document.addEventListener('pointerdown', activate);
  document.addEventListener('keydown', activate);
  document.addEventListener('visibilitychange', () => {if (document.hidden) stop();});
  function pump() {
    const w = playing() && !muted && context?.state === 'running' && !document.hidden && wasm();
    if (!w) {if (listener) stop(); return;}
    if (w !== listener) {
      stop();
      listener = w;
      w.web_audio_enabled(1n);
    }
    until = Math.max(until, context.currentTime);
    const target = context.currentTime + 0.06;
    while (until < target) {
      const ptr = Number(w.web_sound());
      const samples = new Int16Array(w.memory.buffer, ptr, 1024);
      const buffer = context.createBuffer(2, 512, 24000);
      for (let channel = 0; channel < 2; channel++) {
        const data = buffer.getChannelData(channel);
        for (let i = 0; i < 512; i++) data[i] = samples[2 * i + channel] / 32768;
      }
      const source = context.createBufferSource();
      source.buffer = buffer;
      source.connect(context.destination);
      queued.add(source);
      source.onended = () => queued.delete(source);
      source.start(until);
      until += buffer.duration;
    }
  }
  setInterval(pump, 20);
}
