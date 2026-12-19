import "hand-input.flex";
import "mouse-blade.flex";

// Confirmed sword input belongs to a fighter, including its previous wrist,
// tip and edge. The display, dedicated host and remote viewers run the same
// gesture test. No hit, world position or target is supplied by a client.
global tracking=0;
global tracking_bytes=504;
global T_KIND=8;
global T_MODE=16;
global T_SPEED=24;
global T_COOL=32;
global T_HAND=40;
global T_TIP=64;
global T_BLADE=88;
global T_YAW=248;
global T_COUNT=256;
global T_HISTORY=264;
global hand_commands=0;
global hand_outbox=0;
global hand_sent=0;
global hand_ready=0;
global hand_pose=0;
global hand_bytes=24;
// Set only while drawing a guest frame. Simulation queries always use
// hand_state, including when a client replays a confirmed turn.
global view_hands=0;
fn tracking_init() {
    tracking=alloc(max_players*tracking_bytes);
    hand_commands=alloc(max_players*hand_bytes);
    hand_outbox=alloc(8*hand_bytes);hand_pose=alloc(96);
}
fn hand_command(id) {return hand_commands+id*hand_bytes;}
fn hand_state(id) {return tracking+id*tracking_bytes;}
fn tracked_speed(p) {return load64(hand_state(seat(p))+T_SPEED);}
fn vr_blade_direct(p) {
    let i=seat(p);
    if !player_present(i) {return 0;}
    let state=hand_state(i);
    return load64(state) && load64(state)==actor_address(i) && load64(state+T_KIND)==ability(p);
}
fn stop_tracking(p) {
    let id=seat(p);
    if id<0 || id>=max_players {return 0;}
    let state=hand_state(id);
    if load64(state) {
        if actor_address(id)==load64(state) && actor_frame(id) {cancel_blade(p);}
        bytes_fill(state,0,tracking_bytes);
    }
}
fn tracked_blade(p) {return hand_state(seat(p))+T_BLADE;}
fn display_hand(p) {
    let id=seat(p);
    if !player_present(id) {return 0;}
    let state=hand_state(id);
    if view_hands {state=view_hands+id*tracking_bytes;}
    if load64(state)==actor_address(id) && load64(state+T_KIND)==ability(p) {return state;}
    return 0;
}
// Place a grip without running gesture recognition. The client can draw
// a queued pose at the predicted eye without advancing the combat clock.
fn place_grip(b,x,y,z,k,rp,rb,yaw) {
    let sn=render__sin(yaw);let cs=render__cos(yaw);
    let hx=game_x(rp);let hy=game_y(rp);let hz=game_z(rp);
    let fx=game_x(rb);let fy=game_y(rb);let fz=game_z(rb);
    let ux=game_x(rb+48);let uy=game_y(rb+48);let uz=game_z(rb+48);
    game_vector(b,x+(hx*cs-hz*sn)/1000000,y+hy,z+(hx*sn+hz*cs)/1000000);
    game_vector(b+B_AXIS,(fx*cs-fz*sn)/1000000,fy,(fx*sn+fz*cs)/1000000);
    game_vector(b+B_EDGE,(ux*cs-uz*sn)/1000000,uy,(ux*sn+uz*cs)/1000000);
    return blade_geometry(k,b);
}
fn record_hand(state,b) {
    let count=load64(state+T_COUNT);let history=state+T_HISTORY;
    let i=as_min(count,blade_history-1);
    while i>0 {
        bytes_copy(history+i*48,history+(i-1)*48,48);
        i=i-1;
    }
    bytes_copy(history,b+B_MID,48);
    if count<blade_history {store64(state+T_COUNT,count+1);}
}
// Gestures are read before movement. Translate the confirmed grip and the
// newest trail sample to the same eye position that the renderer will use.
// A stance snap must not sweep the entire distance to the new eye height.
fn shift_grip(state,dx,dy,dz) {
    let b=state+T_BLADE;
    game_vector(b,game_x(b)+dx,game_y(b)+dy,game_z(b)+dz);
    blade_geometry(load64(state+T_KIND),b);
    bytes_copy(state+T_HISTORY,b+B_MID,48);
}
fn move_grip(p,dx,dy,dz) {
    if !(dx || dy || dz) {return 0;}
    let state=hand_state(seat(p));
    shift_grip(state,dx,dy,dz);
    if dist2(dx,dz)+dy*dy>500*500 {
        cancel_blade(p);store64(state+T_SPEED,0);store64(state+T_COUNT,1);
        bytes_copy(blade_at(seat(p),0),state+T_BLADE,blade_stride);
    }
}
fn pull_blade(p,axis) {
    let owner=seat(p)+1;let i=0;
    while i<max_fighters {
        let q=actor(i);
        if living(q) && hostile(p,q) {
            let imp=load64(q+IMPALE);
            if (imp&65535)>0 && ((imp>>16)&255)==owner {
                store64(q+IMPALE,0);
                let dance=death_frame(q);let vx= -game_x(axis)/12000;let vz= -game_z(axis)/12000;
                blood_spray(game_x(q),game_y(q)+((imp>>24)&65535),game_z(q),species(q),vx,-game_y(axis)/12000,vz,12);
                if hurt_player(q,p,18) && !living(q) && rag_brute(q) {
                    spawn_corpse(q,load64(q+SEVERED),dance,vx,vz);
                }
                if range2(p,self())<324000000 {sounds=sounds|2048;}
            }
        }
        i=i+1;
    }
}
// Wrist and tip velocity in tracking space drive the gesture. Walking,
// being pushed, or turning the view alone cannot start a damaging stroke.
fn track_sword(p,rp,rb,mode,yaw) {
    let id=seat(p);
    if !player_present(id) {return 0;}
    let state=hand_state(id);let k=ability(p);
    if !mode || !living(p) || stunned(p) || tumbling(p) || !(sword(k) || k==SPEAR || k==STAFF) {
        stop_tracking(p);return 0;
    }
    let hx=game_x(rp);let hy=game_y(rp);let hz=game_z(rp);
    let fx=game_x(rb);let fy=game_y(rb);let fz=game_z(rb);
    let ux=game_x(rb+48);let uy=game_y(rb+48);let uz=game_z(rb+48);
    if !(fx || fy || fz) || !(ux || uy || uz) {stop_tracking(p);return 0;}
    let length=1540;
    if k==METHUSELAH {length=1791;}else if k==SPEAR {length=2500;}else if k==STAFF {length=220;}
    let tx=hx+fx*length/1000000;let ty=hy+fy*length/1000000;let tz=hz+fz*length/1000000;
    let wrist=state+T_HAND;let tip=state+T_TIP;
    let dhx=hx-game_x(wrist);let dhy=hy-game_y(wrist);let dhz=hz-game_z(wrist);
    let dtx=tx-game_x(tip);let dty=ty-game_y(tip);let dtz=tz-game_z(tip);
    let speed=render_root(dtx*dtx+dty*dty+dtz*dtz);
    // Loss and reacquisition, a weapon change and an implausible jump
    // all need a fresh starting point. Never bridge the missing interval.
    let first= !vr_blade_direct(p) || load64(state+T_MODE)!=mode ||
        game_abs(angle_delta(yaw,load64(state+T_YAW)))>15000 ||
        dist2(dhx,dhz)+dhy*dhy>500*500 || speed>1300;
    if first {
        stop_tracking(p);
        if actor_frame(id) {cancel_blade(p);}
        clear_cuts(id);speed=0;
        store64(state,actor_address(id));store64(state+T_KIND,k);store64(state+T_MODE,mode);
    }
    game_vector(wrist,hx,hy,hz);game_vector(tip,tx,ty,tz);store64(state+T_SPEED,speed);
    store64(state+T_YAW,yaw);
    let b=place_grip(state+T_BLADE,game_x(p),eye(p),game_z(p),k,rp,rb,yaw);
    if first {bytes_copy(blade_at(id,0),b,blade_stride);}
    record_hand(state,b);
    let along_h=(dhx*fx+dhy*fy+dhz*fz)/1000000;
    if !first && mode!=HAND_MOUSE && sword(k) && along_h<= -20 {pull_blade(p,b+B_AXIS);}
    countdown(state+T_COOL);
    if k==STAFF {
        if !first && !load64(p+WAND_FLICK_CD) && speed>=32 {
            let power=1;if speed>=40 {power=2;}
            store64(p+WAND_FLICK,9);store64(p+WAND_FLICK_CD,22);
            store64(p+WAND_FLICK_POWER,power);store64(p+CAST,8);
        }
        return 0;
    }
    if mode==HAND_MOUSE {
        if !first && !load64(state+T_COOL) && sword(k) && speed>=52 {
            store64(state+T_COOL,10);return FIRE;
        }
        return 0;
    }
    if sword(k) && hy> -260 && hz< -200 && game_abs(fx)>550000 && speed<36 {return BLOCK;}
    if first || load64(state+T_COOL) {return 0;}
    let along_t=(dtx*fx+dty*fy+dtz*fz)/1000000;
    let lateral=render_root(as_max(0,speed*speed-along_t*along_t));
    if k==SPEAR {
        if (dhz<= -28 && -dhz>game_abs(dtx)) || (speed>=65 && dtz< -45) {
            store64(state+T_COOL,16);return FIRE;
        }
    }else if k==KATANA && dty<= -65 && (-dty)*10>game_abs(dtx)*12 && speed>=85 {
        store64(state+T_COOL,16);return THIRD;
    }else if along_h>=22 && along_t>=38 && along_t*10>=lateral*12 {
        store64(state+T_COOL,14);return RELOAD;
    }else if speed>=52 {
        store64(state+T_COOL,10);return FIRE;
    }
    return 0;
}
