// Exercise the packaged server over an actual HTTP/WebSocket connection.
import assert from 'node:assert/strict';
import {BlockList} from 'node:net';
import {lanConfig, serve} from '../target/web/server.mjs';
import {Game, limit, modes} from '../target/web/simulation.mjs';
import {copyAsset} from '../target/web/assets.mjs';
import resources from '../target/web/resources.mjs';

const service = await serve({port: 0});
const base = service.server.url.origin;
const clients = new Set();

class Client {
  messages = [];
  constructor() {
    this.ws = new WebSocket(base.replace('http:', 'ws:') + '/socket', {headers: {Origin: base}});
    this.ws.binaryType = 'arraybuffer';
    this.ws.onmessage = ({data}) => {
      const message = typeof data === 'string' ? JSON.parse(data) : data;
      if (message.type === 'error') this.close();
      this.messages.push(message);
      this.wake?.();
    };
    this.done = new Promise(resolve => {
      this.ws.onclose = () => {this.closed = true; this.wake?.(); resolve();};
    });
    this.open = new Promise((ok, fail) => {
      this.ws.onopen = ok;
      this.ws.onerror = () => fail(Error('Socket failed'));
    });
    clients.add(this);
  }
  async take(type) {
    for (;;) {
      if (!this.messages.length) {
        assert(!this.closed, 'Disconnected while waiting for ' + type);
        await new Promise((resolve, reject) => {
          const timer = setTimeout(() => reject(Error('Timeout waiting for ' + type)), 5000);
          this.wake = () => {clearTimeout(timer); this.wake = null; resolve();};
        });
        continue;
      }
      const m = this.messages.shift();
      if (m.type === 'room' && type !== 'room') continue;
      assert.equal(m.type || 'snapshot', type, m.message || 'Expected ' + type + ', got ' + m.type);
      return m;
    }
  }
  send(data) {this.ws.send(JSON.stringify(data));}
  async enter(msg, response = 'room') {
    await this.open;
    this.send(msg);
    return this.take(response);
  }
  close() {
    if (this.ws.readyState < WebSocket.CLOSING) this.ws.close();
    return this.done;
  }
}

async function start(peers, module, early = false, arena = 0) {
  for (const p of peers) p.send({type: 'ready'});
  if (early) {
    let latest;
    do {latest = await peers[0].take('room');}
    while (latest.players.length !== peers.length || !latest.players.every(p => p.ready));
    assert(latest.slots > peers.length);
    peers[0].send({type: 'start'});
  }
  const configs = await Promise.all(peers.map(p => p.take('start')));
  for (const [i, p] of peers.entries()) {
    const config = configs[i];
    assert.equal(config.seed, configs[0].seed);
    assert.equal(config.arena, arena);
    assert.equal(config.seat, i);
    assert.equal(config.players.length, peers.length);
    p.game ??= new Game(module);
    p.send({type: 'loaded', digest: p.game.start(config, i)});
  }
}

async function turns(peers, count) {
  const starts = peers.map(p => p.game.wasm.game_z(p.game.wasm.self()));
  for (let t = 0; t <= count; t++) {
    for (const [i, p] of peers.entries()) {
      const now = performance.now();
      const frame = await p.take('snapshot');
      assert.equal(p.game.receive(frame, now), 0);
      const w = p.game.wasm;
      assert.equal(Number(w.web_tick()), t);
      if (t === 0 || t === 20) w.play_key(26n, BigInt(!t));
      if (i === 0 && (t === 25 || t === 80)) w.play_mouse(1n, BigInt(t === 25));
      const data = p.game.input(now);
      if (data) p.ws.send(data);
    }
    const checksums = peers.map(p => p.game.wasm.checksum());
    assert.equal(new Set(checksums).size, 1, 'State diverged at tick ' + t);
  }
  for (const [i, p] of peers.entries()) {
    const w = p.game.wasm;
    assert.notEqual(w.game_z(w.self()), starts[i], 'Movement did not reach the host');
  }
}

async function forfeit(winner, leaver) {
  leaver.close();
  let result = 0;
  while (!result) result = winner.game.receive(await winner.take('snapshot'), performance.now());
  const end = await winner.take('end');
  assert.equal(result, end.result);
  assert.equal(result, 1);
  assert.equal(Number(winner.game.wasm.web_tick()), end.tick);
  assert.equal((await winner.take('room')).players.length, 1);
}

function checkModes(module) {
  const host = new Game(module);
  const viewer = new Game(module);
  for (const [mode, name] of modes.entries()) {
    for (const count of [1, limit(mode)]) checkMatch(name, mode, count);
    if (mode <= 3 || mode === 9) {
      for (const count of [1, limit(mode)]) checkMatch(name + ' in The Vault', mode, count, 1);
      for (const count of [1, limit(mode)]) checkMatch(name + ' in The Ministry', mode, count, 2);
    }
  }

  function checkMatch(name, mode, count, arena = 0) {
    const players = Array.from({length: count}, (_, i) => ({name: 'MAGE' + i, build: (i + 2) % 3}));
    const config = {mode, arena, players, seed: 235};
    let checksum = host.start(config);
    assert.equal(viewer.start(config, count - 1), checksum);
    assert.equal(viewer.wasm.player_build(BigInt(count - 1)), BigInt(players[count - 1].build));
    const soloDuel = mode === 0 && count === 1;
    const w = viewer.wasm;
    const opponentZ = soloDuel && w.game_z(w.actor(1n));
    for (let t = 0; t < (soloDuel ? 150 : 90); t++) {
      const packet = host.snapshot(count - 1, checksum);
      assert.equal(viewer.receive(packet, t * 17), 0);
      assert.equal(Number(viewer.wasm.checksum()), checksum);
      const control = viewer.input(t * 17);
      assert(host.accept(count - 1, control));
      assert(!host.accept(count - 1, control), 'Duplicate sequence accepted');
      checksum = host.step((1 << count) - 1);
    }
    if (soloDuel) assert.notEqual(w.game_z(w.actor(1n)), opponentZ, 'Solo opponent did not move');
    console.log(name, count === 1 ? 'solo' : count + ' seats', 'verified');
  }
}

function checkVault(module) {
  const host = new Game(module);
  const peers = [new Game(module), new Game(module)];
  const config = {mode: 0, arena: 1, seed: 235, players: [{name: 'WEST', build: 0}, {name: 'EAST', build: 0}]};
  const courtyard = host.start({...config, arena: 0});
  let digest = host.start(config);
  assert.notEqual(digest, courtyard);
  for (const [seat, game] of peers.entries()) assert.equal(game.start(config, seat), digest);
  for (let t = 0; t <= 315; t++) {
    for (const [seat, game] of peers.entries()) {
      const w = game.wasm;
      assert.equal(game.receive(host.snapshot(seat, digest), t * 17), 0);
      assert.equal(Number(w.checksum()), digest);
      if (t === 0 || t === 25) assert.equal(w.see(w.actor(0n), w.actor(1n)), 0n);
      if (t === 65) {
        assert.equal(w.see(w.actor(0n), w.actor(1n)), 1n);
        // All three simulations must agree on the sub-metre shape. A ray
        // fits at eye level, a wider shot and the same brick's corner stop.
        for (const world of [host.wasm, w]) {
          const eye = world.eye(world.actor(0n));
          assert(world.scenery_hit(0n, eye, 6600n, 0n, 0n, -3000n) > 1000000n);
          assert(world.scenery_hit(435n, 1120n, 6600n, 0n, 0n, -3000n) <= 1000000n);
          assert(world.scenery_radius(0n, eye, 6600n, 0n, 0n, -3000n, 405n) <= 1000000n);
        }
      }
      if (t === 150) assert.equal(w.actor_hp(1n), 65n);
      if (t === 315) assert(w.game_z(w.actor(0n)) < 4000n, 'Player blocked by a breached wall');
      if (t === seat * 35 || (!seat && t === 75)) {
        w.play_mouse(1n, 1n);
        w.play_mouse(1n, 0n);
      }
      if (!seat && (t === 110 || t === 188)) w.play_mouse(1n, BigInt(t === 110));
      if (!seat && t === 198) w.play_key(26n, 1n);
      assert(host.accept(seat, game.input(t * 17)));
    }
    digest = host.step(3);
  }
  digest = host.start(config);
  for (const [seat, game] of peers.entries()) assert.equal(game.start(config, seat), digest);
  // The host and the two independent clients must agree during the fall,
  // including the tick when the bridge ceases to be solid.
  for (let t = 0; t <= 480; t++) {
    for (const [seat, game] of peers.entries()) {
      const w = game.wasm;
      assert.equal(game.receive(host.snapshot(seat, digest), t * 17), 0);
      assert.equal(Number(w.checksum()), digest);
      const height = w.game_y(w.actor(0n));
      if (t === 100) assert(height > 0n && height < 4000n);
      if (t === 270) assert.equal(height, 4000n);
      if (t === 300 || t === 340 || t === 370) {
        assert.equal(height, 4000n);
        assert.equal(w.fracture_reserve_left(w.pillar(1n)), t === 300 ? 75n : t === 340 ? 50n : 25n);
        assert.equal(w.floor_danger(w.actor(0n)), 0n);
      }
      if (t === 400) {
        assert.equal(height, 4000n);
        assert.equal(w.floor_danger(w.actor(0n)), 1n);
        assert.equal(w.fracture_deadline(w.pillar(1n)), host.wasm.fracture_deadline(host.wasm.pillar(1n)));
      }
      if (t === 430) {
        assert(height > 0n && height < 4000n);
        assert(w.scenery_hit(-1050n, 4900n, 0n, 0n, -2000n, 0n) > 1000000n);
        assert(w.scenery_hit(0n, 4900n, 0n, 0n, -2000n, 0n) <= 1000000n);
      }
      if (t === 480) assert.equal(height, 0n);
      const stairs = seat ? 38 : 57, bridge = seat ? 140 : 200;
      if (t === 0 || t === stairs) w.play_key(7n, BigInt(t === 0));
      if (t === stairs || t === bridge) w.play_key(26n, BigInt(t === stairs));
      if (t === bridge || t === (seat ? 150 : 267)) w.play_key(4n, BigInt(t === bridge));
      if (seat && [276, 310, 344, 378].includes(t)) {
        w.play_mouse(1n, 1n);
        w.play_mouse(1n, 0n);
      }
      assert(host.accept(seat, game.input(t * 17)));
    }
    digest = host.step(3);
  }
  assert.equal(host.start({...config, arena: 0}), courtyard, 'Vault leaked into next match');
  console.log('Both seats matched the host through wall breaches, stairs, bridge collapse and landing.');
}

function checkFrost(module) {
  const host = new Game(module);
  const peers = [new Game(module), new Game(module)];
  const config = {mode: 0, seed: 235, players: [{name: 'ICE', build: 0}, {name: 'FIRE', build: 1}]};
  let digest = host.start(config);
  for (const [seat, game] of peers.entries()) assert.equal(game.start(config, seat), digest);
  for (let t = 0; t <= 246; t++) {
    for (const [seat, game] of peers.entries()) {
      const w = game.wasm;
      assert.equal(game.receive(host.snapshot(seat, digest), t * 17), 0);
      assert.equal(Number(w.checksum()), digest);
      if (!seat && [0, 22, 44, 90].includes(t)) {
        const key = t === 90 ? 30n : 33n;
        w.play_key(key, 1n);
        w.play_key(key, 0n);
        w.play_mouse(1n, 1n);
        w.play_mouse(1n, 0n);
      }
      if (seat && t === 80) w.play_key(26n, 1n);
      if (seat && t === 140) w.play_key(26n, 0n);
      if (!seat && t === 145) {
        w.play_look(0n, 143n);
        w.play_key(33n, 1n);
        w.play_key(33n, 0n);
        w.play_mouse(1n, 1n);
      }
      if (!seat && t === 218) w.play_mouse(1n, 0n);
      if (!seat && t === 236) {
        w.play_mouse(3n, 1n);
        w.play_mouse(3n, 0n);
      }
      if (t === 29) assert.equal(w.actor_frozen(1n), 0n);
      if (t === 30 || t === 100) {
        const air = host.wasm.room_checksum(2166136261n);
        assert.notEqual(air, 2166136261n);
        assert.equal(w.room_checksum(2166136261n), air);
      }
      if (t === 30 || t === 52) {
        assert.equal(w.chill(w.actor(1n)), t === 30 ? 360n : 720n);
        assert.equal(w.actor_frozen(1n), 0n);
      }
      if (t === 74) assert.equal(w.actor_frozen(1n), 120n);
      if (t === 100) {
        assert.equal(w.actor_frozen(1n), 94n);
        assert.equal(w.game_z(w.actor(1n)), -9000n);
      }
      if (t === 140) {
        assert.equal(w.chill(w.actor(1n)), 0n);
        assert.equal(w.actor_frozen(1n), 0n);
        assert.equal(w.actor_hp(1n), 65n);
        assert(w.game_z(w.actor(1n)) > -9000n);
      }
      if (t === 180 || t === 218 || t === 246) {
        const c = w.site(0n, 0n, 3n);
        assert.equal(w.ice_form(c), t === 246 ? 0n : 2n);
        if (t === 180) assert(w.piece_top(c) > 0n && w.piece_top(c) < 500n);
        if (t === 218) assert.equal(w.piece_top(c), 990n);
        if (t === 246) assert.equal(w.piece_blocks(c), 0n);
      }
      assert(host.accept(seat, game.input(t * 17)));
    }
    digest = host.step(3);
  }
  console.log('Both browser seats matched the host through Frost, fire, movement recovery, a growing ridge and Melt.');
}

// The server must reproduce the shatter even without a graphics device.
function checkShatter(module) {
  const host = new Game(module);
  const peers = [new Game(module), new Game(module)];
  const config = {mode: 0, seed: 235, players: [{name: 'FROST', build: 0}, {name: 'WARD', build: 1}]};
  let digest = host.start(config);
  for (const [seat, game] of peers.entries()) {
    game.wasm.init_impacts();
    assert.equal(game.start(config, seat), digest);
  }
  let first = null;
  let previous = null;
  for (let t = 0; t <= 125; t++) {
    let point;
    for (const [seat, game] of peers.entries()) {
      const w = game.wasm;
      assert.equal(game.receive(host.snapshot(seat, digest), t * 17), 0);
      assert.equal(Number(w.checksum()), digest);
      if (!seat && [0, 22, 44, 66].includes(t)) {
        w.play_key(33n, 1n);
        w.play_key(33n, 0n);
        w.play_mouse(1n, 1n);
        w.play_mouse(1n, 0n);
      }
      const q = w.actor(1n);
      if (t === 74) {
        assert.equal(w.actor_frozen(1n), 120n);
        assert.equal(w.actor_hp(1n), 100n);
      }
      if (t >= 96) {
        assert.equal(w.actor_hp(1n), 0n);
        assert.equal(w.fall_age(q), BigInt(t - 96));
        const c = w.reaction(q);
        if (w.fall_break(c)) {
          first ??= t;
          const part = w.impact_piece(c, 6n);
          const xyz = [w.game_x(part), w.game_y(part), w.game_z(part)];
          if (seat) assert.deepEqual(xyz, point);
          else point = xyz;
        }
      }
      assert(host.accept(seat, game.input(t * 17)));
    }
    if (t === 99) previous = point;
    if (t === 108) assert.notDeepEqual(point, previous);
    digest = host.step(3);
  }
  assert.equal(first, 98);
  console.log('Both browser seats matched the headless host on the fourth bolt and reproduced the flying ice.');
}

// Play three seats of a six-person CTF round. Only normal keys and mouse
// events cross the wire. The piece in flight comes entirely from the turn.
function checkCatch(module) {
  const host = new Game(module);
  const clients = [0, 1, 3].map(seat => [seat, new Game(module)]);
  const players = Array.from({length: 6}, (_, i) => ({name: 'SEAT' + i, build: 0}));
  const config = {mode: 9, seed: 235, players};
  let digest = host.start(config);
  for (const [seat, game] of clients) assert.equal(game.start(config, seat), digest);
  for (let t = 0; t <= 290; t++) {
    for (const [seat, game] of clients) {
      const w = game.wasm;
      assert.equal(game.receive(host.snapshot(seat, digest), t * 17), 0);
      assert.equal(Number(w.checksum()), digest);
      if (t === 0 || t === (seat === 3 ? 92 : 111)) {
        w.play_key(26n, BigInt(!t));
        w.play_key(225n, BigInt(!t));
      }
      if (!seat) {
        if ([120, 142, 164, 186].includes(t)) {
          w.play_key(33n, 1n);
          w.play_key(33n, 0n);
          w.play_mouse(1n, 1n);
          w.play_mouse(1n, 0n);
        }
        if (t === 209) {
          w.play_look(-37n, -85n);
          w.play_key(34n, 1n);
          w.play_key(34n, 0n);
          w.play_mouse(1n, 1n);
        }
        if (t === 223) w.play_look(127n, 21n);
        if (t === 251) {
          w.play_mouse(3n, 1n);
          w.play_mouse(3n, 0n);
          w.play_mouse(1n, 0n);
        }
      }
      if ([209, 240, 270, 290].includes(t)) {
        assert.equal(w.actor_hp(1n), 0n);
        const shard = w.impact_piece(w.reaction(w.actor(1n)), 6n);
        const z = w.game_z(shard);
        if (t === 209) assert(z < -3500n && w.game_y(shard) > 2000n);
        if (t === 240) assert(z > 0n && w.game_y(shard) > 1500n);
        if (t === 270) assert(z < -4400n);
        assert.equal(w.actor_hp(3n), t === 290 ? 90n : 100n);
      }
      assert(host.accept(seat, game.input(t * 17)));
    }
    digest = host.step(63);
  }
  console.log('The host and three clients matched on a midair catch, redirect and ice shard hit.');
}

// Replay a whole duel through the same command/snapshot interface as a browser.
function checkImpacts(module) {
  const host = new Game(module);
  const peers = [new Game(module), new Game(module)];
  const config = {mode: 0, seed: 235, players: [{name: 'RED', build: 0}, {name: 'BLUE', build: 1}]};
  let digest = host.start(config);
  for (const [seat, game] of peers.entries()) {
    game.wasm.init_impacts();
    assert.equal(game.start(config, seat), digest);
  }
  let falls = 0;
  for (let t = 0; t < 1400; t++) {
    for (const [seat, game] of peers.entries()) {
      const w = game.wasm;
      const end = game.receive(host.snapshot(seat, digest), t * 17);
      assert.equal(Number(w.checksum()), digest);
      const victim = w.actor(1n);
      if (!seat && w.fall_age(victim) === 0n) falls++;
      if (end) {
        const now = BigInt(t * 17000);
        const rig = w.fall_rig(victim);
        const start = w.game_z(rig);
        assert.equal(end, 1);
        assert.equal(w.web_finish(now), 1n);
        assert.equal(w.web_finish(now + 480000n), 1n);
        assert.notEqual(w.game_z(rig), start);
        assert.equal(w.web_finish(now + 1220000n), 0n);
        assert.equal(Number(w.checksum()), digest);
        assert.equal(Number(w.web_tick()), t);
        assert.equal(game.input(t * 17), undefined);
        w.web_reset();
        assert.equal(w.fall_age(victim), -1n);
        continue;
      }
      if (!seat && t % 42 === 0) {
        w.play_mouse(1n, 1n);
        w.play_mouse(1n, 0n);
      }
      assert(host.accept(seat, game.input(t * 17)));
    }
    if (host.wasm.web_result()) break;
    digest = host.step(3);
  }
  assert.equal(falls, 3);
  assert.equal(host.wasm.web_result(), 1n);
  console.log('Both clients presented the last knockout without extending or changing the match.');
}

function checkCtf(module) {
  const host = new Game(module);
  const peers = [new Game(module), new Game(module)];
  const config = {mode: 9, arena: 1, seed: 235, players: [{name: 'BLUE', build: 0}, {name: 'RED', build: 1}]};
  let digest = host.start(config);
  for (const [seat, game] of peers.entries()) assert.equal(game.start(config, seat), digest);
  // Move both players toward the centre / flag line and drop/toss once carrying isn't required to diverge.
  for (let t = 0; t <= 120; t++) {
    for (const [seat, game] of peers.entries()) {
      const w = game.wasm;
      assert.equal(game.receive(host.snapshot(seat, digest), t * 17), 0);
      assert.equal(Number(w.checksum()), digest);
      assert.equal(w.ctf_roster(), 6n);
      if (t === 0) w.play_key(26n, 1n);
      if (t === 60) {
        w.play_key(26n, 0n);
        w.play_key(10n, 1n);
      }
      if (t === 62) w.play_key(10n, 0n);
      assert(host.accept(seat, game.input(t * 17)));
    }
    digest = host.step(3);
  }
  console.log('Both browser seats matched the host in 3v3 Vault Capture the Flag.');
}

function checkMinistry(module) {
  const host = new Game(module);
  const peers = [new Game(module), new Game(module)];
  const config = {mode: 9, arena: 2, seed: 235, players: [{name: 'FLOO', build: 0}, {name: 'GOLD', build: 1}]};
  let digest = host.start(config);
  for (const [seat, game] of peers.entries()) assert.equal(game.start(config, seat), digest);
  for (let t = 0; t <= 120; t++) {
    for (const [seat, game] of peers.entries()) {
      const w = game.wasm;
      assert.equal(game.receive(host.snapshot(seat, digest), t * 17), 0);
      assert.equal(Number(w.checksum()), digest);
      assert.equal(w.ctf_base_z(1n), 42000n);
      assert.equal(w.ctf_base_z(2n), -42000n);
      if (t === 0) w.play_key(26n, 1n);
      if (t === 60) {
        w.play_key(26n, 0n);
        w.play_key(10n, 1n);
      }
      if (t === 62) w.play_key(10n, 0n);
      assert(host.accept(seat, game.input(t * 17)));
    }
    digest = host.step(3);
  }
  console.log('Both browser seats matched the host in 3v3 Ministry Capture the Flag.');
}

async function checkNetworkBoundary() {
  assert.throws(() => lanConfig('no-such-interface'), /private LAN/);
  const subnet = new BlockList();
  subnet.addSubnet('192.168.10.0', 24);
  const restricted = await serve({port: 0, subnet});
  try {
    const url = restricted.server.url;
    const headers = {'X-Forwarded-For': '192.168.10.5', Origin: url.origin};
    // Connections are actually from 127.0.0.1. Forwarded addresses cannot
    // grant access to either a private asset or a room.
    for (const path of ['/', '/game.wasm', '/orkki.mesh?raw=1', '/socket']) {
      assert.equal((await fetch(new URL(path, url), {headers})).status, 403);
    }
    subnet.addAddress('127.0.0.1');
    const page = await fetch(url);
    assert.equal(page.status, 200);
    assert.match(await page.text(), /Create Server/);
    const cached = await fetch(url, {headers: {'If-None-Match': page.headers.get('etag')}});
    assert.equal(cached.status, 304);
    assert.equal((await fetch(url, {headers: {Host: 'other.invalid'}})).status, 403);
  } finally {
    await restricted.stop();
  }
  console.log('Private network, host check and asset cache verified.');
}

async function checkAssets() {
  for (const [name, info] of Object.entries(resources)) {
    const url = base + '/' + name;
    const packed = await fetch(url, {headers: {'Accept-Encoding': 'gzip'}});
    const bytes = new Uint8Array(await packed.arrayBuffer());
    assert.equal(bytes.length, info.size);
    const raw = await fetch(url + '?raw=1', {headers: {'Accept-Encoding': 'gzip'}});
    assert.equal(raw.status, 200);
    assert.equal(raw.headers.get('content-encoding'), null);
    assert.equal(raw.headers.get('cache-control'), 'no-store');
    assert.deepEqual(new Uint8Array(await raw.arrayBuffer()), bytes);
    if (name === 'orkki.mesh') {
      const target = new Uint8Array(bytes.length);
      target.set = () => {}; // Simulate a failed bulk transfer into Wasm.
      copyAsset(name, bytes, target);
      assert.deepEqual(target.buffer, bytes.buffer);
    }
  }
  console.log('Packed assets, raw downloads and model copies verified.');
}

try {
  await checkNetworkBoundary();
  await checkAssets();
  assert.equal((await fetch(base + '/server.mjs')).status, 404);
  assert.equal((await fetch(base + '/rooms.mjs')).status, 404);
  assert.equal((await fetch(base + '/socket', {headers: {Origin: 'https://other.invalid'}})).status, 403);
  const wasm = await fetch(base + '/game.wasm');
  assert.equal(wasm.headers.get('content-type'), 'application/wasm');
  const module = await WebAssembly.compileStreaming(wasm);
  checkModes(module);
  checkVault(module);
  checkCtf(module);
  checkMinistry(module);
  checkFrost(module);
  checkShatter(module);
  checkCatch(module);
  checkImpacts(module);

  const host = new Client(), guest = new Client();
  const first = await host.enter({type: 'create', mode: 0, slots: 2, name: 'Birch', build: 1});
  assert.equal(first.seat, 0);
  assert.equal(first.arena, 0);
  assert.match(first.id, /^[A-Za-z0-9_-]{22}$/);
  assert.equal(await (await fetch(base + '/r/' + first.id)).text(), await (await fetch(base + '/')).text());
  const join = {type: 'join', id: first.id};
  const second = await guest.enter({...join, name: 'birch'});
  assert.equal(second.seat, 1);
  assert.equal(second.players[0].name, 'BIRCH');
  assert.notEqual(second.players[1].name, 'BIRCH');
  assert.match((await new Client().enter(join, 'error')).message, /full/);
  assert.match((await new Client().enter({type: 'join', id: 'expired'}, 'error')).message, /expired/);
  assert.match((await new Client().enter({type: 'create', mode: 0, slots: 0}, 'error')).message, /settings/);
  assert.match((await new Client().enter({type: 'create', mode: 0, slots: 3}, 'error')).message, /settings/);
  const group = [new Client(), new Client()];
  for (const [mode, arena] of [[4, 1], [8, 1], [4, 2], [8, 2], [0, 3], [1, '1'], [2, -1]]) {
    assert.match((await new Client().enter({type: 'create', mode, arena, slots: 2}, 'error')).message, /settings/);
  }
  const larger = await group[0].enter({type: 'create', mode: 2, arena: 1, slots: 4});
  assert.notEqual(larger.id, first.id);
  assert.equal(larger.arena, 1);
  assert.equal((await group[1].enter({type: 'join', id: larger.id, arena: 0})).arena, 1);
  const solo = new Client();
  const single = await solo.enter({type: 'create', mode: 0, slots: 1, build: 2});
  assert.match((await new Client().enter({type: 'join', id: single.id}, 'error')).message, /full/);
  await Promise.all([start([host, guest], module), start(group, module, true, 1), start([solo], module)]);
  const w = solo.game.wasm;
  assert.equal(w.player_build(0n), 2n);
  assert(w.living(w.actor(1n)), 'Missing solo opponent');
  assert.match((await new Client().enter(join, 'error')).message, /progress/);
  await Promise.all([turns([host, guest], 240), turns(group, 120), turns([solo], 150)]);
  await solo.close();
  group.forEach(p => p.close());
  await forfeit(host, guest);

  const replacement = new Client();
  assert.equal((await replacement.enter(join)).seat, 1);
  await start([host, replacement], module);
  await turns([host, replacement], 60);
  await forfeit(host, replacement);
  await start([host], module, true);
  await turns([host], 60);
  assert.equal(host.game.wasm.player_build(0n), 1n);
  console.log('Solo, invite, room isolation, early start, two-way input, checksums, disconnect and rematch passed.');
} finally {
  await Promise.all([...clients].map(client => client.close()));
  await service.stop();
}
