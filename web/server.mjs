// Run the built directory with Bun. A single origin serves the page, assets
// and WebSocket endpoint, including when fronted by an HTTPS reverse proxy.
import {join} from 'node:path';
import {BlockList} from 'node:net';
import {networkInterfaces} from 'node:os';
import {createRooms} from './rooms.mjs';

const types = {
  html: 'text/html; charset=utf-8', mjs: 'text/javascript; charset=utf-8',
  css: 'text/css; charset=utf-8', json: 'application/json', wasm: 'application/wasm',
  webp: 'image/webp', svg: 'image/svg+xml', woff2: 'font/woff2',
};
const baseHeaders = {
  'X-Content-Type-Options': 'nosniff',
  'Referrer-Policy': 'no-referrer',
  'Content-Security-Policy': "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; connect-src 'self' ws: wss:; object-src 'none'; frame-ancestors 'none'; base-uri 'none'",
};

// In LAN mode both the listening address and the peer filter come from
// the same private IPv4 interface. Never accept a forwarded client address.
export function lanConfig(name) {
  if (!name) {
    const route = Bun.spawnSync(['ip', '-j', '-4', 'route', 'show', 'default']);
    if (route.success) name = JSON.parse(route.stdout.toString())[0]?.dev;
  }
  const link = networkInterfaces()[name]?.find(a => a.family === 'IPv4' && !a.internal &&
    /^(10\.|172\.(1[6-9]|2[0-9]|3[01])\.|192\.168\.)/.test(a.address));
  if (!link?.cidr) throw Error('Choose a private LAN interface with --lan INTERFACE');
  const subnet = new BlockList();
  const bits = Number(link.cidr.split('/')[1]);
  if (bits < 8) throw Error('Invalid LAN subnet');
  subnet.addSubnet(link.address, bits);
  return {hostname: link.address, subnet};
}

export async function serve({directory = import.meta.dir, hostname = '127.0.0.1', port = 42421,
                              publicOrigin, subnet, ...limits} = {}) {
  const origin = publicOrigin && new URL(publicOrigin).origin;
  const manifest = await Bun.file(join(directory, 'files.json')).json();
  const files = new Map(Object.entries(manifest).map(([name, {gzip: packed, tag}]) => {
    const file = Bun.file(join(directory, name));
    const gzip = packed ? Bun.file(join(directory, name + '.gz')) : null;
    const type = types[name.split('.').pop()] || 'application/octet-stream';
    return ['/' + name, {file, gzip, type, tag}];
  }));
  const module = await WebAssembly.compile(await files.get('/game.wasm').file.arrayBuffer());
  const rooms = createRooms(module, limits);
  const server = Bun.serve({
    hostname, port, development: false,
    fetch(request, server) {
      if (subnet && (!subnet.check(server.requestIP(request)?.address || '') ||
          request.headers.get('host') !== server.url.host)) return new Response(null, {status: 403});
      const url = new URL(request.url);
      const path = url.pathname;
      if (request.method !== 'GET' && request.method !== 'HEAD') return new Response(null, {status: 405});
      if (path === '/socket') {
        const expected = origin || 'http://' + request.headers.get('host');
        if (request.headers.get('origin') !== expected) return new Response(null, {status: 403});
        if (rooms.full()) return new Response(null, {status: 503});
        if (server.upgrade(request, {data: {}})) return;
        return new Response(null, {status: 426});
      }
      const page = path === '/' || /^\/r\/[A-Za-z0-9_-]{22}\/?$/.test(path);
      const asset = files.get(page ? '/index.html' : path);
      if (!asset) return new Response('Not found', {status: 404});
      // A retry must reach the original file even when the browser advertises
      // gzip again. Fetch cannot set Accept-Encoding directly.
      const raw = url.searchParams.get('raw') === '1';
      const headers = {...baseHeaders, 'Content-Type': asset.type, 'Cache-Control': raw ? 'no-store' : 'no-cache'};
      const gzip = !raw && asset.gzip && /\bgzip\b/.test(request.headers.get('accept-encoding') || '');
      headers.ETag = '"' + asset.tag + (gzip ? '-gz' : '') + '"';
      if (asset.gzip) headers.Vary = 'Accept-Encoding';
      if (!raw && request.headers.get('if-none-match') === headers.ETag) return new Response(null, {status: 304, headers});
      if (gzip) headers['Content-Encoding'] = 'gzip';
      const body = gzip ? asset.gzip : asset.file;
      headers['Content-Length'] = String(body.size);
      return new Response(request.method === 'HEAD' ? null : body, {headers});
    },
    websocket: rooms.websocket,
  });
  const heartbeat = setInterval(() => rooms.advance(performance.now()), 4);
  const reap = setInterval(() => rooms.expire(performance.now()), 5000);
  return {server, async stop() { clearInterval(heartbeat); clearInterval(reap); await server.stop(true); }};
}

if (import.meta.main) {
  const args = process.argv.slice(2);
  if (args.length && (args[0] !== '--lan' || args.length > 2)) throw Error('Usage: bun server.mjs [--lan [INTERFACE]]');
  const scope = args.length ? lanConfig(args[1]) : {hostname: process.env.HOST, publicOrigin: process.env.PUBLIC_ORIGIN};
  const {server} = await serve({...scope, port: Number(process.env.PORT || 42421)});
  console.log('Wizard Wars is ready at', scope.publicOrigin || server.url.href);
}
