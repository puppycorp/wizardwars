import {randomBytes} from 'node:crypto';
import {Game, builds, limit, validArena} from './simulation.mjs';

const names = ['ASH', 'RIME', 'IVY', 'FLINT', 'GLOW', 'DUSK', 'NOVA', 'OAK', 'FABLE', 'LUNA'];
const json = (ws, data) => ws.sendText(JSON.stringify(data));
const connected = room => room.members.filter(Boolean);
const allReady = room => room.members.every(p => p.data.ready);
const randomSeed = () => randomBytes(4).readUInt32LE();
const tickMs = 1000 / 60;

function roster(room) {
  return room.members.map(({data: {name, build, ready, finished}}) => ({name, build, ready, finished}));
}

function announce(room) {
  const players = roster(room);
  room.members.forEach((ws, seat) => {
    json(ws, {type: 'room', id: room.id, mode: room.mode, arena: room.arena, slots: room.slots, players, seat});
  });
}

// Waiting rooms are just invitations. Only allocate a world once all clients
// have finished loading, and keep the seat -> socket mapping fixed until end.
export function createRooms(module, {maxRooms = 64, maxGames = 8} = {}) {
  const rooms = new Map();
  const sockets = new Set();
  const active = new Set();

  function reject(ws, message) {
    // Let the page receive the reason and close cleanly. Release its seat
    // immediately and bound the lifetime of a client that ignores errors.
    if (ws.data.rejected) return;
    ws.data.rejected = true;
    leaveRoom(ws);
    json(ws, {type: 'error', message});
    ws.data.timeout = setTimeout(() => ws.close(1008, message), 3000);
  }

  function reset(room) {
    active.delete(room);
    room.game = null;
    room.members = connected(room);
    room.phase = 'waiting';
    room.changed = performance.now();
    for (const ws of room.members) ws.data.loaded = false;
  }

  function cancel(room, message) {
    reset(room);
    rooms.delete(room.id);
    for (const ws of room.members) reject(ws, message);
  }

  function start(room) {
    if (active.size >= maxGames) return cancel(room, 'All arenas are busy. Try again shortly.');
    const config = {mode: room.mode, arena: room.arena, seed: randomSeed(), players: roster(room)};
    room.phase = 'loading';
    room.changed = performance.now();
    active.add(room);
    room.game = new Game(module);
    room.digest = room.game.start(config);
    room.members.forEach((ws, seat) => json(ws, {type: 'start', seat, ...config}));
  }

  function publish(room) {
    room.members.forEach((ws, seat) => {
      if (!ws) return;
      const snapshot = room.game.snapshot(seat, room.digest);
      if (ws.sendBinary(snapshot) === 0 || ws.getBufferedAmount() > 128 * 1024) reject(ws, 'Slow connection.');
    });
  }

  function join(ws, msg) {
    const {type, id, mode, arena = 0, slots, name = '', build} = msg;
    if (type !== 'create' && type !== 'join') return reject(ws, 'Open a room first.');
    if (typeof name !== 'string' || !/^[A-Za-z0-9]{0,8}$/.test(name) ||
        (build !== undefined && (!Number.isInteger(build) || !builds[build]))) {
      return reject(ws, 'Use up to eight letters or numbers for your name.');
    }
    let room;
    if (type === 'create') {
      if (!validArena(mode, arena) || !Number.isInteger(slots) || slots < 1 || slots > limit(mode)) {
        return reject(ws, 'Invalid match settings.');
      }
      if (rooms.size >= maxRooms) return reject(ws, 'All rooms are occupied. Try again shortly.');
      room = {id: randomBytes(16).toString('base64url'), mode, arena, slots, phase: 'waiting', members: []};
      rooms.set(room.id, room);
    } else {
      room = rooms.get(id);
      if (!room) return reject(ws, 'This invite has expired. Ask the host for a new link.');
      if (room.phase !== 'waiting') return reject(ws, 'This match is already in progress.');
      if (room.members.length >= room.slots) return reject(ws, 'This room is full.');
    }
    const used = new Set(room.members.map(p => p.data.name));
    const label = name.toUpperCase();
    ws.data.name = label && !used.has(label) ? label : names.find(n => !used.has(n));
    ws.data.build = build ?? room.members.length % builds.length;
    ws.data.room = room;
    ws.data.ready = false;
    room.changed = performance.now();
    room.members.push(ws);
    announce(room);
  }

  function message(ws, data) {
    const peer = ws.data;
    if (peer.rejected) return;
    const {room} = peer;
    const now = performance.now();
    if (now - peer.since > 1000) {peer.since = now; peer.messages = 0;}
    if (++peer.messages > 180) return reject(ws, 'Too many messages.');
    if (typeof data !== 'string') {
      // A final control can cross the end-of-match notification in transit.
      if (room?.phase === 'waiting' && peer.finished) return;
      if (room?.phase !== 'live' || !room.game.accept(room.members.indexOf(ws), data)) {
        return reject(ws, 'Invalid player input.');
      }
      peer.lastInput = now;
      return;
    }
    let msg;
    try {msg = JSON.parse(data);} catch {}
    if (!msg || typeof msg !== 'object') return reject(ws, 'Invalid message.');
    if (!room) return join(ws, msg);
    if (room.phase === 'waiting' && msg.type === 'ready' && !peer.ready) {
      peer.ready = true;
      peer.finished = false;
      room.changed = now;
      announce(room);
      if (room.members.length === room.slots && allReady(room)) start(room);
      return;
    }
    if (msg.type === 'start' && room.members[0] === ws) {
      // The room may have filled between rendering the button and clicking.
      // Start with the current roster. Keep the room capacity for rematches.
      if (room.phase === 'waiting' && allReady(room)) start(room);
      return;
    }
    if (msg.type === 'loaded') {
      // A peer may leave during synchronization, returning us to the lobby.
      if (room.phase === 'waiting') return;
      if (room.phase !== 'loading' || peer.loaded || msg.digest !== room.digest) {
        return reject(ws, 'Game versions differ. Reload the page.');
      }
      peer.loaded = true;
      if (room.members.every(p => p.data.loaded)) {
        room.phase = 'live';
        room.next = now + tickMs;
        for (const member of room.members) member.data.lastInput = now;
        publish(room);
      }
      return;
    }
    reject(ws, 'Unexpected room message.');
  }

  function leaveRoom(ws) {
    const {room} = ws.data;
    ws.data.room = null;
    if (!room || !rooms.has(room.id)) return;
    const seat = room.members.indexOf(ws);
    if (seat < 0) return;
    room.members[seat] = null;
    // A departed player's next authoritative turn triggers the normal game
    // rule (duel forfeit, bot takeover or removal).
    if (room.phase === 'live' && room.members.some(Boolean)) return;
    reset(room);
    announce(room);
  }

  function step(room, now) {
    let budget = 5;
    while (now >= room.next && budget-- > 0) {
      const mask = room.members.reduce((bits, ws, seat) => ws ? bits | (1 << seat) : bits, 0);
      room.digest = room.game.step(mask);
      publish(room);
      if (!room.game) return;
      const result = Number(room.game.wasm.web_result());
      if (result) {
        const tick = Number(room.game.wasm.web_tick());
        reset(room);
        for (const member of room.members) {
          member.data.ready = false;
          member.data.finished = true;
          json(member, {type: 'end', result, tick});
        }
        announce(room);
        return;
      }
      room.next += tickMs;
    }
    if (room.next < now) room.next = now + tickMs;
  }

  function advance(now) {
    for (const room of active) {
      if (room.phase !== 'live') continue;
      try {step(room, now);}
      catch (error) {
        console.error('Match stopped', error);
        cancel(room, 'The match could not continue. Create a new room.');
      }
    }
  }

  function expire(now) {
    for (const ws of sockets) {
      const {room, since, loaded, lastInput} = ws.data;
      if (!room && now - since > 10000) ws.close(1008, 'Join timeout');
      else if (room?.phase === 'loading' && !loaded && now - room.changed > 20000) reject(ws, 'Loading timed out.');
      else if (room?.phase === 'live' && now - lastInput > 30000) ws.close(1008, 'Input timeout');
    }
    for (const room of rooms.values()) {
      if (room.phase !== 'waiting') continue;
      if (now - room.changed > (room.members.length ? 1800000 : 60000)) cancel(room, 'This room has expired.');
    }
  }

  return {
    advance, expire,
    full: () => sockets.size >= maxRooms * 10,
    websocket: {
      maxPayloadLength: 1024, backpressureLimit: 256 * 1024, closeOnBackpressureLimit: true,
      idleTimeout: 45, sendPings: true,
      open(ws) {
        sockets.add(ws);
        ws.data.since = performance.now();
        ws.data.messages = 0;
      },
      message(ws, data) {
        try {message(ws, data);}
        catch (error) {
          console.error('Room error', error);
          if (ws.data.room) cancel(ws.data.room, 'The room could not start.');
          else reject(ws, 'Could not join this room.');
        }
      },
      close(ws) {
        clearTimeout(ws.data.timeout);
        sockets.delete(ws);
        leaveRoom(ws);
      },
    },
  };
}
