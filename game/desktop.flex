// Native graphics, VR runtime and LAN transport. The world and draw calls
// in render.flex are shared with the browser.
import "lobby.flex";
import "render.flex";
import "finish.flex";
import "../target/shaders.flex";

// All maps are deterministic raw RGBA8 bakes. Repeat in azimuth
// or along the material UVs, with mipmaps for receding surfaces.
fn landscape_texture(path,w,h) {
    let source=read_asset(path);
    let bytes=w*h*4;
    require(load64(source-8)==bytes,path);
    let texture=require(render_texture_2d(device,w,h,4,source,bytes,1,1,1),path);
    release_asset(source);return texture;
}
fn init_materials() {
    renderer=require(game_renderer(device,shader_stone_vertex(device),shader_stone_fragment(device),
        shader_depth_vertex(device),shader_depth_fragment(device),4096),"Arena renderer");
    if !render_is_webgpu(device) {
        require(render_depth_compare(load64(renderer+24),1),"Shadow comparison");
    }
    render_material_state(load64(renderer+8),0,0);
    sky=require(render_material(device,shader_sky_vertex(device),shader_sky_fragment(device)),"Sky material");
    models=require(render_material(device,shader_model_vertex(device),shader_model_fragment(device)),"Model material");
    require(render_depth_variant(models,shader_model_vertex(device),shader_depth_fragment(device)),"Model shadows");
    render_material_state(models,0,0);
    ribbons=require(render_material(device,shader_ribbon_vertex(device),shader_ribbon_fragment(device)),"Sword trails");
    render_material_state(ribbons,1,0);
    flames=require(render_material(device,shader_fire_vertex(device),shader_fire_fragment(device)),"Fire volumes");
    render_material_state(flames,1,0);
    plume_material=require(render_material(device,shader_fullscreen_vertex(device),shader_plume_fragment(device)),"Air transport");
    render_material_depth(plume_material,0,0);
}
fn write_alpha(enabled) {render_gl(device,"glColorMask",1,1,1,enabled,0,0);}
fn graphics_close() {
    finish_close();slices_close();
    render_mesh_close(skyline_mesh);render_mesh_close(arena_mesh);
    let i=0;
    while i<max_fighters {
        let body=outfit(i);
        if load64(body+8) {render_mesh_close(load64(body+8));store64(body+8,0);}
        i=i+1;
    }
    render_texture_close(device,horizon_map);
    render_texture_close(device,slate_map);
    render_texture_close(device,oak_map);
    render_texture_close(device,flow_map);
    render_mesh_close(load64(orc));render_mesh_close(load64(rifle));render_mesh_close(load64(blade));
    render_material_close(models);render_material_close(sky);render_material_close(ribbons);
    render_material_close(flames);
    render_material_close(plume_material);
    plume_close(plume_gpu);plume_gpu=0;
    if rime_field {render_color_target_close(rime_field);rime_field=0;}
    game_renderer_close(renderer);
}

fn vr_init() {
    if !vr_mode {return 0;}
    vr_view_origin=alloc(24);vr_view_basis=alloc(72);vr_base_basis=alloc(72);
    vr_eye_pos=alloc(24);
    vr_alloc_hands();vr_clear_hands();holster_reset();vr_bow_reset();
    vr_has_head=0;vr_held=0;vr_prev_btns=0;vr_playspace_yaw=0;
    let req_mode=VR_AUTO;let ew=0;let eh=0;
    if vr_mode==2 {req_mode=VR_SBS;ew=width/2;eh=height;}
    if vr_mode==3 {req_mode=VR_OPENXR;}
    vr_session=render_vr_open(device,req_mode,"Wizard Wars",ew,eh);
    if !vr_session {
        if vr_mode==3 {require(0,gui_error);}
        return 0;
    }
    render_vr_set_ipd(vr_session,vr_ipd);
    render_vr_set_focus(vr_session,5000);
    first_person=1;
    return 1;
}
fn vr_close() {
    if vr_session {render_vr_close(vr_session);vr_session=0;}
    vr_clear_hands();holster_reset();vr_bow_reset();
    vr_has_head=0;vr_held=0;vr_prev_btns=0;vr_prev_stick_r=0;vr_playspace_yaw=0;
}
fn vr_poll_input() {
    if !vr_session || render_vr_backend(vr_session)!=VR_OPENXR || overview {return 0;}
    let held=game_input_held(input)&(vr_held^ -1);
    if !render_vr_should_render(vr_session) {
        // The SDK keeps the previous locations when the runtime suspends
        // rendering. Reacquire from rest when the headset wakes up.
        vr_clear_hands();vr_held=0;vr_prev_btns=0;vr_prev_stick_r=0;game_input_sample(input,held);
        return 0;
    }
    let next_vr=0;let ctrl_grab_l=0;let ctrl_grab_r=0;let ctrl_trig_l=0;let ctrl_trig_r=0;
    if render_vr_hand_input(vr_session,0,vr_hand_in) && load64(vr_hand_in) {
        let sx=load64(vr_hand_in+24);let sy=load64(vr_hand_in+32);
        if sy>300 {next_vr=next_vr|1;}else if sy< -300 {next_vr=next_vr|2;}
        if sx>300 {next_vr=next_vr|8;}else if sx< -300 {next_vr=next_vr|4;}
        if load64(vr_hand_in+16)>500 {ctrl_grab_l=1;}
        if load64(vr_hand_in+8)>500 {ctrl_trig_l=1;next_vr=next_vr|ALT;}
        let btns=load64(vr_hand_in+40);
        if btns&1 {next_vr=next_vr|JUMP;}
        if btns&2 {next_vr=next_vr|DASH;}
    }
    if render_vr_hand_input(vr_session,1,vr_hand_in) && load64(vr_hand_in) {
        let sx=load64(vr_hand_in+24);let sy=load64(vr_hand_in+32);
        if sx>300 || sx< -300 {vr_playspace_yaw=(vr_playspace_yaw+sx*4+360000)%360000;}
        let sdir=0;
        if sy>500 {sdir=1;}else if sy< -500 {sdir=2;}
        if observed && ability(observed)==STAFF {
            if (sdir&1) && !(vr_prev_stick_r&1) {choice=13;}
            if (sdir&2) && !(vr_prev_stick_r&2) {next_vr=next_vr|THIRD;}
        }
        vr_prev_stick_r=sdir;
        if load64(vr_hand_in+8)>500 {ctrl_trig_r=1;next_vr=next_vr|FIRE;}
        if load64(vr_hand_in+16)>500 {ctrl_grab_r=1;}
        let btns=load64(vr_hand_in+40);
        if btns&1 {next_vr=next_vr|ELIXIR;}
        if (btns&2) && !(vr_prev_btns&2) {choice=11;}
        vr_prev_btns=btns;
    }else {
        vr_prev_btns=0;vr_prev_stick_r=0;
    }
    let h_idx=0;
    while h_idx<2 {
        let pm=render_vr_hand_pose(vr_session,h_idx,vr_hand_pos+h_idx*24,vr_hand_basis+h_idx*72);
        // The SDK prefers a controller's aim pose when both sources are
        // present. Do not mix it with gestures or a previous palm sample.
        let gestures=vr_hand_gest+h_idx*32;
        bytes_fill(gestures,0,32);
        if pm==2 {
            let joints=vr_hand_joints+h_idx*VR_HAND_JOINTS*32;
            if render_vr_hand_joints(vr_session,h_idx,joints) && load64(joints+24) &&
               valid_hand_pose(vr_hand_pos+h_idx*24,vr_hand_basis+h_idx*72) {
                render_vr_hand_gesture(vr_session,h_idx,gestures);
            }else {pm=0;}
        }
        vr_set_hand_mode(h_idx,pm);
        h_idx=h_idx+1;
    }
    let bare_grab_l=(vr_hand_mode_l==2) && (load64(vr_hand_gest)&VR_GESTURE_GRAB);
    let bare_grab_r=(vr_hand_mode_r==2) && (load64(vr_hand_gest+32)&VR_GESTURE_GRAB) &&
        !(load64(vr_hand_gest+32)&VR_GESTURE_PINCH_INDEX);
    let sup=vr_holster_poll(observed,ctrl_grab_l || bare_grab_l,ctrl_grab_r || bare_grab_r);
    if ctrl_grab_l && !(sup&1) {next_vr=next_vr|BLOCK;}
    if ctrl_grab_r && !(sup&2) {
        if vr_can_pull(observed) {next_vr=next_vr|PICK;}
        else {next_vr=next_vr|SPRINT;}
    }
    let bare_trig_l=(vr_hand_mode_l==2) && (load64(vr_hand_gest)&VR_GESTURE_PINCH_INDEX);
    let bare_trig_r=(vr_hand_mode_r==2) && (load64(vr_hand_gest+32)&VR_GESTURE_PINCH_INDEX);
    let gbits=vr_hand_gesture_bits();
    if sup&1 {gbits=gbits&(BLOCK^ -1);}
    if sup&2 {gbits=gbits&((SPRINT|PICK)^ -1);}
    next_vr=next_vr|gbits;
    next_vr=vr_bow_poll(observed,next_vr,
        (ctrl_trig_l || bare_trig_l) && !(sup&1),(ctrl_grab_l || bare_grab_l) && !(sup&1),
        (ctrl_trig_r || bare_trig_r) && !(sup&2),(ctrl_grab_r || bare_grab_r) && !(sup&2));
    // Both solo and network play derive sword attacks on the fixed clock.
    // The wand still uses trigger/pinch for fast shooting while keeping head look free.
    let tracked_melee=vr_hand_mode_r && observed && (sword(ability(observed)) || ability(observed)==SPEAR);
    let tracked_wand=vr_hand_mode_r && observed && ability(observed)==STAFF;
    if tracked_melee {
        next_vr=next_vr&((FIRE|THIRD|RELOAD)^ -1);
    }
    vr_held=next_vr;
    game_input_sample(input,held|next_vr);
    if vr_bow_aim_set && observed && (vr_bow_aim_x || vr_bow_aim_y || vr_bow_aim_z) {
        let fx=vr_bow_aim_x;let fy=vr_bow_aim_y;let fz=vr_bow_aim_z;
        let h=as_max(1,render_root(fx*fx+fz*fz));
        let hy=(vr_playspace_yaw+angle_toward(fx,-fz)+360000)%360000;
        let hp=angle_toward(fy,h);
        mouse_x=mouse_x+angle_delta(hy,load64(observed+YAW));
        mouse_y=mouse_y+(hp-load64(observed+PITCH));
    }else if !(tracked_melee || tracked_wand) && vr_hand_mode_r>0 && observed && (load64(vr_hand_basis+72) || load64(vr_hand_basis+80) || load64(vr_hand_basis+88)) {
        let fx=load64(vr_hand_basis+72);let fy=load64(vr_hand_basis+80);let fz=load64(vr_hand_basis+88);
        let h=as_max(1,render_root(fx*fx+fz*fz));
        let hy=(vr_playspace_yaw+angle_toward(fx,-fz)+360000)%360000;
        let hp=angle_toward(fy,h);
        mouse_x=mouse_x+angle_delta(hy,load64(observed+YAW));
        mouse_y=mouse_y+(hp-load64(observed+PITCH));
    }else if vr_has_head && observed && (load64(vr_view_basis) || load64(vr_view_basis+16)) {
        let fx=load64(vr_view_basis);let fy=load64(vr_view_basis+8);let fz=load64(vr_view_basis+16);
        let h=as_max(1,render_root(fx*fx+fz*fz));
        let hy=angle_toward(fx,-fz);let hp=angle_toward(fy,h);
        mouse_x=mouse_x+angle_delta(hy,load64(observed+YAW));
        mouse_y=mouse_y+(hp-load64(observed+PITCH));
    }
    return 1;
}
