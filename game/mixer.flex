// Game-side sound design. Flexscript owns playback, allocation, voice
// selection, filtering, spatialisation and room response. Both device
// adapters run this code at 24 kHz with the same bank and world state.
global sound_stage=0;
global sound_groups=0;
global sound_history=0;
global sound_loops=0;
global sound_flights=0;
global sound_epoch= -1;
global sound_clock=0;
global sound_cover=0;
global sound_fire=0;
global sound_fire_tick= -1;
global sound_listener=0;
global sound_focus=0;

fn sound_load() {
    // Web assets share a temporary upload buffer. Give the bank stable
    // storage before releasing it. Every WAV, including its header, is
    // unmodified and padded to the next word in the pack.
    let src=read_asset("target/sounds.pack");let n=load64(src-8);
    require(n>0 && n%8==0,"Sound bank size");
    let bank=alloc(n);game_copy_snapshot(bank,src,n/8);release_asset(src);
    sound_groups=alloc(SFX_COUNT*8);
    let at=0;let i=0;
    while i<SFX_COUNT {
        require(at+8<=n,"Sound bank directory");
        let count=load64(bank+at);at=at+8;
        require(count>=1 && count<=32,"Sound variations");
        let group=alloc((count+1)*8);store64(group,count);store64(sound_groups+i*8,group);
        let loop= -1;if i==SFX_TORCH || i==SFX_SPRAY {loop=0;}
        let j=0;
        while j<count {
            require(at+8<=n,"Sound bank entry");
            let size=load64(bank+at);at=at+8;
            require(size>0 && size<=n-at,"Sound file size");
            let clip=sa_wav(bank+at,size,loop);require(clip,"Sound format");
            store64(group+8+j*8,clip);
            at=at+(size+7)/8*8;j=j+1;
        }
        i=i+1;
    }
    require(at==n,"Sound bank version");
}
fn sound_clip(kind) {
    let group=load64(sound_groups+kind*8);
    return load64(group+8+sa_random(sound_stage,load64(group))*8);
}
fn sound_reset() {
    sa_reset(sound_stage);sound_epoch=sfx_epoch;
    sound_clock=0;sound_fire_tick= -1;sound_focus=0;
    bytes_fill(sound_history,0,(max_fighters+1)*SFX_COUNT*8);
    bytes_fill(sound_loops,0,max_fighters*48);
    bytes_fill(sound_flights,0,shot_max*24);sound_cover=0;
    bytes_fill(sound_fire,0,32);
    bytes_fill(voices,0,voice_count*voice_size);
    as_rng=88172645463325252;
    if indoor_arena() || rules==DUNGEON {sa_room(sound_stage,265,695);}
    else {sa_room(sound_stage,87,380);}
}
fn sound_init() {
    init_impacts();
    as_audio_init(24000);
    if !sound_stage {
        sound_stage=sa_create(24000,32);require(sound_stage,"Spatial mixer");
        sa_range(sound_stage,2050,42000);
        sound_load();
        sound_history=alloc((max_fighters+1)*SFX_COUNT*8);
        sound_loops=alloc(max_fighters*48);
        sound_flights=alloc(shot_max*24);sound_fire=alloc(32);
        sfx_events=alloc(sfx_limit*sfx_stride);
        pcm=alloc(2048);voices=alloc(voice_count*voice_size);
    }
    sfx_enabled=1;sfx_clear();sound_reset();
}
fn sound_listen() {
    let p=observer();sound_listener=p;
    if replay_playing && replay_cam==REPLAY_CAM_GOD {
        sound_listener=0;
        return sa_listener(sound_stage,game_x(replay_freecam),game_y(replay_freecam),
            game_z(replay_freecam),game_freecam_yaw(replay_freecam));
    }
    if replay_playing && replay_cam==REPLAY_CAM_OVERHEAD {
        // Put the listener at the camera's point of interest, under the
        // roof. Zooming out to frame the whole map mustn't mute the match.
        sound_listener=0;
        return sa_listener(sound_stage,camera_x,camera_y-replay_overhead_zoom+1700,
            camera_z-replay_overhead_zoom*82/100,0);
    }
    if vr_has_head && vr_view_basis && vr_eye_pos {
        let yaw=fixed3_atan2_mdeg(game_x(vr_view_basis),-game_z(vr_view_basis));
        return sa_listener(sound_stage,game_x(vr_eye_pos),game_y(vr_eye_pos),game_z(vr_eye_pos),yaw);
    }
    if fallen(p) {
        let r=fall_rig(p);
        return sa_listener(sound_stage,game_x(r),game_y(r)+420,game_z(r),load64(p+YAW));
    }
    // A shoulder camera or a camera clipped by a wall still hears from
    // the observed wizard's head. The replay seat can differ from self().
    return sa_listener(sound_stage,game_x(p),eye(p)-160,game_z(p),load64(p+YAW));
}
fn sound_start(kind,x,y,z,gain,speed,priority) {
    let spread=64;if kind==SFX_FOOT || kind==SFX_WOOD || kind==SFX_ROCK {spread=125;}
    let pitch=speed+sa_random(sound_stage,spread*2+1)-spread;
    let id=sa_play(sound_stage,sound_clip(kind),x,y,z,gain,pitch,priority);
    if !id {return 0;}
    if kind==SFX_BLAST || kind==SFX_COLLAPSE {sa_radius(sound_stage,id,5350);}
    else if kind==SFX_KO || kind==SFX_LAND || kind==SFX_SURGE || kind==SFX_PARRY {sa_radius(sound_stage,id,1700);}
    return id;
}
// Jet casts arrive every few ticks. Refresh a moving source per caster,
// preserving the playback cursor, then release it once and play the tail.
fn sound_stream(e,kind,seat_id,gain,speed) {
    let p=sound_loops+seat_id*48;let id=load64(p);
    if id && load64(p+8)!=kind {sa_stop(sound_stage,id,45);id=0;}
    if !sa_voice(sound_stage,id) {
        id=sound_start(kind,game_x(e),game_y(e),game_z(e),gain,speed,4);
        if !id {return 0;}
        let onset=SFX_IGNITE;if kind==SFX_SPRAY {onset=SFX_ICE;}
        sound_start(onset,game_x(e),game_y(e),game_z(e),gain*5/4,1080,4);
        store64(p,id);store64(p+8,kind);store64(p+40,speed+sa_random(sound_stage,100)-50);
    }
    store64(p+16,load64(e+64));store64(p+24,sound_clock);store64(p+32,gain);
    return id;
}
fn sound_streams() {
    let i=0;
    while i<max_fighters {
        let p=sound_loops+i*48;let id=load64(p);
        if id {
            let q=actor(i);let age=tick-load64(p+16);
            if !sa_voice(sound_stage,id) {store64(p,0);}
            else if result || round_wait || age>6 || !living(q) || sound_clock-load64(p+24)>24000 ||
                (replay_playing && game_replay_paused(replay_player)) {
                sa_stop(sound_stage,id,138);store64(p,0);
                if load64(p+8)==SFX_TORCH {
                    sound_start(SFX_EMBERS,game_x(q),eye(q),game_z(q),315,1070,2);
                }
            }else {
                let pressure=load64(p+32)*(112-4*age)/100;
                sa_update(sound_stage,id,game_x(q),eye(q)-160,game_z(q),pressure,load64(p+40));
            }
        }
        i=i+1;
    }
}
fn sound_dispatch(e) {
    let kind=load64(e+24);let gain=load64(e+32);let speed=load64(e+40);
    let priority=load64(e+48);let player=load64(e+56);let at=load64(e+64);
    if tick-at>10 {return 0;}
    if kind==SFX_TORCH || kind==SFX_SPRAY {return sound_stream(e,kind,player,gain,speed);}
    let own=player>=0 && actor(player)==sound_listener;
    let recent=sound_history+((player+1)*SFX_COUNT+kind)*8;
    let gap=999;if load64(recent) {gap=at+1-load64(recent);}
    if kind==SFX_HIT || kind==SFX_GUARD {
        if gap<5 {return 0;}
        if own {gain=gain*3/2;priority=5;}
    }
    if kind==SFX_PARRY && gap<8 {gain=gain/2;}
    if kind==SFX_PULSE || kind==SFX_ARC || kind==SFX_WAND {
        if gap<=9 {gain=gain*65/100;}
    }
    if kind==SFX_FOOT && own {gain=gain*72/100;}
    if player<0 {
        if kind==SFX_COLLAPSE && gap<16 {return 0;}
        if priority<=1 && gap<3 {return 0;}
    }
    let id=sound_start(kind,game_x(e),game_y(e),game_z(e),gain,speed,priority);
    if id {
        store64(recent,at+1);
        if priority>=5 && sa_distance(sound_stage,game_x(e),game_y(e),game_z(e))<11500 {
            sound_focus=sound_clock+3200;
        }
    }
    return id;
}

// One bed for the nearest cluster of burning timber. Fire spread and
// quenching change this source even when the flames are off screen.
fn sound_burning() {
    if tick==sound_fire_tick || (sound_fire_tick>=0 && tick-sound_fire_tick<5) {return 0;}
    sound_fire_tick=tick;
    let nearest=0;let distance=21000*21000;let count=0;let i=0;
    while i<piece_count {
        let c=piece(i);
        if load8(c)==WOOD && load8(c+4) {
            let dy=cy(c)+350-game_y(sound_stage);
            let d=dist2(cx(c)-game_x(sound_stage),cz(c)-game_z(sound_stage))+dy*dy;
            if d<distance {distance=d;nearest=c;}
            if d<12000*12000 {count=count+1;}
        }
        i=i+1;
    }
    let id=load64(sound_fire+24);
    if nearest {
        game_vector(sound_fire,cx(nearest),cy(nearest)+350,cz(nearest));
        let level=180+as_min(count,6)*37;
        if !sa_update(sound_stage,id,game_x(sound_fire),game_y(sound_fire),game_z(sound_fire),level,754) {
            id=sound_start(SFX_TORCH,game_x(sound_fire),game_y(sound_fire),game_z(sound_fire),level,754,2);
            store64(sound_fire+24,id);sa_radius(sound_stage,id,1600);
        }
    }else if id {
        if sa_stop(sound_stage,id,210) {
            sound_start(SFX_EMBERS,game_x(sound_fire),game_y(sound_fire),game_z(sound_fire),250,820,1);
        }
        store64(sound_fire+24,0);
    }
}
// Follow a close pass for as long as it is in flight. Use projected
// closing speed to pitch the whoosh, including the drop as it passes.
fn sound_projectiles() {
    let i=0;
    while i<shot_max {
        let b=bolt(i);let state=sound_flights+i*24;let life=load64(b);
        if result || round_wait {life=0;}
        let id=load64(state);let k=load64(b+KIND);
        if !life || life>load64(state+8) || load64(state+16)!=load64(b+SOURCE) {
            if id>0 {sa_stop(sound_stage,id,52);}
            id=0;store64(state,0);
        }
        store64(state+8,life);store64(state+16,load64(b+SOURCE));
        if life && k!=FLAME_JET && k!=FROST_JET && id>=0 && bolt_owner(b)!=sound_listener {
            let x=game_x(b+8);let y=game_y(b+8);let z=game_z(b+8);
            let dx=game_x(sound_stage)-x;let dy=game_y(sound_stage)-y;let dz=game_z(sound_stage)-z;
            let d2=dist2(dx,dz)+dy*dy;
            if id || d2<3600*3600 {
                let pitch=sa_doppler(sound_stage,x,y,z,load64(b+32)*60,load64(b+40)*60,load64(b+48)*60);
                if id {
                    if !sa_update(sound_stage,id,x,y,z,285,pitch) {store64(state,-1);}
                }else if pitch>1015 {
                    id=sound_start(SFX_AIR,x,y,z,285,pitch,3);
                    store64(state,id);
                }
            }
        }
        i=i+1;
    }
}
fn sound_obstruction(id,v) {
    let x=game_x(sound_stage);let z=game_z(sound_stage);
    let u=game_x(v);let w=game_z(v);
    let dy=game_y(sound_stage)-game_y(v);
    if dist2(x-u,z-w)+dy*dy<650*650 {return 0;}
    let boxes=solids;
    if detail_enabled {boxes=game_region(regions,as_min(x,u),as_min(z,w),as_max(x,u),as_max(z,w));}
    let hit=sa_blocker(sound_stage,id,boxes,140);
    if !hit {return 0;}
    let c=load64(solid_cells+game_region_id(regions,boxes,hit-1)*8);
    if c && (load8(c)==WOOD || load8(c)==BRIDGE || load8(c)==PIER) {return 550;}
    if c && load8(c)==ICE {return 675;}
    return 900;
}
fn sound_mix(buffer,frames,dry) {
    sound_listen();
    let i=0;
    while i<sfx_pending {sound_dispatch(sfx_events+i*sfx_stride);i=i+1;}
    sfx_pending=0;
    sound_streams();sound_projectiles();sound_burning();
    // Nearby high-priority events briefly make space in ongoing volleys.
    sa_duck(sound_stage,4,1000-as_max(0,sound_focus-sound_clock)*425/3200);
    // Check new voices immediately. Stagger subsequent rays across three
    // audio blocks. Removing a wall opens the sound path within ~64 ms.
    i=0;
    while i<sa_capacity(sound_stage) {
        let id=sa_handle(sound_stage,i);
        if id {
            let v=sa_voice(sound_stage,id);
            if !load64(v+SA_FILTER) || i%3==sound_cover {
                sa_occlude(sound_stage,id,sound_obstruction(id,v));
            }
        }
        i=i+1;
    }
    sound_cover=(sound_cover+1)%3;sound_clock=sound_clock+frames;
    if dry {sa_mix_over(sound_stage,buffer,frames);}
    else {sa_mix(sound_stage,buffer,frames);}
}
