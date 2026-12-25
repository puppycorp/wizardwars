// Optional native Dawn readback test. Use the same meshes, uniform blocks and
// draw order as the desktop frame captured by tests/webgpu.flex.
import assert from "node:assert/strict";
import { readFileSync, writeFileSync } from "node:fs";
import { create, globals } from "webgpu";

Object.assign(globalThis, globals);
const gpu = create(["backend=vulkan"]);
const adapter = await gpu.requestAdapter();
assert(adapter, "WebGPU requires a Vulkan adapter");
const device = await adapter.requestDevice();
const { queue } = device;
device.pushErrorScope("validation");

function buffer(data, usage = GPUBufferUsage.VERTEX) {
    const b = device.createBuffer({size: data.byteLength, usage: usage | GPUBufferUsage.COPY_DST});
    queue.writeBuffer(b, 0, data);
    return b;
}
const uniform = data => ({buffer: buffer(data, GPUBufferUsage.UNIFORM)});
const width = 1280, height = 720;
const depth = (size, sampleCount = 1) => device.createTexture({
    size, sampleCount, format: "depth32float", usage: GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.TEXTURE_BINDING,
}).createView();
const shadow = depth([4096, 4096]);
const worldFormat = "rgba16float";
const sceneDepth = depth([width, height], 4);
const multisampled = device.createTexture({
    size: [width, height], format: worldFormat, sampleCount: 4, usage: GPUTextureUsage.RENDER_ATTACHMENT,
}).createView();
const display = device.createTexture({
    size: [width, height], format: "rgba8unorm", sampleCount: 4, usage: GPUTextureUsage.RENDER_ATTACHMENT,
}).createView();
const color = device.createTexture({
    size: [width, height], format: "rgba8unorm", usage: GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC,
});
const postTarget = (w, h) => device.createTexture({
    size: [w, h], format: worldFormat, usage: GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.TEXTURE_BINDING,
}).createView();
const resolved = postTarget(width, height), highlights = postTarget(width/4, height/4);
const sizes = uniform(new Float32Array([width, height, width/4, height/4]));
const pixels = device.createBuffer({
    size: width * height * 4, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ,
});

const sample = process.argv[2] || "blade";
const data = readFileSync(`target/${sample}.bin`);
let cursor = 0;
function take(size) {
    const offset = cursor;
    cursor += size;
    assert(cursor <= data.byteLength, "Truncated frame");
    return data.subarray(offset, cursor);
}
const word = () => Number(take(8).readBigUInt64LE());
const vertices = word(), casters = word(), hudCount = word(), floorVertices = word(), trailStart = word(), rigidCount = word();
const fireStart = word();
assert(casters <= trailStart && trailStart <= fireStart && fireStart <= vertices);
const opaque = fireStart < vertices ? postTarget(width, height) : resolved;
const view = take(64), light = take(64);
const frame = uniform(take(544)), bounds = uniform(take(16));

// The game passes OpenGL clip matrices. Remap depth to [0,1] and flip
// the shadow render target so light-space UVs address its upper-left origin.
function projection(matrix, flipY = false) {
    const floats = new Float32Array(Uint8Array.from(matrix).buffer);
    for (let i = 0; i < 16; i += 4) {
        floats[i+2] = (floats[i+2] + floats[i+3]) * 0.5;
        if (flipY) floats[i+1] *= -1;
    }
    return uniform(floats);
}
const camera = projection(view);
// WebGPU has no three-component short vertex formats.
function takeMesh(count) {
    const scene = take(count * 16);
    const expanded = Buffer.alloc(count * 28);
    for (let i = 0; i < count; i++) {
        for (let k = 0; k < 6; k++) {
            const value = scene.readInt16LE(i*16 + k*2);
            expanded.writeFloatLE(k < 3 ? value : Math.max(-1, value/32767), i*28 + k*4);
        }
        expanded.writeUInt32LE(scene.readUInt32LE(i*16+12), i*28+24);
    }
    return buffer(expanded);
}
const world = takeMesh(vertices), hud = buffer(take(hudCount * 36));
const identity = uniform(new Float32Array([1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1]));
const rigid = [];
for (let i = 0; i < rigidCount; i++) {
    const count = word(), placement = uniform(take(64));
    rigid.push({mesh: takeMesh(count), placement, count});
}
assert(rigid.length > 1, "Missing wizard mesh");
const meshPaths = [null, "target/orkki.mesh", "target/katana.mesh", "target/ak47.mesh"];
const sharedMeshes = new Map();
function sharedMesh(source) {
    let cached = sharedMeshes.get(source);
    if (!cached) {
        const file = readFileSync(meshPaths[source]);
        const count = Number(file.readBigUInt64LE());
        cached = {mesh: buffer(file.subarray(16, 16 + count * 36)), count};
        sharedMeshes.set(source, cached);
    }
    return cached;
}
const draws = [];
while (cursor < data.length) {
    const flags = word(), start = word(), count = word(), pose = uniform(take(1648));
    const shadow = Boolean(flags & 1), source = flags >> 1;
    let mesh;
    if (source === 0) {
        mesh = buffer(take(count * 36));
    } else {
        const shared = sharedMesh(source);
        assert(start + count <= shared.count, "Model slice out of bounds");
        mesh = shared.mesh;
    }
    draws.push({shadow, mesh, start, count, pose});
}
assert(draws.length > 0, "Missing actor mesh");
assert.equal(cursor, data.length);
// Match OpenGL's generated mip chain, including the colour and alpha
// channels of the periodic terrain and material maps.
function image(path, width, height, channels, levels, offset = 0) {
    const texture = device.createTexture({
        size: [width, height], mipLevelCount: levels, format: channels === 1 ? "r8unorm" : "rgba8unorm",
        usage: GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.COPY_DST,
    });
    let pixels = readFileSync(path).subarray(offset);
    assert.equal(pixels.length, width * height * channels);
    for (let mipLevel = 0; mipLevel < levels; mipLevel++) {
        const w = Math.max(1, width >> mipLevel), h = Math.max(1, height >> mipLevel);
        const row = w * channels;
        queue.writeTexture({texture, mipLevel}, pixels, {bytesPerRow: row}, [w, h]);
        if (mipLevel + 1 === levels) break;
        const smaller = new Uint8Array((w >> 1) * (h >> 1) * channels);
        for (let y = 0; y+1 < h; y += 2) {
            for (let x = 0; x+1 < w; x += 2) {
                for (let c = 0; c < channels; c++) {
                    const i = y * row + x * channels + c;
                    smaller[(y/2*(w >> 1) + x/2)*channels + c] = Math.round(
                        (pixels[i] + pixels[i+channels] + pixels[i+row] + pixels[i+row+channels]) / 4);
                }
            }
        }
        pixels = smaller;
    }
    return texture.createView();
}
const atlas = image("target/font.atlas", 1024, 768, 1, 9, 192);
const horizon = image("target/horizon.rgba", 6144, 512, 4, 2);
const slate = image("target/slate.rgba", 1024, 1024, 4, 11);
const oak = image("target/oak.rgba", 1024, 1024, 4, 11);
const repeat = device.createSampler({addressModeU: "repeat", addressModeV: "repeat",
    minFilter: "linear", magFilter: "linear", mipmapFilter: "linear"});
const attribute = (shaderLocation, offset, format) => ({shaderLocation, offset, format});
const position = attribute(0, 0, "float32x3"), normal = attribute(1, 12, "float32x3");
const packed = attribute(3, 32, "uint32");
const sceneLayout = {arrayStride: 28, attributes: [position, normal, attribute(2, 24, "unorm8x4")]};
const encoder = device.createCommandEncoder();
async function shader(name) {
    const code = readFileSync(`target/shaders/${name}.wgsl`, "utf8");
    const module = device.createShaderModule({label: name, code});
    for (const {type, lineNum, message} of (await module.getCompilationInfo()).messages) {
        if (type === "error") throw Error(`${name}:${lineNum} ${message}`);
    }
    return module;
}
async function draw(name, layout, mesh, count, bindings) {
    const onlyDepth = name === "depth" || name === "model-depth", overlay = name === "hud";
    const bloom = name === "bloom", post = bloom || name === "finish";
    const vertex = post ? "fullscreen" : name === "model-depth" ? "model" : name;
    const blend = {srcFactor: "src-alpha", dstFactor: "one-minus-src-alpha"};
    const trail = name === "ribbon" || name === "fire";
    const target = {format: overlay || name === "finish" ? color.format : worldFormat,
        blend: overlay || trail ? {color: blend, alpha: blend} : undefined,
        writeMask: trail ? GPUColorWrite.RED | GPUColorWrite.GREEN | GPUColorWrite.BLUE : GPUColorWrite.ALL};
    const pipeline = device.createRenderPipeline({
        label: name, layout: "auto", multisample: {count: onlyDepth || bloom ? 1 : 4},
        vertex: {module: await shader(vertex + "-vertex"), buffers: layout ? [layout] : []},
        fragment: {module: await shader((onlyDepth ? "depth" : name) + "-fragment"), targets: onlyDepth ? [] : [target]},
        depthStencil: overlay || post ? undefined : {format: "depth32float", depthWriteEnabled: !trail, depthCompare: "less"},
    });
    const loadOp = name === "depth" || name === "stone" || post ? "clear" : "load";
    const beforeFire = name === "ribbon" || (name === "model" && fireStart === trailStart);
    const pass = encoder.beginRenderPass({
        colorAttachments: onlyDepth ? [] : [{
            view: bloom ? highlights : overlay || post ? display : multisampled,
            resolveTarget: overlay ? color.createView() : beforeFire ? opaque : name === "fire" ? resolved : undefined,
            loadOp, storeOp: "store",
        }],
        depthStencilAttachment: overlay || post ? undefined : {
            view: onlyDepth ? shadow : sceneDepth, depthClearValue: 1, depthLoadOp: loadOp, depthStoreOp: "store",
        },
    });
    pass.setPipeline(pipeline);
    function bind(resources) {
        pass.setBindGroup(0, device.createBindGroup({
            layout: pipeline.getBindGroupLayout(0),
            entries: Object.entries(resources).map(([binding, resource]) => ({binding: +binding, resource})),
        }));
    }
    if (name === "model-depth" || name === "model") {
        for (const item of draws) {
            if (onlyDepth && !item.shadow) continue;
            bind({...bindings, 4: item.pose});
            pass.setVertexBuffer(0, item.mesh);
            pass.draw(item.count, 1, item.start);
        }
    } else {
        bind(bindings);
        if (mesh) pass.setVertexBuffer(0, mesh);
        pass.draw(count, 1, name === "depth" ? floorVertices : name === "fire" ? fireStart : trail ? trailStart : 0);
        if (name === "depth" || name === "stone") {
            for (const outfit of rigid) {
                bind({...bindings, 10: outfit.placement});
                pass.setVertexBuffer(0, outfit.mesh);
                pass.draw(outfit.count);
            }
        }
    }
    pass.end();
}
const modelLayout = {arrayStride: 36, attributes: [position, normal, attribute(2, 24, "float32x2"), packed]};
const lightCamera = projection(light, true);
const lighting = {1: uniform(light), 2: shadow, 3: device.createSampler({compare: "less-equal", minFilter: "linear", magFilter: "linear"})};
await draw("depth", sceneLayout, world, casters - floorVertices, {1: lightCamera, 10: identity, 11: frame});
await draw("model-depth", modelLayout, null, 0, {0: lightCamera});
await draw("stone", sceneLayout, world, trailStart, {
    0: camera, ...lighting, 4: frame, 6: slate, 7: repeat, 8: oak, 9: repeat, 10: identity, 11: frame, 12: horizon, 13: repeat,
});
await draw("sky", null, null, 3, {0: camera, 1: lighting[1], 4: frame, 6: horizon, 7: repeat, 8: slate, 9: repeat});
await draw("model", modelLayout, null, 0, {0: camera, ...lighting, 5: frame});
if (fireStart > trailStart) await draw("ribbon", sceneLayout, world, fireStart - trailStart, {0: camera});
const linear = device.createSampler({minFilter: "linear", magFilter: "linear"});
if (vertices > fireStart) {
    await draw("fire", sceneLayout, world, vertices - fireStart, {
        0: camera, 1: frame, 2: opaque, 3: linear, 4: sizes, 6: image("target/flow.rgba", 528, 528, 4, 1), 7: linear,
    });
}
await draw("bloom", null, null, 3, {0: resolved, 1: linear, 4: sizes});
await draw("finish", null, null, 3, {0: resolved, 1: linear, 2: highlights, 3: linear, 4: sizes});
const filter = device.createSampler({minFilter: "linear", magFilter: "linear", mipmapFilter: "linear"});
await draw("hud", {arrayStride: 36, attributes: [position, attribute(2, 24, "float32x2"), packed]},
    hud, hudCount, {0: atlas, 1: filter, 5: bounds});
encoder.copyTextureToBuffer({texture: color}, {buffer: pixels, bytesPerRow: width*4}, [width, height]);
queue.submit([encoder.finish()]);
const error = await device.popErrorScope();
assert(!error, error?.message);
await pixels.mapAsync(GPUMapMode.READ);
writeFileSync(`target/${sample}-wgpu.rgba`, new Uint8Array(pixels.getMappedRange()));
pixels.unmap();
console.log("WebGPU rendered the arena, skinned models, bloom and HUD on", adapter.info.description);
device.destroy();
