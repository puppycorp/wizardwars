// Device boundary for the existing world, character, effects and HUD passes.
// The JS renderer binds SetaScript materials by ID. Every pointer is local
// to this Wasm instance, never received from a peer.
import "simulation.flex";
import "../game/hud.flex";
import "../game/audio.flex";
import "../game/controls.flex";

// Hand layout used by the shared skeleton and holster code. The web
// client has no OpenXR session, but renders other players’ tracked poses.
global VR_HAND_JOINTS=26;
global VR_JOINT_PALM=0;
global VR_JOINT_WRIST=1;
global VR_JOINT_THUMB_TIP=5;
global VR_JOINT_INDEX_TIP=10;
global VR_GESTURE_PINCH_INDEX=1;
global VR_GESTURE_PINCH_MIDDLE=2;
global VR_GESTURE_PINCH_RING=4;
global VR_GESTURE_PINCH_LITTLE=8;
global VR_GESTURE_GRAB=16;

global hdr=2;
global web_now=0;
global asset_buffer=0;
global asset_capacity=0;
global asset_in_use=0;

fn read_asset(path) {
    let n=syscall(1000,path,0,0,0,0,0);
    require(!asset_in_use && n>0 && n<=asset_capacity,path);
    store64(asset_buffer,n);asset_in_use=asset_buffer+8;
    syscall(1001,path,asset_in_use,n,0,0,0);
    return asset_in_use;
}
fn release_asset(p) {require(asset_in_use==p,"Asset ownership");asset_in_use=0;}
fn render_packed_mesh(d) {return syscall(1002,36,0,0,0,0,0);}
fn game_batch_mesh(d) {return syscall(1002,16,0,0,0,0,0);}
fn render_mesh_upload(mesh,data,count,usage) {return syscall(1003,mesh,data,count,usage,0,0);}
fn render_mesh_draw(mesh,material,pass,first,count) {
    if !count {return 1;}
    return syscall(1004,mesh,material,pass,first,count,0);
}
fn render_mesh_close(mesh) {return syscall(1005,mesh,0,0,0,0,0);}
fn render_begin(d,target,w,h) {return syscall(1006,target,w,h,0,0,0);}
fn render_block(mat,pass,name,binding,data,bytes) {return syscall(1007,mat,pass,binding,data,bytes,0);}
fn render_texture(mat,pass,name,unit,target,texture) {return syscall(1008,mat,pass,unit,texture,0,0);}
fn render_texture_2d(d,w,h,channels,data,n,linear,repeat,mipmap) {
    return syscall(1009,w,h,channels,data,n,0);
}
fn landscape_texture(path,w,h) {return syscall(1010,path,w,h,0,0,0);}
fn render_target_texture(target) {return target;}
fn render_fullscreen(mat,pass) {return syscall(1011,mat,pass,0,0,0,0);}
fn write_alpha(enabled) {return syscall(1012,enabled,0,0,0,0,0);}
fn finish_init() {return syscall(1013,0,0,0,0,0,0);}
fn finish_size() {return syscall(1014,width,height,0,0,0,0);}
fn finish_world_to(target) {return syscall(1015,target,0,0,0,0,0);}
fn fire_depth() {return syscall(1016,0,0,0,0,0,0);}
fn render_field(d,w,h) {return syscall(1017,w,h,0,0,0,0);}
fn render_field_upload(t,w,h,data,bytes,args) {return syscall(1018,t,w,h,data,bytes,0);}
fn render_field_begin(t,w,h) {return syscall(1019,t,w,h,0,0,0);}
fn render_color_target_close(t) {return syscall(1020,t,0,0,0,0,0);}
fn init_materials() {
    renderer=alloc(32);store64(renderer,device);store64(renderer+8,1);
    store64(renderer+16,game_batch_mesh(device));store64(renderer+24,1);
    models=2;sky=3;ribbons=4;flames=8;plume_material=9;
}
fn make_hud_material() {return 5;}
fn party_hint() {return "Release Tab to return     /     Esc to release the mouse";}
fn server_idle() {return (web_now-snapshot_time)/1000;}
fn web_graphics(largest) {
    device=1;asset_capacity=largest;asset_buffer=alloc(largest+8);
    restart(235);graphics_init();hud_init();
    sound_init();web_audio_enabled(0);
}
fn web_reset() {
    humans=1;local_id=0;room_stage=0;rules=DUEL;
    holster_reset();holding_help=0;restart(235);
}
fn web_blur() {clear_input();holding_help=0;market_open=0;}
fn web_controls(now) {
    if guide_active || guide_focus || hand_ready {guide_frame(1,0);}
    return web_input(now);
}
// Delay only the local rematch overlay. The room is already free and
// no new inputs are sampled after the authoritative result.
fn web_finish(now) {return finish_impacts(now,1000);}
fn web_draw(w,h,now) {
    width=w;height=h;web_now=now;mode=PLAY;
    pose_phase=as_clamp((now-snapshot_time)*60/1000,0,1000);
    let preview=0;
    if !result {preview=network_view(now);}
    draw_world();
    hud_count=0;hud_scale();
    if w<h && !holding_help {sw=800;sh=sw*h/w;}
    match_hud();hud_submit();
    if preview {network_restore();}
}
// Normalize pointer positions before crossing the device boundary so the
// touch area follows the actual HUD at every pixel density and resolution.
fn web_tap(u,v) {
    let x=u*sw/10000-sw/2+339;
    if x<0 || x>=680 || v*sh/10000<sh-90 {return 0;}
    return play_key(30+x/68,1);
}
fn web_menu(w,h,now,arena) {
    if arena_id!=arena && valid_arena(DUEL,arena) {arena_id=arena;web_reset();}
    width=w;height=h;menu_tick=now/16667%36000;mode=MENU;
    draw_world();
}
fn web_audio_enabled(on) {
    if sound_stage && sfx_enabled!=on {sfx_enabled=on;sfx_clear();}
}
fn web_sound() {
    mix_samples(pcm,512,sounds);
    sounds=0;return pcm;
}
