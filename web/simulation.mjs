// The same Wasm module runs on the authoritative host and in every browser.
// Never keep views across Wasm calls that could grow linear memory.
const decoder = new TextDecoder();
const encoder = new TextEncoder();
export const modes = ['Duel', 'Survival', 'Sandbox', 'Battle Royale', 'Zombie Escape',
  'Campaign', 'Nexus 5v5', 'Boss Hunt', 'Dungeon', 'Capture the Flag'];
export const builds = ['Ember', 'Tempest', 'Weaver'];
export const arenas = ['Courtyard', 'The Vault', 'The Ministry'];
export const validArena = (mode, arena) => Number.isInteger(mode) && !!modes[mode] &&
  (arena === 0 || ((arena === 1 || arena === 2) && (mode <= 3 || mode === 9)));
export const limit = mode => mode === 0 ? 2 : (mode === 6 || mode === 9) ? 10 : 8;

export class Game {
  constructor(module, device) {
    const syscall = (operation, ...args) => {
      const code = Number(operation);
      if (code === 231) throw Error(this.text(args[0]) || 'Game error');
      if (!device) throw Error('Unexpected game device request');
      return BigInt(device.call(code, ...args.map(Number)) ?? 1);
    };
    this.wasm = new WebAssembly.Instance(module, {flex: {syscall}}).exports;
    if (device) device.game = this;
    this.names = Number(this.wasm.web_init());
    this.frame = Number(this.wasm.web_frame());
    this.command = Number(this.wasm.web_command());
  }

  bytes(ptr, size) {
    return new Uint8Array(this.wasm.memory.buffer, Number(ptr), Number(size));
  }

  text(ptr) {
    if (!ptr) return '';
    const bytes = new Uint8Array(this.wasm.memory.buffer, Number(ptr));
    return decoder.decode(bytes.subarray(0, bytes.indexOf(0)));
  }

  start({mode, seed, players, arena = 0}, seat = -1) {
    if (!validArena(mode, arena) || players.length > limit(mode)) throw Error('Invalid game');
    this.bytes(this.names, 160).fill(0);
    let classes = 0;
    for (const [i, {name, build}] of players.entries()) {
      if (!/^[A-Z0-9]{1,8}$/.test(name) || !Number.isInteger(build) || !builds[build]) throw Error('Invalid roster');
      this.bytes(this.names + 16 * i, 8).set(encoder.encode(name));
      classes |= build << (2 * i);
    }
    return Number(this.wasm.web_start(BigInt(mode), BigInt(players.length), BigInt(seat), BigInt(seed), BigInt(classes), BigInt(arena)));
  }

  accept(seat, data) {
    if (data.byteLength !== 48 && data.byteLength !== 72) return false;
    this.bytes(this.command, data.byteLength).set(data);
    return Boolean(this.wasm.web_accept(BigInt(seat), BigInt(data.byteLength)));
  }

  step(mask) {
    return Number(this.wasm.web_step(BigInt(mask)));
  }

  snapshot(seat, checksum) {
    const n = this.wasm.snapshot_for(BigInt(seat), BigInt(checksum));
    return this.bytes(this.frame, n).slice();
  }

  receive(data, now) {
    if (data.byteLength > 1016 || data.byteLength < 128 || data.byteLength % 8) throw Error('Invalid game packet');
    this.bytes(this.frame, data.byteLength).set(new Uint8Array(data));
    return Number(this.wasm.web_receive(BigInt(data.byteLength), BigInt(Math.floor(now))));
  }

  input(now) {
    const n = this.wasm.web_controls(BigInt(Math.floor(now)));
    if (n) return this.bytes(this.command, n).slice();
  }
}
