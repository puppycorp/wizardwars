import resources from './resources.mjs';

// Match the build's zlib.crc32 on decoded bytes, including over plain LAN HTTP.
const table = Uint32Array.from({length: 256}, (_, n) => {
  for (let bit = 0; bit < 8; bit++) n = (n >>> 1) ^ ((n & 1) ? 0xedb88320 : 0);
  return n;
});

function crc32(bytes) {
  let crc = -1;
  for (let i = 0; i < bytes.length; i++) crc = (crc >>> 8) ^ table[(crc ^ bytes[i]) & 255];
  return (~crc) >>> 0;
}

// Check the actual Wasm view before the renderer reads model counts and poses.
// Retry a bad bulk copy locally without downloading the model a third time.
export function copyAsset(name, source, target) {
  const {size, crc} = resources[name];
  if (source.length !== size || target.length !== size) throw Error('Invalid game buffer for ' + name);
  target.set(source);
  if (crc32(target) === crc) return;
  for (let i = 0; i < size; i++) target[i] = source[i];
  if (crc32(target) !== crc) throw Error('Could not copy ' + name + ' into game memory. Reload to try again.');
}

async function download(name, {size, crc}) {
  const url = '/' + name + '?v=' + crc.toString(16);
  for (const raw of [false, true]) {
    try {
      const response = raw ? await fetch(url + '&raw=1', {cache: 'no-store'}) : await fetch(url);
      if (response.status !== 200) throw Error('HTTP ' + response.status);
      const bytes = new Uint8Array(await response.arrayBuffer());
      if (bytes.length !== size) throw Error('Received ' + bytes.length + ' of ' + size + ' bytes');
      if (crc32(bytes) !== crc) throw Error('Checksum mismatch');
      return bytes;
    } catch (error) {
      if (raw) throw Error('Could not load ' + name + ' after two attempts. Check your connection and try again.', {cause: error});
    }
  }
}

export async function loadAssets(progress) {
  const entries = Object.entries(resources);
  let count = 0;
  return new Map(await Promise.all(entries.map(async ([name, info]) => {
    const bytes = await download(name, info);
    let value = bytes;
    if (name === 'game.wasm') value = await WebAssembly.compile(bytes);
    if (name === 'shaders.json') value = JSON.parse(new TextDecoder().decode(bytes));
    progress(++count / entries.length);
    return [name, value];
  })));
}
