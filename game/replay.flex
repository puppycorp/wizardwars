import "room.flex";

// WizardWars adapter for the portable Flexscript replay engine (FXRP v1).
// Records accepted simulation commands, optional tracked hand poses, and
// periodic state checksums so any solo, VR, or LAN match can be replayed,
// scrubbed, slowed down, stepped tick-by-tick, or viewed in God mode.
global REPLAY_CAM_PLAYER=0;
global REPLAY_CAM_GOD=1;
global REPLAY_CAM_OVERHEAD=2;
global protocol_instant_frost=0x575A575300000012;
global protocol_flat_vault=0x575A575300000013;
global protocol_two_storey=0x575A575300000014;
global protocol_first_cuts=0x575A575300000015;
global protocol_pillars=0x575A575300000016;
global protocol_ctf=0x575A575300000017;
global protocol_fire=0x575A575300000018;
global protocol_ice=0x575A575300000019;
global protocol_finishers=0x575A57530000001A;

global replay_record_path=0;
global replay_rec=0;
global replay_saved=0;
global replay_scratch=0;

global replay_path=0;
global replay_playing=0;
global replay_player=0;
global replay_buf=0;
global replay_names=0;
global replay_seed=0;
global replay_desync=0;
global replay_phase=0;
global replay_hud=1;
global replay_cam=0;
global replay_cam_override= -1;
global replay_seat=0;
global replay_freecam=0;
global replay_cam_tmp=0;
global replay_overhead_zoom=18500;
global replay_floor=0;
global replay_pan_x=0;
global replay_pan_z=0;
global replay_pan_last= -1;
global replay_move_mask=0;
global replay_vert_mask=0;
global replay_boost=0;
global replay_looking=0;
global replay_scrubbing=0;
global replay_bar_x=0;
global replay_bar_y=0;
global replay_bar_w=0;
global replay_bar_h=56;
global replay_track_x=0;
global replay_track_w=0;

fn replay_init_buffers() {
    if !replay_scratch {
        replay_scratch=alloc(512);
        replay_names=alloc(max_players*16);
        replay_cam_tmp=alloc(24);
    }
    bytes_fill(replay_names,0,max_players*16);
}
fn replay_name(i) {
    if !replay_names || i<0 || i>=max_players {return "";}
    return replay_names+i*16;
}
fn replay_start_recording() {
    if !replay_record_path || replay_playing {return 0;}
    replay_init_buffers();
    bytes_fill(replay_scratch,0,136);
    store64(replay_scratch,match_code(rules,arena_id));
    store64(replay_scratch+8,seed);
    store64(replay_scratch+16,humans);
    store64(replay_scratch+24,party_builds);
    store64(replay_scratch+32,start_slot);
    store64(replay_scratch+40,local_id);
    store64(replay_scratch+48,build);
    let i=0;
    while i<humans {
        let name=0;
        if room_names && humans>1 {name=load64(room_name(i));}
        else if !i && nickname {name=load64(nickname);}
        store64(replay_scratch+56+i*8,name);
        i=i+1;
    }
    replay_rec=game_replay_recorder(protocol,60,replay_scratch,136,4194304);
    replay_saved=0;
    return replay_rec!=0;
}
fn replay_record_tick() {
    if !replay_rec || replay_playing {return 0;}
    let hand_mask=0;
    let i=0;
    while i<humans {
        if player_present(i) && load64(hand_command(i)) {hand_mask=hand_mask|(1<<i);}
        i=i+1;
    }
    store64(replay_scratch,departed|(hand_mask<<16));
    let at=8;
    i=0;
    while i<humans {
        if player_present(i) {
            let c=command(i);
            let flags=load64(c)|(load64(c+8)<<20)|(load64(c+32)<<40)|(i<<45);
            let value=(load64(c+16)+360000)|((load64(c+24)+180000)<<20);
            store64(replay_scratch+at,flags);
            store64(replay_scratch+at+8,value);
            at=at+16;
            if hand_mask&(1<<i) {
                bytes_copy(replay_scratch+at,hand_command(i),hand_bytes);
                at=at+hand_bytes;
            }
        }
        i=i+1;
    }
    let rflags=0;let digest=0;
    if tick%60==0 || result {rflags=GAME_REPLAY_CHECK;digest=checksum();}
    return game_replay_write(replay_rec,replay_scratch,at,rflags,digest);
}
fn replay_load_buffer(buf,size) {
    let p=game_replay_open(buf,size,protocol);
    if !p {p=game_replay_open(buf,size,protocol_finishers);}
    if !p {p=game_replay_open(buf,size,protocol_ice);}
    if !p {p=game_replay_open(buf,size,protocol_fire);}
    if !p {p=game_replay_open(buf,size,protocol_ctf);}
    if !p {p=game_replay_open(buf,size,protocol_pillars);}
    if !p {p=game_replay_open(buf,size,protocol_first_cuts);}
    if !p {p=game_replay_open(buf,size,protocol_two_storey);}
    if !p {p=game_replay_open(buf,size,protocol_flat_vault);}
    // Pre-bolt recordings encode the same controls but resolve Frost on cast.
    if !p {p=game_replay_open(buf,size,protocol_instant_frost);}
    if !p || game_replay_hz(p)!=60 || game_replay_header_bytes(p)!=136 {return 0;}
    let h=game_replay_header(p);
    let m=load64(h)&255;let arena=load64(h)>>8;
    let s=load64(h+8);
    let count=load64(h+16);
    let builds=load64(h+24);
    let slot=load64(h+32);
    let me=load64(h+40);
    let cls=load64(h+48);
    if !valid_arena(m,arena) || (arena && game_replay_protocol(p)==protocol_instant_frost) ||
        ((m==CTF || arena==MINISTRY) && game_replay_protocol(p)!=protocol && game_replay_protocol(p)!=protocol_finishers &&
            game_replay_protocol(p)!=protocol_ice &&
            game_replay_protocol(p)!=protocol_fire && game_replay_protocol(p)!=protocol_ctf) ||
        s<0 || s>4294967295 || count<1 || count>player_limit(m) ||
        me<0 || me>=count || cls<0 || cls>2 || slot<1 || slot>max_slots {return 0;}
    let i=0;
    while i<count {
        if ((builds>>(2*i))&3)>2 || !valid_name(load64(h+56+i*8)) {return 0;}
        i=i+1;
    }
    replay_init_buffers();
    replay_player=p;
    rules=m;arena_id=arena;replay_seed=s;humans=count;party_builds=builds;
    start_slot=slot;local_id=me;build=cls;
    i=0;
    while i<max_players {
        store64(replay_name(i),load64(h+56+i*8));
        i=i+1;
    }
    replay_playing=1;
    replay_seat=local_id;
    replay_hud=1;
    replay_desync=0;
    replay_floor=0;
    replay_overhead_zoom=18500;
    if arena_id==VAULT {replay_overhead_zoom=26500;}
    if arena_id==MINISTRY {replay_overhead_zoom=56000;}
    replay_pan_x=0;replay_pan_z=0;replay_pan_last= -1;
    replay_move_mask=0;replay_vert_mask=0;replay_boost=0;
    replay_looking=0;replay_scrubbing=0;
    replay_cam=REPLAY_CAM_PLAYER;
    if replay_cam_override>=0 {replay_cam=replay_cam_override;}
    restart(replay_seed);
    if arena_id==VAULT && vault_upstairs {replay_overhead_zoom=29200;}
    replay_freecam=game_freecam(0,12000,18000,0,-28000,14000);
    replay_phase=0;
    return 1;
}
fn replay_apply_tick(index) {
    let data=game_replay_tick_data(replay_player,index);
    let n=game_replay_tick_bytes(replay_player,index);
    if !data || n<8 {
        if !replay_desync {replay_desync=tick+1;}
        return 0;
    }
    let meta=load64(data);
    let rec_departed=meta&65535;
    let hand_mask=(meta>>16)&65535;
    let i=0;
    while i<humans {
        if (rec_departed&(1<<i)) && player_present(i) {leave_turn(i);}
        i=i+1;
    }
    let at=8;
    i=0;
    while i<humans {
        if player_present(i) {
            if at+16>n {
                if !replay_desync {replay_desync=tick+1;}
                return 0;
            }
            let flags=load64(data+at);
            let value=load64(data+at+8);
            at=at+16;
            let c=command(i);
            write_command(c,flags&1048575,(flags>>20)&1048575,(value&1048575)-360000,
                (value>>20)-180000,(flags>>40)&31);
            if !valid_command(c) {
                if !replay_desync {replay_desync=tick+1;}
                return 0;
            }
            if hand_mask&(1<<i) {
                if at+hand_bytes>n {
                    if !replay_desync {replay_desync=tick+1;}
                    return 0;
                }
                bytes_copy(hand_command(i),data+at,hand_bytes);
                at=at+hand_bytes;
            }else {store64(hand_command(i),0);}
        }
        i=i+1;
    }
    step_pair();
    if game_replay_tick_has_check(replay_player,index) &&
        checksum()!=game_replay_tick_checksum(replay_player,index) && !replay_desync {
        replay_desync=tick;
    }
    return 1;
}
fn replay_seek(target) {
    if !replay_player {return 0;}
    target=as_clamp(target,0,game_replay_ticks(replay_player));
    let plan=game_replay_seek_plan(replay_player,target);
    // A seek addresses the recorded tick, even if a final fall has since
    // played out on the presentation clock.
    if plan==1 || impact_extra {
        restart(replay_seed);
        game_replay_set_cursor(replay_player,0);
    }
    while game_replay_cursor(replay_player)<target {
        let cur=game_replay_cursor(replay_player);
        replay_apply_tick(cur);
        game_replay_commit(replay_player);
        sfx_pending=0;
    }
    sfx_clear();impact_finish_last=0;impact_fraction=0;
    game_replay_set_cursor(replay_player,target);
    replay_phase=0;
    return target;
}
fn replay_wizard_seat(seat_idx) {
    if seat_idx<0 || seat_idx>=max_fighters {return 0;}
    if seat_idx<humans {return 1;}
    if species(actor(seat_idx))!=WIZARD {return 0;}
    return rules==DUEL || rules==ROYALE || rules==MOBA || rules==CTF;
}
fn replay_cycle_seat() {
    let i=1;
    while i<=max_fighters {
        let idx=(replay_seat+i)%max_fighters;
        if replay_wizard_seat(idx) && living(actor(idx)) {replay_seat=idx;return idx;}
        i=i+1;
    }
    i=1;
    while i<=max_fighters {
        let idx=(replay_seat+i)%max_fighters;
        if replay_wizard_seat(idx) {replay_seat=idx;return idx;}
        i=i+1;
    }
    return replay_seat;
}
fn replay_focus_god() {
    let p=actor(as_clamp(replay_seat,0,max_fighters-1));
    let yaw=load64(p+YAW);
    let x=game_x(p)-render__sin(yaw)*9000/1000000;
    let y=as_max(3200,eye(p)+4200);
    let z=game_z(p)+render__cos(yaw)*9000/1000000;
    game_freecam_set(replay_freecam,x,y,z,yaw,-24000);
    game_freecam_reset_time(replay_freecam);
}
fn replay_enter_god_at(x,y,z) {
    if replay_cam!=REPLAY_CAM_GOD {
        if x || y || z {
            let p=actor(as_clamp(replay_seat,0,max_fighters-1));
            let yaw=load64(p+YAW);
            let ny=as_max(2800,y+1800);
            game_freecam_set(replay_freecam,x,ny,z,yaw,-18000);
        }else {replay_focus_god();}
        game_freecam_reset_time(replay_freecam);
        replay_cam=REPLAY_CAM_GOD;
    }
    return 1;
}
fn replay_enter_god() {return replay_enter_god_at(0,0,0);}
fn replay_enter_overhead() {
    replay_pan_x=0;replay_pan_z=0;replay_pan_last= -1;
    replay_floor=0;
    replay_looking=0;
    replay_cam=REPLAY_CAM_OVERHEAD;
    return 1;
}
fn replay_stop_look() {
    replay_looking=0;
}
fn replay_layout(view_w,view_h) {
    replay_bar_w=as_min(960,view_w-48);
    replay_bar_x=(view_w-replay_bar_w)/2;
    replay_bar_h=56;
    if replay_cam==REPLAY_CAM_PLAYER {replay_bar_y=view_h-144;}
    else {replay_bar_y=view_h-68;}
    replay_track_x=replay_bar_x+186;
    replay_track_w=as_max(120,replay_bar_w-436);
}
fn replay_speed_text(idx) {
    if idx<=0 {return "0.1x";}
    if idx==1 {return "0.25x";}
    if idx==2 {return "0.5x";}
    if idx==3 {return "1x";}
    if idx==4 {return "2x";}
    if idx==5 {return "4x";}
    return "8x";
}
fn replay_scrub_to(hx) {
    let total=game_replay_ticks(replay_player);
    let rel=as_clamp(hx-replay_track_x,0,replay_track_w);
    let target=rel*total/as_max(1,replay_track_w);
    replay_seek(target);
}
fn replay_advance(now) {
    if !replay_player {return 0;}
    let ud=((replay_vert_mask&1)!=0)-((replay_vert_mask&14)!=0);
    let scale=1000;
    if replay_boost {scale=2800;}
    if replay_cam==REPLAY_CAM_GOD {
        game_freecam_move(replay_freecam,now,replay_move_mask,ud,scale);
        let x=as_clamp(game_x(replay_freecam),-85000,85000);
        let y=as_clamp(game_y(replay_freecam),400,80000);
        let z=as_clamp(game_z(replay_freecam),-85000,85000);
        game_freecam_set(replay_freecam,x,y,z,
            game_freecam_yaw(replay_freecam),game_freecam_pitch(replay_freecam));
    }else if replay_cam==REPLAY_CAM_OVERHEAD {
        if replay_pan_last>=0 && now>replay_pan_last {
            let dt=as_min(100000,now-replay_pan_last);
            let step=16000*scale/1000*dt/1000000;
            if replay_move_mask&1 {replay_pan_z=replay_pan_z-step;}
            if replay_move_mask&2 {replay_pan_z=replay_pan_z+step;}
            if replay_move_mask&4 {replay_pan_x=replay_pan_x-step;}
            if replay_move_mask&8 {replay_pan_x=replay_pan_x+step;}
            replay_pan_x=as_clamp(replay_pan_x,-50000,50000);
            replay_pan_z=as_clamp(replay_pan_z,-50000,50000);
        }
        replay_pan_last=now;
    }
    let due=game_replay_advance(replay_player,now);
    let fast=game_replay_speed_milli(replay_player)>=4000;
    while due>0 {
        let cur=game_replay_cursor(replay_player);
        replay_apply_tick(cur);
        game_replay_commit(replay_player);
        if fast && due>1 {sounds=0;sfx_pending=0;}
        due=due-1;
    }
    replay_phase=game_replay_alpha(replay_player)/1000;
    if result && game_replay_cursor(replay_player)==game_replay_ticks(replay_player) {
        let speed=game_replay_speed_milli(replay_player);
        if game_replay_paused(replay_player) {speed=0;}
        finish_impacts(now,speed);
        if impact_finish_last {replay_phase=1000;}
    }
    return 1;
}
fn replay_bar_click(hx,hy) {
    let bx=replay_bar_x;let by=replay_bar_y;let bw=replay_bar_w;
    if hy<by || hy>by+replay_bar_h || hx<bx || hx>bx+bw {return 0;}
    if hy<=by+36 {
        if hx>=bx+12 && hx<=bx+48 {
            if game_replay_cursor(replay_player)>=game_replay_ticks(replay_player) {
                replay_seek(0);game_replay_set_paused(replay_player,0);
            }else {game_replay_toggle_pause(replay_player);}
            return 1;
        }
        if hx>=bx+54 && hx<=bx+80 {
            game_replay_set_paused(replay_player,1);
            replay_seek(game_replay_cursor(replay_player)-1);
            return 1;
        }
        if hx>=bx+86 && hx<=bx+112 {
            game_replay_step(replay_player,1);
            return 1;
        }
        if hx>=bx+118 && hx<=bx+174 {
            let next=(game_replay_speed_index(replay_player)+1)%7;
            game_replay_set_speed(replay_player,next);
            return 1;
        }
        if hx>=replay_track_x-6 && hx<=replay_track_x+replay_track_w+6 {
            replay_scrubbing=1;
            game_replay_set_paused(replay_player,1);
            replay_scrub_to(hx);
            return 1;
        }
        if hx>=bx+bw-134 && hx<=bx+bw-12 {
            if replay_cam==REPLAY_CAM_PLAYER {replay_enter_god();}
            else if replay_cam==REPLAY_CAM_GOD {replay_enter_overhead();}
            else {replay_stop_look();replay_cam=REPLAY_CAM_PLAYER;}
            return 1;
        }
    }
    return 1;
}
