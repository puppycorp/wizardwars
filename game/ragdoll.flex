import "blade.flex";
import "../flexscript/libs/game/ragdoll-platform.flex";

// The SDK owns each body and advances the same character used by walking.
// Match code supplies the stance, animated impact pose and combat rules.
global ragdolls=0;
global rag_socket=0;
global wizard_mass=0;
fn ragdoll_init() {
    // Live knockdowns, severed orcs, then cosmetic wizard falls. The
    // latter own their controllers and never borrow a Fighter's velocity.
    ragdolls=game_ragdolls_with_props(max_fighters+corpse_max+max_fighters,solids,128+loot_max);
    require(game_ragdoll_limits(ragdolls,12,11000) && game_ragdoll_bind(ragdolls),"Ragdoll world");
    rag_socket=alloc(24);
    // The standing controller carries the same mass as the ten dynamic
    // links in the SDK rig. Link zero is the kinematic hip anchor.
    wizard_mass=0;
    let i=1;
    while i<game_ragdoll_pose_bytes()/24 {wizard_mass=wizard_mass+game_rag__mass(i);i=i+1;}
}
fn ragdoll(id) {return game_ragdoll(ragdolls,id);}
fn rag_scale(p) {
    if species(p)==WIZARD {return 1000;}
    return load64(p+32)*1000/1800;
}
fn rag_brute(p) {return species(p)==TROLL || species(p)==ZOMBIE;}

// Customize the default upright rig in local model space. The same offsets
// define the recovery target even if the player turns while knocked down.
fn rag_stance(r,p) {
    let pose=game_ragdoll_rest(r);let stance=load64(p+STANCE);
    if !stance && !rag_brute(p) {return 1;}
    if rag_brute(p) {
        game_ragdoll_limbs(r,215,305,578,145,310,540);
        let s= -1;
        while s<=1 {
            let arm=game_ragdoll_elbow(pose,s);
            game_vector(arm,s*411,1250+s*26,118);
            game_vector(arm+24,s*465,699+s*95,-55-s*221);
            s=s+2;
        }
    }
    let i=0;
    while i<11 {
        let v=game_ragdoll_joint(pose,i);
        if stance==1 {
            if i<3 || (i-3)%4<2 {store64(v+8,game_y(v)-466);}
            else if (i-3)%4==2 {game_vector(v,game_x(v),game_y(v)-233,game_z(v)-233);}
        }else if stance==2 {
            game_vector(v,game_x(v),327+game_z(v),870-game_y(v));
        }
        i=i+1;
    }
    return game_ragdoll_pose(r);
}
fn rag_orc_point(out,p,size,sn,cs,x,y,z) {
    game_vector(out,game_x(p)+(cs*x-sn*z)*size/1000000000,game_y(p)+y*size/1000,
        game_z(p)+(sn*x+cs*z)*size/1000000000);
}
// Seed the loose arms from the loaded, raised and impact poses of the
// orc clips. Once hit, no animation keys drive the flying limbs.
fn rag_orc_load(r,p,style,age) {
    let sn=render__sin(game_ragdoll_yaw(r));let cs=render__cos(game_ragdoll_yaw(r));let size=rag_scale(p);
    let s= -1;
    while s<=1 {
        let arm=game_ragdoll_elbow(r,s);
        if style==1 {
            let weight=ease_ticks(age,12)-ease_ticks(age-55,32);
            let lift=ease_ticks(age-12,21);let slam=ease_ticks(age-36,9);
            rag_orc_point(rag_socket,p,size,sn,cs,s*(448-lift*115/1000),
                1196+lift*446/1000-slam*961/1000,-304+lift*317/1000-slam*949/1000);
            game_ragdoll_mix(arm,rag_socket,weight);
            rag_orc_point(rag_socket,p,size,sn,cs,s*(248-lift*118/1000),
                1056+lift*1176/1000-slam*2100/1000,-879+lift*887/1000-slam*1158/1000);
            game_ragdoll_mix(arm+24,rag_socket,weight);
        }else {
            let weight=ease_ticks(age,25)-ease_ticks(age-44,25);
            let swing=ease_ticks(age-27,17);
            let x=382-swing*220/1000;let z=80-swing*253/1000;
            let u=47-swing*122/1000;let v=1299-swing*729/1000;let w= -439+swing*210/1000;
            if s<0 {
                x= -382+swing*412/1000;z= -86-swing*108/1000;
                u= -904+swing*1511/1000;v=1317-swing*233/1000;w= -416+swing*343/1000;
            }
            rag_orc_point(rag_socket,p,size,sn,cs,x,1225,z);game_ragdoll_mix(arm,rag_socket,weight);
            rag_orc_point(rag_socket,p,size,sn,cs,u,v,w);game_ragdoll_mix(arm+24,rag_socket,weight);
        }
        s=s+2;
    }
}
// Capture before the Fighter interrupts its sword or slam. A second hit
// skips this hook, so the launch carries the current pose into the next arc.
fn host_fall_pose(id) {
    let p=actor(id);let r=ragdoll(id);
    if !game_ragdoll_attach(r,p,p+VX,p+VZ,load64(p+YAW),rag_scale(p)) || !rag_stance(r,p) {return 0;}
    if species(p)==TROLL && actor_windup(id) {rag_orc_load(r,p,actor_heavy(id),actor_windup(id));}
    if actor_frame(id) {bytes_copy(game_ragdoll_hand(r,1),blade_at(id,0),24);settle_cuts(p);}
    return 1;
}
fn wand_impact(p,dx,dy,dz) {
    if !actor_topple(actor_address(seat(p)),dx,dy,dz) {return 0;}
    if rules==CTF {ctf_drop_flag(p,0);}
    release_grab(p);store64(p+ROPE,0);store64(p+CHARGE,0);
    store64(p+CHANNEL,0);store64(p+CAST,0);store64(p+HELD,0);
    if range2(p,self())<625000000 {sounds=sounds|32768;}
    return 1;
}
fn host_yaw(id) {return load64(actor(id)+YAW);}
// Stage nearby loose objects in stable handle order. Each participant gets
// a contact impulse here and its usual swept move later in the same tick.
fn host_fall_objects(id) {
    let r=ragdoll(id);let reach=game_ragdoll_scale(r)*2+600;
    let handle= -loot_max;
    while handle<=128 {
        let q=0;
        if handle<0 && load64(pickup(-handle-1)) {q=loot_body(-handle-1);}
        if handle>0 && load64(chunk(handle-1)+64) {q=chunk(handle-1);}
        if q && !load64(grab_owner(handle)) && game_abs(game_x(q)-game_x(r))<=reach &&
           game_abs(game_z(q)-game_z(r))<=reach && game_y(q)<=game_y(r)+reach &&
           game_y(q)+load64(q+32)>=game_y(r)-reach {
            if !game_ragdoll_prop(ragdolls,q,q+72,q+80,grab_mass(handle)) {return 0;}
        }
        handle=handle+1;
    }
    return 1;
}
fn host_fall_result(id,impact) {
    let p=actor(id);
    if impact && range2(p,self())<400000000 {sounds=sounds|65536;}
    if species(p)==SPIDER || species(p)==CREEP {bounds(p);}
    else {game_ragdoll_bounds(p+BOX,ragdoll(id));}
    return 1;
}
