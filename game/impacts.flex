import "injuries.flex";

// One fall slot per seat shares the static-world solver. A frozen fall
// supplies the initial poses of loose ice on every peer. After the match
// the presentation clock can only animate the finished scene.
global impacts=0;
global contact_marks=0;
global impact_extra=0;
global impact_finish_last=0;
global impact_fraction=0;
global impact_duration=120;
// Per seat, a 136-byte header, a 56-byte swept character, then eight
// (timestamp, incoming x, incoming z, health lost) samples. Follow with
// four contact fields and 17 indices into the loose bodies (injuries.flex),
// the wall normal and eight samples of the firebolt flight path.
global KO_NORMAL=616;
global KO_TRAIL=640;
global impact_stride=832;
global KO_BORN=0;
global KO_SPELL=8;
global KO_DX=16;
global KO_DZ=24;
global KO_LAND=32;
global KO_FLOOR=40;
global KO_WALL=64;
global KO_CONTACT=72;
global KO_VX=96;
global KO_VZ=104;
global KO_OWNER=112;
global HIT_CONFIRM=120;
global HIT_NEXT=128;
global KO_BODY=136;
global HIT_HISTORY=192;
global hit_samples=8;
global hit_stride=32;

fn fire_path(c,age) {return c+KO_TRAIL+(age%8)*24;}
fn impact_stamp() {return tick+1+impact_extra;}
// The simulation no longer counts down hit markers or sparks after a
// decisive hit. Let their light and geometry expire together on screen.
fn paused_turns() {
    if round_wait {return duel_pause-round_wait;}
    return impact_extra;
}
fn spark_life(s) {return as_max(0,load64(s)-paused_turns());}
fn reaction(p) {return impacts+seat(p)*impact_stride;}
fn fall_slot(id) {return max_fighters+corpse_max+id;}
fn fall_rig(p) {return ragdoll(fall_slot(seat(p)));}
fn clear_impacts() {
    impact_extra=0;impact_finish_last=0;impact_fraction=0;
    if impacts {
        bytes_fill(impacts,0,max_fighters*impact_stride);
        bytes_fill(contact_marks,0,32*32);
    }
}
fn init_impacts() {
    if impacts {return 0;}
    impacts=alloc(max_fighters*impact_stride);
    contact_marks=alloc(32*32);
    clear_impacts();return 1;
}
fn forget_impact(p) {
    if impacts {bytes_fill(reaction(p),0,impact_stride);}
}
fn fall_age(p) {
    if !impacts {return -1;}
    let c=reaction(p);let start=load64(c+KO_BORN);
    if !start || load64(c+KO_OWNER)!=actor_address(seat(p)) || living(p) {return -1;}
    return impact_stamp()-start;
}
fn fallen(p) {
    let age=fall_age(p);
    return age>=0 && age<impact_duration;
}
fn watching_fall(p) {
    let age=fall_age(p);
    if age<0 || age>=72 {return 0;}
    let land=load64(reaction(p)+KO_LAND);
    if load64(reaction(p)+KO_SHATTER) {land=load64(reaction(p)+KO_SHATTER);}
    return age<48 || !land || impact_stamp()-land<15;
}
fn recent_fall() {
    if !impacts {return 0;}
    let i=0;
    while i<max_fighters {
        let c=reaction(actor(i));
        if load64(c+KO_BORN) {
            let age=fall_age(actor(i));
            if age>=0 && (age<54 || watching_fall(actor(i))) {return 1;}
        }
        i=i+1;
    }
    return 0;
}
// Once a result is authoritative the simulation stops. Run only the local
// bodies for the last two seconds. A paused replay contributes zero time.
fn finish_impacts(now,speed) {
    if !result || !impacts || impact_extra>=impact_duration {return 0;}
    if !impact_finish_last {
        if !speed || !recent_fall() {return 0;}
    }else {
        let elapsed=as_clamp(now+1-impact_finish_last,0,2000000);
        impact_fraction=impact_fraction+elapsed*60*speed;
        while impact_fraction>=1000000000 && impact_extra<impact_duration {
            impact_extra=impact_extra+1;impact_fraction=impact_fraction-1000000000;
            step_impacts();
        }
    }
    impact_finish_last=now+1;
    return recent_fall();
}
fn fall_break(c) {
    if load64(c+KO_SHATTER) {return load64(c+KO_SHATTER);}
    let wall=load64(c+KO_WALL);let land=load64(c+KO_LAND);
    if wall && (!land || wall<land) {return wall;}
    return land;
}
// The arena's spark slots are part of old recordings. Keep the extra
// direction and time for their rendering in a parallel, transient buffer.
fn contact_mark(hit) {return contact_marks+(hit-sparks)/spark_bytes*32;}
fn mark_contact(hit,p,dx,dz,force) {
    if species(p)!=WIZARD || force<=0 {return 0;}
    let m=contact_mark(hit);
    store64(m,impact_stamp());store64(m+8,dx);store64(m+16,dz);store64(m+24,force);
}
fn start_fall(p,spell,dx,dy,dz,falling,iced) {
    let id=seat(p);let c=reaction(p);let r=fall_rig(p);
    let yaw=load64(p+YAW);
    if falling {yaw=game_ragdoll_yaw(ragdoll(id));}
    else if iced && ice_physics && load64(p+ICE_POSE) {yaw=load64(p+ICE_YAW);}
    let body=game_place(c+KO_BODY,game_x(p),game_y(p),game_z(p));
    store64(body+24,320);store64(body+32,640);
    if !game_ragdoll_attach(r,body,c+KO_VX,c+KO_VZ,yaw,1000) {return 0;}
    if falling {
        // set_health released the live handle, but its final joint sample
        // is still intact. A killing hit must not stand a prone wizard up.
        bytes_copy(r,ragdoll(id),game_ragdoll_pose_bytes());
    }else if load64(p+STANCE) {rag_stance(r,p);}
    else {
        let rest=game_ragdoll_rest(r);let stride=0;let air= !game_grounded(p);
        if air {stride=153;}
        else if load64(p+HELD)&15 {stride=render__sin(load64(p+WALK))/3220;}
        let s= -1;
        while s<=1 {
            let leg=game_ragdoll_knee(rest,s);let lift=0;
            if air {lift=125+s*65;}
            game_vector(leg,s*114,461+lift/2,stride*s/2-57);
            game_vector(leg+24,s*144,94+lift,stride*s);
            s=s+2;
        }
        let k=ability(p);
        if k==PULSE || k==REPLAY || k==ARC {
            game_vector(game_ragdoll_elbow(rest,1),353,1128,-149);
            game_vector(game_ragdoll_hand(rest,1),265,1311,-354);
        }
        game_ragdoll_pose(r);
    }
    let push=94;let up=28;let spin=1150;
    if spell==ARC {push=155;up=55;spin=920;}
    else if spell==FLAME_JET {push=78;up=21;spin=940;}
    else if spell==CAST_FLAME {push=462;up=182;spin=1880;}
    else if hot_shot(spell) {push=255;up=115;spin=1370;}
    else if spell==GRAVITY || spell==LEVITATE || spell==STAFF {push=215;up=98;spin=1300;}
    store64(c+KO_DIRECT,iced && spell==FROST);
    if iced {spell=FROST;spin=540;}
    let vx=load64(p+VX);let vz=load64(p+VZ);
    if ice_physics && !falling {vx=vx+load64(p+SKATE_X);vz=vz+load64(p+SKATE_Z);}
    vx=dx*push/1000+as_clamp(vx,-290,290)*38/100;
    vz=dz*push/1000+as_clamp(vz,-290,290)*38/100;
    // Damage directly overhead or underfoot has no horizontal vector.
    // Buckle over one shoulder instead of balancing on a vertical spine.
    if game_abs(vx)+game_abs(vz)<22 {
        vx=vx+render__cos(yaw)*32/1000000+render__sin(yaw)*44/1000000;
        vz=vz+render__sin(yaw)*32/1000000-render__cos(yaw)*44/1000000;
    }
    let vy=up+as_clamp(load64(p+40)*46/100,-88,70)+dy*push/2400;
    if !game_ragdoll_launch_spin(r,vx,vy,vz,spin) {return 0;}
    store64(c+KO_OWNER,actor_address(id));store64(c+KO_BORN,impact_stamp());
    store64(c+KO_DX,dx);store64(c+KO_DZ,dz);store64(c+KO_SPELL,spell);
    store64(c+KO_LAND,0);store64(c+KO_WALL,0);
    return 1;
}
// Use the incoming motion, even for a reflected bolt or thrown rubble.
// Melee and scripted hits without a vector fall back to the source position.
fn record_impact(p,attacker,killed,lost,falling,iced,spell,dx,dy,dz) {
    if attacker>=0 {
        let a=actor(attacker);
        if killed && hostile(a,p) {store64(reaction(a)+HIT_CONFIRM,impact_stamp());}
        if !(dx || dy || dz) {dx=game_x(p)-game_x(a);dz=game_z(p)-game_z(a);}
    }
    if species(p)!=WIZARD {return 0;}
    let norm=as_max(1,render_root(dist2(dx,dz)+dy*dy));
    dx=dx*1000/norm;dy=dy*1000/norm;dz=dz*1000/norm;
    let c=reaction(p);let i=load64(c+HIT_NEXT);
    let h=c+HIT_HISTORY+i*hit_stride;
    store64(h,impact_stamp());store64(h+8,dx);store64(h+16,dz);store64(h+24,lost);
    store64(c+HIT_NEXT,(i+1)%hit_samples);
    if killed {start_fall(p,spell,dx,dy,dz,falling,iced);}
    return 1;
}
fn step_fall(p,c,age) {
    let frozen=load64(c+KO_SPELL)==FROST;
    if frozen && fall_break(c) {return 1;}
    if frozen && load64(c+KO_DIRECT) {return shattered_ice(p,c,fall_rig(p));}
    let r=fall_rig(p);let b=game_ragdoll_character(r);
    let x=game_x(b);let z=game_z(b);let vy=load64(b+40);
    let vx=load64(c+KO_VX);let vz=load64(c+KO_VZ);
    if load64(c+KO_SPELL)==CAST_FLAME && age<=56 {
        bytes_copy(fire_path(c,age),game_ragdoll_chest(r),24);
    }
    if !game_ragdoll_step_visual(ragdolls,fall_slot(seat(p))) {
        store64(c+KO_BORN,0);return 0;
    }
    let mx=game_x(b)-x;let mz=game_z(b)-z;
    // Compare the displacement with the solver's requested velocity for
    // this tick. Floor friction alone must never trigger a wall contact.
    if !load64(c+KO_WALL) && ((mx!=vx && game_abs(vx)>24) || (mz!=vz && game_abs(vz)>24)) {
        store64(c+KO_WALL,impact_stamp());
        let cx=game_x(r);let cz=game_z(r);let force=0;
        if mx!=vx {cx=cx+load64(b+24)*((vx>0)-(vx<0));force=game_abs(vx);}
        if mz!=vz {cz=cz+load64(b+24)*((vz>0)-(vz<0));force=as_max(force,game_abs(vz));}
        game_vector(c+KO_NORMAL,game_x(r)-cx,0,game_z(r)-cz);
        let pt=game_vector(c+KO_CONTACT,cx,game_y(r),cz);
        store64(c+KO_FORCE,force);
        sfx_emit(SFX_ROCK,game_x(pt),game_y(pt),game_z(pt),as_min(1260,680+force*2),780,4,seat(p));
        if force>200 {sfx_emit(SFX_HIT,cx,game_y(pt),cz,1090,650,5,seat(p));}
        if frozen {return shattered_ice(p,c,r);}
    }
    if !load64(c+KO_LAND) && game_grounded(b) && age>=8 &&
        (game_y(game_ragdoll_chest(r))<game_y(b)+290 || age>=26) {
        store64(c+KO_LAND,impact_stamp());bytes_copy(c+KO_FLOOR,b,24);
        let power=as_min(1250,785+as_max(0,-vy)*3);
        sfx_emit(SFX_LAND,game_x(b),game_y(b)+225,game_z(b),power,1000,5,seat(p));
        if frozen {shattered_ice(p,c,r);}
    }
}
fn step_impacts() {
    if !impacts {return 0;}
    // The match no longer ticks loose drops on the scoreboard or in the
    // duel break. Advance their local motion on the same clock as the body.
    let tail=impact_extra || (round_wait && round_wait<duel_pause);
    if tail {blood_tick();}
    if tail || !loose_enabled {step_wizard_pieces();}
    let id=0;
    while id<max_fighters {
        let p=actor(id);let c=reaction(p);
        if load64(c+KO_BORN) {
            let age=fall_age(p);
            if age<0 || age>=impact_duration {store64(c+KO_BORN,0);}
            // Hold one frame of contact without pausing any player's input.
            else if age>1 {step_fall(p,c,age);}
        }
        id=id+1;
    }
}
