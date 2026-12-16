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
const shadow = depth([2048, 2048]);
const sceneDepth = depth([width, height], 4);
const multisampled = device.createTexture({
    size: [width, height], format: "rgba8unorm", sampleCount: 4, usage: GPUTextureUsage.RENDER_ATTACHMENT,
}).createView();
const color = device.createTexture({
    size: [width, height], format: "rgba8unorm", usage: GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC,
});
const pixels = device.createBuffer({
    size: width * height * 4, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ,
});

const data = readFileSync("target/blade.bin");
let cursor = 0;
function take(size) {
    const offset = cursor;
    cursor += size;
    assert(cursor <= data.byteLength, "Truncated frame");
    return data.subarray(offset, cursor);
}
const word = () => Number(take(8).readBigUInt64LE());
const vertices = word(), casters = word(), hudCount = word();
const view = take(64), light = take(64);
const frame = uniform(take(224)), pose = uniform(take(48)), bounds = uniform(take(16));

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
const scene = take(vertices * 16);
const expanded = Buffer.alloc(vertices * 28);
for (let i = 0; i < vertices; i++) {
    for (let k = 0; k < 6; k++) {
        const value = scene.readInt16LE(i*16 + k*2);
        expanded.writeFloatLE(k < 3 ? value : Math.max(-1, value/32767), i*28 + k*4);
    }
    expanded.writeUInt32LE(scene.readUInt32LE(i*16+12), i*28+24);
}
const world = buffer(expanded), hud = buffer(take(hudCount * 36));
assert.equal(cursor, data.length);
const blade = readFileSync("target/katana.mesh");
const atlas = device.createTexture({
    size: [1024, 768], mipLevelCount: 9, format: "r8unorm", usage: GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.COPY_DST,
});
// Match the desktop atlas filter down to the smallest displayed glyphs.
let glyphs = readFileSync("target/font.atlas").subarray(192);
for (let mipLevel = 0; mipLevel < atlas.mipLevelCount; mipLevel++) {
    const w = atlas.width >> mipLevel, h = atlas.height >> mipLevel;
    queue.writeTexture({texture: atlas, mipLevel}, glyphs, {bytesPerRow: w}, [w, h]);
    if (mipLevel + 1 === atlas.mipLevelCount) break;
    const smaller = new Uint8Array(w*h/4);
    for (let y = 0; y < h; y += 2) {
        for (let x = 0; x < w; x += 2) {
            const i = y*w + x;
            smaller[(y/2)*(w/2) + x/2] = Math.round((glyphs[i] + glyphs[i+1] + glyphs[i+w] + glyphs[i+w+1])/4);
        }
    }
    glyphs = smaller;
}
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
    const onlyDepth = name === "depth", overlay = name === "hud";
    const blend = {srcFactor: "src-alpha", dstFactor: "one-minus-src-alpha"};
    const target = {format: color.format, blend: overlay ? {color: blend, alpha: blend} : undefined};
    const pipeline = device.createRenderPipeline({
        label: name, layout: "auto", multisample: {count: onlyDepth ? 1 : 4},
        vertex: {module: await shader(name + "-vertex"), buffers: layout ? [layout] : []},
        fragment: {module: await shader(name + "-fragment"), targets: onlyDepth ? [] : [target]},
        depthStencil: overlay ? undefined : {format: "depth32float", depthWriteEnabled: true, depthCompare: "less"},
    });
    const loadOp = onlyDepth || name === "stone" ? "clear" : "load";
    const pass = encoder.beginRenderPass({
        colorAttachments: onlyDepth ? [] : [{
            view: multisampled, resolveTarget: overlay ? color.createView() : undefined, loadOp, storeOp: "store",
        }],
        depthStencilAttachment: overlay ? undefined : {
            view: onlyDepth ? shadow : sceneDepth, depthClearValue: 1, depthLoadOp: loadOp, depthStoreOp: "store",
        },
    });
    pass.setPipeline(pipeline);
    pass.setBindGroup(0, device.createBindGroup({
        layout: pipeline.getBindGroupLayout(0),
        entries: Object.entries(bindings).map(([binding, resource]) => ({binding: +binding, resource})),
    }));
    if (mesh) pass.setVertexBuffer(0, mesh);
    pass.draw(count);
    pass.end();
}
await draw("depth", sceneLayout, world, casters, {1: projection(light, true)});
await draw("stone", sceneLayout, world, vertices, {
    0: camera, 1: uniform(light), 2: shadow, 3: device.createSampler({compare: "less-equal"}), 4: frame,
});
await draw("sky", null, null, 3, {0: camera});
await draw("model", {arrayStride: 36, attributes: [position, normal, packed]},
    buffer(blade.subarray(16)), Number(blade.readBigUInt64LE()), {0: camera, 4: pose});
const filter = device.createSampler({minFilter: "linear", magFilter: "linear", mipmapFilter: "linear"});
await draw("hud", {arrayStride: 36, attributes: [position, attribute(2, 24, "float32x2"), packed]},
    hud, hudCount, {0: atlas.createView(), 1: filter, 5: bounds});
encoder.copyTextureToBuffer({texture: color}, {buffer: pixels, bytesPerRow: width*4}, [width, height]);
queue.submit([encoder.finish()]);
const error = await device.popErrorScope();
assert(!error, error?.message);
await pixels.mapAsync(GPUMapMode.READ);
writeFileSync("target/blade-wgpu.rgba", new Uint8Array(pixels.getMappedRange()));
pixels.unmap();
console.log("WebGPU rendered five shader pairs on", adapter.info.description);
device.destroy();
