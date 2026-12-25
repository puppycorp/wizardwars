// Render the world into multisampled half floats. Alpha carries reciprocal
// view depth for contact shadows. Resolve and grade before the HUD so text
// and controls never feed into the glow or depth filters.
global hdr=0;
global bloom=0;
global finish=0;
global resolved=0;
global highlights=0;
global sizes=0;
global blit=0;
global blit_args=0;
fn finish_init() {
    bloom=require(render_material(device,shader_fullscreen_vertex(device),shader_bloom_fragment(device)),"Bloom");
    finish=require(render_material(device,shader_fullscreen_vertex(device),shader_finish_fragment(device)),"Colour grading");
    render_material_depth(bloom,0,0);render_material_depth(finish,0,0);
    hdr=gui__zero(alloc(56),56);
    sizes=alloc(16);resolved=gui__zero(alloc(40),40);highlights=gui__zero(alloc(40),40);
    blit=require(gui_gl_cached_proc(load64(device),"glBlitFramebuffer"),"Colour resolve");
    blit_args=gui__zero(alloc(88),88);
    store64(blit_args+64,0x4000);store64(blit_args+72,0x2600);
}
fn finish_close() {
    close_world_target();render_target_close(resolved);render_target_close(highlights);
    render_material_close(bloom);render_material_close(finish);
}
// Match the SDK target layout (device, texture, framebuffer, width, height).
// The multisample renderbuffers are owned by this pass and follow it.
fn close_world_target() {
    if !load64(hdr+16) {return 0;}
    render_delete(device,5,load64(hdr+16));store64(hdr+16,0);
    render_delete(device,6,load64(hdr+40));render_delete(device,6,load64(hdr+48));
}
fn attach_world_buffer(attachment,format) {
    let p=load64(device+24);
    render_gl(device,"glGenRenderbuffers",1,p,0,0,0,0);
    let rb=require(render_track(device,6,gui__u32(p)),"World renderbuffer");
    render_gl(device,"glBindRenderbuffer",0x8d41,rb,0,0,0,0);
    render_gl(device,"glRenderbufferStorageMultisample",0x8d41,render_samples(device),format,width,height,0);
    render_gl(device,"glFramebufferRenderbuffer",0x8d40,attachment,0x8d41,rb,0,0);
    return rb;
}
fn world_target() {
    close_world_target();
    let p=load64(device+24);
    render_gl(device,"glGenFramebuffers",1,p,0,0,0,0);
    let fbo=require(render_track(device,5,gui__u32(p)),"World framebuffer");
    render_gl(device,"glBindFramebuffer",0x8d40,fbo,0,0,0,0);
    store64(hdr,device);store64(hdr+16,fbo);store64(hdr+24,width);store64(hdr+32,height);
    store64(hdr+40,attach_world_buffer(0x8ce0,0x881a));
    store64(hdr+48,attach_world_buffer(0x8d00,0x81a6));
    render_gl(device,"glBindRenderbuffer",0x8d41,0,0,0,0,0);
    require(render_gl(device,"glCheckFramebufferStatus",0x8d40,0,0,0,0,0)==0x8cd5,"Incomplete HDR framebuffer");
}
// Immutable RGBA16F storage needs no CPU-side copy of the framebuffer.
fn color_target(t,w,h) {
    render_target_close(t);
    let p=load64(device+24);
    render_gl(device,"glGenTextures",1,p,0,0,0,0);
    let tex=require(render_track(device,4,gui__u32(p)),"Colour texture");
    render_gl(device,"glBindTexture",0x0de1,tex,0,0,0,0);
    render_gl(device,"glTexStorage2D",0x0de1,1,0x881a,w,h,0);
    render_gl(device,"glTexParameteri",0x0de1,0x2801,0x2601,0,0,0);
    render_gl(device,"glTexParameteri",0x0de1,0x2800,0x2601,0,0,0);
    render_gl(device,"glTexParameteri",0x0de1,0x2802,0x812f,0,0,0);
    render_gl(device,"glTexParameteri",0x0de1,0x2803,0x812f,0,0,0);
    render_gl(device,"glGenFramebuffers",1,p,0,0,0,0);
    let fbo=require(render_track(device,5,gui__u32(p)),"Colour framebuffer");
    render_gl(device,"glBindFramebuffer",0x8d40,fbo,0,0,0,0);
    render_gl(device,"glFramebufferTexture2D",0x8d40,0x8ce0,0x0de1,tex,0,0);
    require(render_gl(device,"glCheckFramebufferStatus",0x8d40,0,0,0,0,0)==0x8cd5,"Incomplete colour target");
    store64(t,device);store64(t+8,tex);store64(t+16,fbo);store64(t+24,w);store64(t+32,h);
}
fn finish_size() {
    if load64(resolved+24)==width && load64(resolved+32)==height {return 1;}
    let w=(width+3)/4;let h=(height+3)/4;
    world_target();color_target(resolved,width,height);color_target(highlights,w,h);
    render_float(sizes,width,1);render_float(sizes+4,height,1);
    render_float(sizes+8,w,1);render_float(sizes+12,h,1);
    store64(blit_args+16,width);store64(blit_args+24,height);
    store64(blit_args+48,width);store64(blit_args+56,height);
}
fn resolve_world() {
    render_gl(device,"glBindFramebuffer",0x8ca8,load64(hdr+16),0,0,0,0);
    render_gl(device,"glBindFramebuffer",0x8ca9,load64(resolved+16),0,0,0,0);
    ffi_call_words(blit,blit_args);
}
// Only fire needs a copy before grading. Reuse the final resolve texture
// while the volumes still draw into the separate multisample framebuffer.
fn fire_depth() {
    resolve_world();
    render_gl(device,"glBindFramebuffer",0x8d40,load64(hdr+16),0,0,0,0);
    return render_texture(flames,1,"sw_r4002",2,0x0de1,render_target_texture(resolved)) &&
        render_block(flames,1,"sw_block4",4,sizes,16);
}
fn finish_world_to(target) {
    resolve_world();
    require(render_begin(device,highlights,width,height) &&
        render_texture(bloom,0,"sw_r4000",0,0x0de1,render_target_texture(resolved)) &&
        render_block(bloom,0,"sw_block4",4,sizes,16) && render_fullscreen(bloom,0),"Collecting highlights");
    require(render_begin(device,target,width,height) &&
        render_texture(finish,0,"sw_r4000",0,0x0de1,render_target_texture(resolved)) &&
        render_texture(finish,0,"sw_r4002",2,0x0de1,render_target_texture(highlights)) &&
        render_block(finish,0,"sw_block4",4,sizes,16) && render_fullscreen(finish,0),"Colour composite");
}
fn finish_world() {
    finish_world_to(0);
}
