import {modes, builds, limit, arenas, validArena} from './simulation.mjs';
import {loadGame} from './graphics.mjs';
import {controls, audio} from './input.mjs';

const $ = id => document.getElementById(id);
const world = $('world');
const inviteId = location.pathname.split('/')[2];
const descriptions = ['First to three rounds wins.', 'Fight endless waves together.', 'Build, destroy and experiment.',
  'Last wizard standing wins.', 'Capture the runes and escape.', 'Survive three encounters together.',
  'Two teams. One lane. Destroy the enemy core.', 'Hunt the Hollow King.', 'Explore the depths together.',
  'Steal the enemy flag and bring it home. First to three captures wins.'];
const spells = ['Frost, Gravity, Pulse and Katana', 'Flight, Veil, Arc and Katana', 'Lasso, Gravity, Replay and Methuselah'];
let game, device, socket, room, phase = 'home', ready = false, announcement = '';
let settings = {};
try {settings = JSON.parse(localStorage.getItem('wizard') || '{}') || {};} catch {}
const playing = () => phase === 'playing';
const inArena = () => playing() || phase === 'finishing';
const micros = () => BigInt(Math.floor(performance.now() * 1000));
const selectedArena = () => $('arena').hidden ? 0 : ($('ministry').checked ? 2 : Number($('vault').checked));
const resetInput = controls(world, playing, () => game?.wasm);
audio(inArena, () => game?.wasm);

function show(next) {
  phase = document.body.dataset.phase = next;
  $('create').hidden = phase !== 'home';
  $('connecting').hidden = phase !== 'connecting';
  $('lobby').hidden = !['waiting', 'syncing', 'ended'].includes(phase);
  $('failure').hidden = phase !== 'failed';
  $('gameUI').hidden = !playing();
  if (playing()) {
    $('aimHint').hidden = false;
    world.focus({preventScroll: true});
  } else {
    if (document.pointerLockElement) document.exitPointerLock();
    $('guide').close();
    resetInput();
  }
}

function fail(message) {
  if (phase === 'failed') return;
  $('loading').hidden = true;
  $('problem').textContent = message;
  show('failed');
  socket?.close();
}

function setup() {
  modes.forEach((mode, i) => $('mode').add(new Option(mode, i)));
  builds.forEach((build, i) => $('build').add(new Option(build, i)));
  const slots = $('slots');
  const params = new URLSearchParams(location.search);
  if (params.get('mode') === 'ctf') $('mode').value = '9';
  const arenaParam = params.get('arena');
  $('vault').checked = arenaParam === 'vault';
  $('ministry').checked = arenaParam === 'ministry';
  if (!$('vault').checked && !$('ministry').checked) $('courtyard').checked = true;
  $('arena').onchange = () => {
    const a = selectedArena();
    $('description').textContent = a === 2 ? '95×95 m emerald atrium, 18 Floo fireplaces, 8 stairs, 2 Sky-Overpasses & 16 breakable pillars.' :
      a === 1 ? 'Climb the stairs. Blast through walls and bridge supports.' : descriptions[Number($('mode').value)];
    lastWasMenu = false;
  };
  slots.onchange = () => {
    const solo = slots.value === '1';
    $('createServer').querySelector('span').textContent = solo ? 'Play solo' : 'Create Server';
    $('createHint').textContent = !solo ? 'Start solo or share a link with friends.' :
      $('mode').value === '0' ? 'You’ll duel a bot.' :
      $('mode').value === '9' ? 'You’ll play 3v3 with bots.' : 'Play on your own as soon as the arena loads.';
  };
  $('mode').onchange = () => {
    const id = Number($('mode').value);
    const capacity = Math.min(Number(slots.value) || 2, limit(id));
    slots.replaceChildren();
    for (let n = 1; n <= limit(id); n++) slots.add(new Option(n, n));
    slots.value = capacity;
    slots.onchange();
    $('arena').hidden = !validArena(id, 1);
    $('arena').onchange();
  };
  $('mode').onchange();
  $('build').onchange = () => {$('spells').textContent = spells[Number($('build').value)];};
  $('settings').onclick = () => {
    $('name').value = settings.name || '';
    $('build').value = settings.build ?? 0;
    $('build').onchange();
    $('player').showModal();
  };
  $('preferences').onsubmit = event => {
    event.preventDefault();
    settings = {name: $('name').value.toUpperCase(), build: Number($('build').value)};
    try {localStorage.setItem('wizard', JSON.stringify(settings));} catch {}
    $('player').close();
  };
  $('create').onsubmit = event => {
    event.preventDefault();
    if (phase === 'home') openRoom();
  };
  for (const close of document.querySelectorAll('.close')) {
    close.addEventListener('click', () => close.closest('dialog').close());
  }
  for (const leave of document.querySelectorAll('.leave')) {
    leave.onclick = () => {
      socket?.close();
      location.replace('/');
    };
  }
  $('retry').onclick = () => location.reload();
  $('again').onclick = () => {
    announcement = '';
    show('waiting');
    ready = false;
    renderRoom();
    sendReady();
  };
  $('early').onclick = () => send({type: 'start'});
  $('fullscreen').hidden = !document.fullscreenEnabled;
  $('fullscreen').onclick = async () => {
    if (document.fullscreenElement) await document.exitFullscreen();
    else await document.documentElement.requestFullscreen();
  };
  $('invite').onclick = () => $('invite').select();
  $('copyLink').onclick = copyInvite;
  window.addEventListener('pagehide', () => socket?.close());
  window.addEventListener('pageshow', event => {if (event.persisted) location.reload();});
  world.addEventListener('webglcontextlost', () => fail('The graphics device was disconnected. Reload to reconnect.'));
}

let copyTimer;
async function copyInvite() {
  const box = $('invite');
  let copied = false;
  try {
    await navigator.clipboard.writeText(box.value);
    copied = true;
  } catch {
    // The async clipboard API is unavailable on many HTTP LAN addresses.
    box.focus();
    box.select();
    try {copied = document.execCommand('copy');} catch {}
  }
  if (copied) {
    $('copyLink').querySelector('span').textContent = 'Copied!';
    clearTimeout(copyTimer);
    copyTimer = setTimeout(() => {$('copyLink').querySelector('span').textContent = 'Copy Link';}, 2000);
  } else {
    $('copyNote').textContent = 'Select and copy the link above to share it.';
  }
}

function renderRoom() {
  const {players, slots, mode, seat, arena} = room;
  const ended = phase === 'ended';
  const syncing = phase === 'syncing';
  const alone = players.length === 1;
  const full = players.length === slots;
  const remaining = slots - players.length;
  const rematch = players.some(p => p.finished);
  const allReady = players.every(p => p.ready);
  $('roomTitle').textContent = modes[mode] + (arena ? ' · ' + arenas[arena] : '') +
    ' · ' + (slots === 1 ? 'Solo' : players.length + ' of ' + slots + ' players');
  $('status').textContent = ended ? announcement : full || syncing ? 'Preparing the arena' :
    (slots === 2 ? 'Invite a friend' : 'Invite your party');
  $('roomHint').textContent = ended ? (slots === 1 ? 'Ready for another solo match?' : 'Play again with the same invite link.') :
    syncing || (full && allReady) ? 'Starting match…' :
    rematch ? 'Waiting for the others to play again…' :
    !allReady ? 'Loading the arena…' :
    mode === 0 ? 'Wait for a friend or start solo against a bot.' :
    seat === 0 ? 'Start now or wait for more players.' : 'The host can start early. Full rooms start automatically.';
  $('again').hidden = !ended;
  $('early').textContent = alone ? 'Start solo' : 'Start match';
  $('early').hidden = phase !== 'waiting' || seat !== 0 || full;
  $('early').disabled = !allReady;
  $('inviteBox').hidden = full || syncing;
  $('players').replaceChildren();
  for (const [i, player] of players.entries()) {
    const li = document.createElement('li');
    li.dataset.build = player.build;
    li.textContent = player.name;
    if (i === seat) {
      const me = document.createElement('em');
      me.textContent = 'You';
      li.append(me);
    }
    const info = document.createElement('small');
    info.textContent = player.ready ? (ended ? 'Ready for rematch' : builds[player.build]) :
      player.finished ? 'Match finished' : 'Loading…';
    li.append(info);
    $('players').append(li);
  }
  if (remaining && !syncing) {
    const li = document.createElement('li');
    li.className = 'vacant';
    li.textContent = remaining === 1 ? '1 open seat' : remaining + ' open seats';
    $('players').append(li);
  }
}

function send(message) {
  if (socket?.readyState === WebSocket.OPEN) socket.send(JSON.stringify(message));
}

function sendReady() {
  if (!ready && game && room && phase === 'waiting') {
    ready = true;
    send({type: 'ready'});
  }
}

function showResult() {
  game.wasm.web_reset();
  show('ended');
  renderRoom();
}

function message(data) {
  if (phase === 'failed') return;
  if (typeof data !== 'string') {
    const now = performance.now();
    const result = game.receive(data, now);
    if (!playing()) show('playing');
    if (!result) {
      const input = game.input(now);
      if (input && socket.readyState === WebSocket.OPEN) socket.send(input);
    }
    return;
  }
  const msg = JSON.parse(data);
  if (msg.type === 'error') return fail(msg.message);
  if (msg.type === 'room') {
    if (!room && msg.slots > 1) {
      const path = '/r/' + msg.id;
      history.replaceState(null, '', path);
      $('invite').value = location.href;
      if (['localhost', '127.0.0.1', '[::1]'].includes(location.hostname)) {
        $('copyNote').textContent = 'This address only works on this computer.';
      }
    }
    if (room?.arena !== msg.arena) lastWasMenu = false;
    room = msg;
    if (phase === 'finishing') return;
    if (phase === 'syncing') game.wasm.web_reset();
    if (phase !== 'ended') show('waiting');
    renderRoom();
    sendReady();
  } else if (msg.type === 'start') {
    show('syncing');
    renderRoom();
    const digest = game.start(msg, msg.seat);
    send({type: 'loaded', digest});
  } else if (msg.type === 'end') {
    const title = game.text(game.wasm.outcome_title());
    announcement = title[0] + title.slice(1).toLowerCase();
    if (game.wasm.web_finish(micros())) show('finishing');
    else showResult();
  }
}

function openRoom() {
  $('connectingText').textContent = inviteId ? 'Joining room…' : 'Creating server…';
  show('connecting');
  const url = new URL('/socket', location.origin);
  url.protocol = location.protocol === 'https:' ? 'wss:' : 'ws:';
  socket = new WebSocket(url);
  socket.binaryType = 'arraybuffer';
  socket.onopen = () => {
    if (inviteId) send({type: 'join', id: inviteId, name: settings.name, build: settings.build});
    else send({type: 'create', mode: Number($('mode').value), arena: selectedArena(), slots: Number($('slots').value),
      name: settings.name, build: settings.build});
  };
  socket.onmessage = event => {
    try {message(event.data);}
    catch (error) {
      console.error(error);
      fail('The match went out of sync. Reload to reconnect.');
    }
  };
  socket.onclose = () => fail('Lost connection to the server. Check your connection and try again.');
  socket.onerror = () => fail('Could not reach the server. Check your connection and try again.');
}

let lastFrame = 0, lastWasMenu = false;
function draw(now) {
  if (phase === 'failed') return;
  if (phase === 'finishing' && !game.wasm.web_finish(micros())) showResult();
  const play = inArena();
  // Software rasterizers can take much longer than one animation frame.
  // Leave the lobby scene still there and never enqueue a backlog of draws.
  const interval = play ? (device.software ? 50 : 0) : 1000 / 30;
  if (now - lastFrame >= interval && phase !== 'syncing') {
    lastFrame = now;
    const rect = world.getBoundingClientRect();
    const maxPixels = device.software && play ? 640 * 360 : 1920 * 1080;
    const scale = Math.min(devicePixelRatio, Math.sqrt(maxPixels / (rect.width * rect.height)));
    const width = Math.max(64, Math.round(rect.width * scale));
    const height = Math.max(64, Math.round(rect.height * scale));
    const resized = world.width !== width || world.height !== height;
    if ((device.software && lastWasMenu && !play && !resized) || !device.frameReady()) {
      requestAnimationFrame(draw);
      return;
    }
    if (resized) {
      world.width = width;
      world.height = height;
    }
    try {
      const time = micros();
      if (play) game.wasm.web_draw(BigInt(width), BigInt(height), time);
      else game.wasm.web_menu(BigInt(width), BigInt(height), time, BigInt(room?.arena ?? selectedArena()));
      lastWasMenu = !play;
      device.submitted();
      document.body.classList.add('loaded');
    } catch (error) {
      console.error(error);
      return fail('Could not draw the arena. Reload to try again.');
    }
  }
  requestAnimationFrame(draw);
}

setup();
if (inviteId) openRoom();
loadGame(world, fraction => {$('loading').querySelector('progress').value = fraction;})
  .then(result => {
    ({game, device} = result);
    $('loading').hidden = true;
    sendReady();
    requestAnimationFrame(draw);
  })
  .catch(error => {
    console.error(error);
    fail(error.message);
  });
