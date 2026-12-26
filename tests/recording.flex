import "../game/app.flex";
import "strike-fixture.flex";

// End-to-end tests for WizardWars replay recording (.wwr / FXRP v1),
// deterministic checksum verification, random seeking, transport speeds,
// God-view free-fly camera, disconnects, and malformed input rejection.
fn duel_input(t,wrist,basis) {
    if t==1 {
        write_command(command(0),FIRE,FIRE,1500,0,6);
        write_command(command(1),4|ALT,ALT,-1500,0,6);
    }else if t==15 {
        write_command(command(0),8,0,0,0,0);
        write_command(command(1),8|FIRE,FIRE,0,0,0);
    }else if t==40 {
        write_command(command(0),ALT,ALT,0,0,0);
        write_command(command(1),4,0,0,0,0);
    }else if t==90 {
        write_command(command(0),1|FIRE,FIRE,2000,-1000,0);
        write_command(command(1),2,0,-1000,0,0);
    }else if t==150 {
        write_command(command(0),0,0,0,0,0);
        write_command(command(1),FIRE,FIRE,0,0,0);
    }else {
        write_command(command(0),load64(command(0)),0,0,0,0);
        write_command(command(1),load64(command(1)),0,0,0,0);
    }
    if t>=20 && t<50 {
        let sway=(t-35)*8;
        game_vector(wrist,200+sway,-160,-360);
        require(encode_hand(hand_command(0),wrist,basis,1,load64(actor(0)+YAW),0),"Encode hand pose");
    }else {
        store64(hand_command(0),0);
    }
    store64(hand_command(1),0);
}
fn record_frost_duel(followup) {
    replay_playing=0;replay_rec=0;rules=DUEL;restart(235);
    require(replay_start_recording(),"Start Frost recording");
    while tick<120 {
        let edge=0;let slot=0;
        if tick==0 || tick==22 || tick==44 {edge=FIRE;slot=4;}
        if (followup==4 && tick==66) || (followup==1 && tick==76) {edge=FIRE;slot=followup;}
        write_command(command(0),0,edge,0,0,slot);write_command(command(1),0,0,0,0,0);
        step_pair();
    }
}
// Compare the pose and flight across rewind independently of the gameplay
// checksum, including the final frame after the match has stopped.
fn shatter_digest(q) {
    let c=reaction(q);let bits=load64(c+KO_PIECES);
    let h=mix_record(bits,fall_rig(q),game_ragdoll_pose_bytes());
    let part=1;
    while part<=impact_piece_count {
        if bits&(1<<part) {
            let s=impact_piece(c,part);
            h=mix_record(h,s,THROWN_BY);h=mix_record(h,s+S_YAW,32);
        }
        part=part+1;
    }
    return h;
}
fn replay_shatter() {
    init_impacts();record_frost_duel(4);
    require(fallen(actor(1)) && load64(reaction(actor(1))+KO_PIECES),"Live shatter");
    let shards=shatter_digest(actor(1));
    let data=game_replay_bytes(replay_rec);let size=game_replay_size(replay_rec);
    require(replay_load_buffer(data,size),"Load shatter duel");
    replay_seek(120);
    require(!replay_desync && shatter_digest(actor(1))==shards,"Reproduce flying shards");
    replay_seek(95);
    require(frozen(actor(1)) && living(actor(1)) && !load64(reaction(actor(1))+KO_PIECES),
        "Rewind restores the frozen wizard before the fourth bolt");
    replay_seek(120);
    require(!replay_desync && shatter_digest(actor(1))==shards,"Rebuild the same shatter after rewind");
    // The old rules use the same commands up to the fourth hit. Stop before
    // the next checksum, which records the outcome under the new rules.
    store64(data+8,protocol_ice);
    require(replay_load_buffer(data,size),"Load pre-shatter Frost duel");
    replay_seek(100);
    require(!replay_desync && frozen(actor(1)) && living(actor(1)),"Protocol 25 fourth bolt only freezes");
}
fn replay_return(legacy) {
    replay_playing=0;replay_rec=0;rules=DUEL;arena_id=COURTYARD;
    humans=2;party_builds=4;build=0;local_id=0;start_slot=1;
    restart(235);
    if legacy {loose_enabled=0;}
    require(replay_start_recording(),"Record returning a severed arm");
    while tick<134 {return_turn();}
    let id=load64(self()+GRAB);let hold=checksum();
    require(arm_cut(load64(self()+SEVERED),2)<2000 && loose_handle(id)==(!legacy),"A real cut is grabbable only under current rules");
    while tick<180 {return_turn();}
    let end=checksum();
    require((health(actor(1))<100)==(!legacy),"Only the interactive arm can injure the swordsman");
    let data=game_replay_bytes(replay_rec);let size=game_replay_size(replay_rec);
    if legacy {store64(data+8,protocol_finishers);}
    require(replay_load_buffer(data,size) && precise_hits && loose_enabled==(!legacy),"Load the right prop rules");
    replay_seek(180);require(!replay_desync && checksum()==end,"Replay the throw");
    replay_seek(134);require(!replay_desync && checksum()==hold && load64(self()+GRAB)==id,"Rewind to the hold");
    if !legacy {require(load64(grab_owner(id))==1,"Restore the grip owner");}
    replay_seek(60);require(!load64(self()+SEVERED) && !load64(self()+GRAB),"Rewind before the cut");
    replay_seek(180);require(!replay_desync && checksum()==end,"Repeat the cut and throw");
}
fn run_game() {
    survival_init();
    scene=game_scene(world_triangles);local_points=alloc(96);grips=alloc(max_fighters*24);
    frame=alloc(frame_bytes);view=game_view();
    // 1. Record a 240-tick 2-player Duel with wand bolts, flicks, and tracked hand poses.
    rules=DUEL;humans=2;local_id=0;build=0;party_builds=0;start_slot=6;
    replay_record_path="target/test-duel-rec.wwr";
    replay_playing=0;replay_cam_override= -1;
    restart(235);
    require(replay_start_recording(),"Start duel recording");
    let wrist=alloc(24);let basis=alloc(72);bytes_fill(basis,0,72);
    game_vector(basis,1000000,0,0);
    game_vector(basis+24,0,1000000,0);
    game_vector(basis+48,0,0,-1000000);
    let c0=0;let c60=0;let c120=0;let c180=0;let c240=0;
    c0=checksum();
    let t=1;
    while t<=240 {
        duel_input(t,wrist,basis);
        step_pair();
        if t==60 {c60=checksum();}
        if t==120 {c120=checksum();}
        if t==180 {c180=checksum();}
        if t==240 {c240=checksum();}
        t=t+1;
    }
    require(replay_flush(),"Flush duel replay");
    require(game_replay_recorded(replay_rec)==240,"Recorded 240 duel ticks");

    // 2. Reload and play tick-by-tick; verify exact checksums and zero desync.
    replay_load("target/test-duel-rec.wwr");
    require(replay_playing && game_replay_ticks(replay_player)==240,"Loaded 240 ticks");
    require(checksum()==c0,"Initial tick 0 checksum mismatch");
    sound_init();
    t=0;
    while t<240 {
        require(replay_apply_tick(t),"Replay tick failed");
        game_replay_commit(replay_player);
        mix_samples(pcm,400,sounds);sounds=0;
        let cur=game_replay_cursor(replay_player);
        if cur==60 {require(checksum()==c60,"Tick 60 checksum mismatch");}
        if cur==120 {require(checksum()==c120,"Tick 120 checksum mismatch");}
        if cur==180 {require(checksum()==c180,"Tick 180 checksum mismatch");}
        if cur==240 {require(checksum()==c240,"Tick 240 checksum mismatch");}
        t=t+1;
    }
    require(!replay_desync,"Unexpected replay desync");

    // 3. Random backward and forward seeking.
    replay_seek(60);require(tick==60 && checksum()==c60 && !replay_desync,"Seek 240->60");
    replay_seek(180);require(tick==180 && checksum()==c180 && !replay_desync,"Seek 60->180");
    replay_seek(0);require(tick==0 && checksum()==c0 && !replay_desync,"Seek 180->0");
    replay_seek(120);require(tick==120 && checksum()==c120 && !replay_desync,"Seek 0->120");
    replay_seek(240);require(tick==240 && checksum()==c240 && !replay_desync,"Seek 120->240");

    require(!sfx_pending && !sounds,"Seeking discarded skipped effects");
    mix_samples(pcm,400,sounds);
    require(!sa_active(sound_stage),"Seeking flushed the previous listener mix");

    // 4. Playback transport: pause, step forward/back, speeds, smooth slow-mo pose_phase.
    replay_seek(100);
    game_replay_set_speed(replay_player,0);require(same(replay_speed_text(0),"0.1x"),"Speed 0.1x");
    game_replay_set_speed(replay_player,6);require(same(replay_speed_text(6),"8x"),"Speed 8x");
    game_replay_set_speed(replay_player,1);
    game_replay_set_paused(replay_player,0);
    replay_advance(0);
    replay_advance(16667);
    require(tick==100 && replay_phase>0 && replay_phase<1000,"Slow-mo sub-tick pose_phase");
    game_replay_step(replay_player,1);
    replay_advance(33334);
    require(tick==101 && game_replay_paused(replay_player) && replay_phase==0,"Single-tick step forward");
    replay_seek(game_replay_cursor(replay_player)-1);
    require(tick==100 && game_replay_cursor(replay_player)==100,"Single-tick step backward");

    // 5. God-view free-fly while paused, overhead camera, and player seat switching.
    replay_enter_god();
    let gx0=game_x(replay_freecam);let gy0=game_y(replay_freecam);let gz0=game_z(replay_freecam);
    let frozen_tick=tick;
    replay_move_mask=1;replay_vert_mask=1;replay_boost=0;
    replay_advance(100000);
    replay_advance(180000);
    replay_move_mask=0;replay_vert_mask=0;
    require(tick==frozen_tick,"Frozen tick moved during God-view flight");
    require(game_x(replay_freecam)!=gx0 || game_y(replay_freecam)!=gy0 || game_z(replay_freecam)!=gz0,
        "God-view camera did not move while paused");
    sound_listen();
    require(game_x(sound_stage)==game_x(replay_freecam) && game_y(sound_stage)==game_y(replay_freecam) &&
        game_z(sound_stage)==game_z(replay_freecam),"Free camera carries the listener");
    replay_enter_overhead();
    require(replay_cam==REPLAY_CAM_OVERHEAD,"Overhead mode");
    replay_seat=1;replay_cam=REPLAY_CAM_PLAYER;
    sound_listen();
    require(observer()==actor(1) && sound_listener==actor(1) && game_z(sound_stage)==game_z(actor(1)),
        "Player perspective seat switch carries sound");
    replay_seat=0;
    require(observer()==actor(0),"Player perspective return to seat 0");
    sfx_enabled=0;sfx_clear();

    // 6. Mid-match disconnect in 2-player Survival.
    replay_playing=0;replay_rec=0;replay_saved=0;
    rules=SURVIVAL;humans=2;local_id=0;build=0;party_builds=0;start_slot=1;
    replay_record_path="target/test-surv-rec.wwr";
    restart(77);
    require(replay_start_recording(),"Start survival recording");
    let sc120=0;
    t=1;
    while t<=120 {
        if t==40 {leave_turn(1);}
        write_command(command(0),1,0,0,0,0);
        if player_present(1) {write_command(command(1),8,0,0,0,0);}
        store64(hand_command(0),0);store64(hand_command(1),0);
        step_pair();
        if t==120 {sc120=checksum();}
        t=t+1;
    }
    require(departed==2,"Seat 1 departed in recording");
    require(replay_flush(),"Flush survival replay");
    replay_load("target/test-surv-rec.wwr");
    replay_seek(120);
    require(departed==2 && checksum()==sc120 && !replay_desync,"Survival disconnect replay mismatch");

    // 7. Seek across both outcomes of a freeze.
    replay_shatter();
    record_frost_duel(1);
    let data=game_replay_bytes(replay_rec);let size=game_replay_size(replay_rec);
    require(replay_load_buffer(data,size),"Load Frost duel");
    replay_seek(120);require(!frozen(actor(1)) && actor_hp(1)==65 && !replay_desync,"Replay thaw");
    replay_seek(90);require(actor_frozen(1)==104 && !replay_desync,"Seek into ice");
    replay_seek(60);require(chill(actor(1))==720 && !frozen(actor(1)) && !replay_desync,"Seek into heavy frost");
    replay_seek(12);require(load64(bolt(0)) && !actor_frozen(1),"Seek to Frost flight");
    // Same opening controls under the original protocol placed terrain instantly.
    store64(data+8,protocol_instant_frost);
    require(replay_load_buffer(data,size),"Load pre-bolt rules");
    replay_seek(1);require(!load64(bolt(0)) && load8(site(0,0,-7))==ICE,"Legacy instant Frost");

    // The ridge uses sparse thermal state, a fracture mask and variable
    // collision height. All three must rewind along with the player.
    replay_playing=0;replay_rec=0;restart(235);
    require(replay_start_recording(),"Start ice terrain recording");
    let ridge=site(0,0,3);let early=0;let grown=0;
    while tick<110 {
        let held=0;let edge=0;let pitch=0;let slot=0;
        if tick<74 {held=FIRE;}
        if !tick {edge=FIRE; pitch= -15000;slot=4;}
        if tick==90 {edge=ALT;}
        write_command(command(0),held,edge,0,pitch,slot);write_command(command(1),0,0,0,0,0);
        step_pair();
        if tick==35 {early=checksum();}
        if tick==70 {grown=checksum();}
    }
    let melted=checksum();
    data=game_replay_bytes(replay_rec);size=game_replay_size(replay_rec);
    require(replay_load_buffer(data,size),"Load ice terrain recording");
    replay_seek(110);require(!replay_desync && !piece_blocks(ridge) && checksum()==melted,"Replay Melt");
    replay_seek(70);require(!replay_desync && fracture_shape(shapes,ridge) && piece_top(ridge)==990 &&
        checksum()==grown,"Seek into fully grown cover");
    replay_seek(35);require(!replay_desync && ice_form(ridge)==grown_ice && piece_top(ridge)<500 &&
        checksum()==early,"Seek into rising cover");
    replay_seek(110);require(!replay_desync && !fracture_shape(shapes,ridge) &&
        !piece_blocks(ridge) && checksum()==melted,"Rewind and regrow the same ridge");

    // 8. The arena travels in the recording. Seeking regenerates the
    // original screen, then cuts the same profile on the same ticks.
    replay_playing=0;replay_rec=0;arena_id=VAULT;restart(235);
    require(replay_start_recording(),"Start Vault recording");
    while tick<250 {
        let held=0;let edge=0;
        if tick==0 || tick==40 {edge=FIRE;}
        if tick>=40 && tick<120 {held=FIRE;}
        if tick>=135 {held=1;}
        write_command(command(0),held,edge,0,0,1);write_command(command(1),0,0,0,0,0);
        step_pair();
    }
    let end=checksum();
    require(air_live && air_count(room_air)>0,"Vault blast leaves suspended smoke");
    let smoke_end=room_checksum(2166136261);
    require(!load8(site(0,0,5)) && game_z(self())<5000,"Recorded a walk through the wall");
    data=game_replay_bytes(replay_rec);size=game_replay_size(replay_rec);
    arena_id=COURTYARD;
    require(replay_load_buffer(data,size) && arena_id==VAULT,"Replay selects The Vault");
    replay_seek(250);require(!replay_desync && checksum()==end,"Replay through the breach");
    replay_seek(30);
    let opening=fracture_shape(shapes,site(0,1,5));
    require(opening && load8(site(0,0,5)) && scenery_hit(0,1500,6500,0,0,-3000)>1000000,"Seek to firing port");
    let profile=mix_record(0,opening,64);
    replay_seek(0);require(!air_live && load8(site(0,1,5))==BRICK && !fracture_shape(shapes,site(0,1,5)),"Seek to intact screen");
    replay_seek(30);opening=fracture_shape(shapes,site(0,1,5));
    require(opening && mix_record(0,opening,64)==profile,"Seek reproduces every chip");
    replay_seek(250);require(!replay_desync && checksum()==end,"Second breach is identical");
    require(air_live && room_checksum(2166136261)==smoke_end,"Seek reproduces every gas cell and velocity");
    let header=game_replay_header(replay_player);
    store64(header,match_code(DUNGEON,VAULT));
    require(!replay_load_buffer(data,size),"Accepted invalid Vault mode");
    store64(header,match_code(DUEL,VAULT));store64(data+8,protocol_pillars);
    require(replay_load_buffer(data,size) && vault_supports && detail_enabled,
        "Protocol 22 keeps Vault pillar rules");
    store64(header,match_code(CTF,VAULT));
    require(!replay_load_buffer(data,size),"Accepted CTF under protocol 22");
    store64(header,match_code(DUEL,MINISTRY));
    require(!replay_load_buffer(data,size),"Accepted Ministry under protocol 22");
    store64(header,match_code(DUEL,VAULT));store64(data+8,protocol_first_cuts);
    require(replay_load_buffer(data,size) && detail_enabled && !vault_supports,
        "Earlier cut profiles use original single-hit supports");
    replay_seek(30);
    require(fracture_shape(shapes,site(0,1,5)),"First fracture protocol keeps sub-cell damage");
    store64(data+8,protocol_two_storey);
    require(replay_load_buffer(data,size) && vault_upstairs && !detail_enabled,"Load original bridge rules");
    replay_seek(30);
    require(!load8(site(0,1,5)) && load8(site(0,0,5)),"Older spells remove one whole brick");
    store64(data+8,protocol_flat_vault);
    require(replay_load_buffer(data,size) && !vault_upstairs && game_z(self())==9000 &&
        !load8(site(0,3,0)) && vault_height==6000,"Old recordings keep the single-storey Vault");
    store64(data+8,protocol_instant_frost);
    require(!replay_load_buffer(data,size),"Accepted Vault under legacy rules");

    // 9. Both players travel from spawn. One crosses the gallery while
    // the other goes underneath and shoots the supporting post.
    replay_playing=0;replay_rec=0;restart(235);
    require(replay_start_recording(),"Start bridge recording");
    while tick<480 {
        let a=0;let b=0;
        if tick<57 {a=8;}else if tick<200 {a=1;}else if tick<267 {a=4;}
        if tick<38 {b=8;}else if tick<140 {b=1;}else if tick<150 {b=4;}
        if tick>=276 && tick<=378 && (tick-276)%34==0 {b=FIRE;}
        write_command(command(0),a,0,0,0,1);write_command(command(1),b,b&FIRE,0,0,1);
        step_pair();
    }
    end=checksum();
    data=game_replay_bytes(replay_rec);size=game_replay_size(replay_rec);
    require(replay_load_buffer(data,size) && vault_upstairs,"Load bridge duel");
    replay_enter_overhead();replay_seek(270);
    require(vault_upper_view() && game_y(self())==4000 && load8(site(-1,3,0))==BRIDGE,"Overhead follows the crossing");
    let e=alloc(128);bytes_fill(e,0,128);store64(e,GUI_KEY_DOWN);store64(e+16,15);
    replay_handle_event(e);require(!vault_upper_view(),"Reveal both levels with L");
    replay_handle_event(e);require(vault_upper_view(),"Return to the bridge");
    replay_seek(300);
    require(fracture_reserve_left(pillar(1))==75 && !loose_count && game_y(self())==4000,"Seek to first damage");
    replay_seek(400);
    require(floor_danger(self()) && loose_count==12 && !slab_count &&
        fracture_deadline(pillar(1))>tick,"Seek to the warning before release");
    let warning=checksum();
    replay_seek(430);
    require(!load8(site(-1,3,0)) && game_y(self())<4000 && game_y(self())>0 && vault_upper_view() &&
        slab_count==12,"Pause in midair alongside the falling bridge");
    let falling=checksum();
    replay_seek(400);require(warning==checksum() && !slab_count,"Rewind puts the load back on the post");
    replay_seek(430);require(falling==checksum() && slab_count==12,"Resume recreates every falling panel");
    replay_enter_overhead();require(!vault_upper_view(),"Automatic camera follows the fall");
    replay_seek(0);replay_seek(480);
    require(!replay_desync && checksum()==end && !game_y(self()) && !slab_count,"Recreate collapse from the beginning");

    // 10. Record and rewind a Vault CTF match using real inputs.
    replay_playing=0;replay_rec=0;rules=CTF;arena_id=VAULT;humans=6;party_builds=0;local_id=0;
    restart(235);
    let i=0;
    require(replay_start_recording(),"Start Vault CTF recording");
    while tick<120 {
        i=0;while i<6 {write_command(command(i),0,0,0,0,0);i=i+1;}
        let held=1|SPRINT;let edge=0;
        if tick==0 {edge=FIRE;held=held|FIRE;}
        if tick==50 {held=held|4;}
        if tick==85 {edge=DROP;}
        write_command(command(0),held,edge,0,0,1);
        step_pair();
    }
    let ctf_end=checksum();
    data=game_replay_bytes(replay_rec);size=game_replay_size(replay_rec);
    require(replay_load_buffer(data,size) && rules==CTF && arena_id==VAULT,"Load Vault CTF replay");
    replay_seek(120);require(!replay_desync && checksum()==ctf_end,"Replay Vault CTF end");
    replay_seek(0);require(load64(flag_at(1)+FLAG_STATE)==FLAG_HOME,"Rewind CTF to flag home");
    replay_seek(120);require(!replay_desync && checksum()==ctf_end,"Replay Vault CTF second pass");

    // 11. Record and rewind a Ministry Duel and Ministry CTF match.
    replay_playing=0;replay_rec=0;rules=DUEL;arena_id=MINISTRY;humans=1;party_builds=0;local_id=0;
    restart(235);
    require(replay_start_recording(),"Start Ministry Duel recording");
    while tick<90 {
        write_command(command(0),1|SPRINT,0,0,0,1);
        step_pair();
    }
    let min_end=checksum();
    data=game_replay_bytes(replay_rec);size=game_replay_size(replay_rec);
    require(replay_load_buffer(data,size) && rules==DUEL && arena_id==MINISTRY,"Load Ministry Duel replay");
    replay_seek(90);require(!replay_desync && checksum()==min_end,"Replay Ministry Duel end");
    replay_seek(0);require(!tick && arena_id==MINISTRY,"Rewind Ministry Duel to start");
    replay_seek(90);require(!replay_desync && checksum()==min_end,"Replay Ministry Duel second pass");

    replay_playing=0;replay_rec=0;rules=CTF;arena_id=MINISTRY;humans=6;party_builds=0;local_id=0;
    restart(235);
    require(replay_start_recording(),"Start Ministry CTF recording");
    while tick<90 {
        i=0;while i<6 {write_command(command(i),0,0,0,0,0);i=i+1;}
        write_command(command(0),1|SPRINT,0,0,0,1);
        step_pair();
    }
    let mctf_end=checksum();
    data=game_replay_bytes(replay_rec);size=game_replay_size(replay_rec);
    require(replay_load_buffer(data,size) && rules==CTF && arena_id==MINISTRY,"Load Ministry CTF replay");
    replay_seek(90);require(!replay_desync && checksum()==mctf_end,"Replay Ministry CTF end");
    require(precise_hits && ice_physics,"Current replay enables location-based strikes");
    store64(data+8,protocol_ice);
    require(replay_load_buffer(data,size) && !precise_hits && ice_physics && fire_physics,
        "Protocol 25 retains progressive ice and the original strike rules");
    replay_seek(90);require(!replay_desync && checksum()==mctf_end,"Protocol 25 Ministry CTF");
    store64(data+8,protocol_ctf);
    require(replay_load_buffer(data,size) && !fire_physics && vault_supports,"Protocol 23 retains legacy fire");
    replay_seek(90);require(!replay_desync && !air_live && checksum()==mctf_end,"Protocol 23 Ministry CTF");

    replay_return(0);replay_return(1);
    // 12. Reject malformed and wrong-protocol buffers.
    let bad=alloc(256);bytes_fill(bad,0,256);
    require(!replay_load_buffer(bad,256),"Accepted zeroed replay buffer");
    store64(bad,GAME_REPLAY_MAGIC);store64(bad+8,protocol+1);
    require(!replay_load_buffer(bad,256),"Accepted wrong-protocol replay buffer");

    say("Replay recording, seeking, slow-mo, God view, disconnects and validation passed.\n");
    return 0;
}
