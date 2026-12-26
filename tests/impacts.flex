import "../game/app.flex";
import "fixtures.flex";
import "finishers.flex";
import "loose.flex";

fn impact_duel() {
    arena_id=COURTYARD;versus(0);
    move_to(actor(1),0,0,5300,180000,0);
    pose_phase=1000;
}
fn count_cue(kind) {
    let n=0;let i=0;
    while i<sfx_pending {
        if load64(sfx_events+i*sfx_stride+24)==kind {n=n+1;}
        i=i+1;
    }
    return n;
}
fn damage_feedback() {
    impact_duel();
    let p=self();let q=actor(1);let c=reaction(q);
    actor_protect(1,8);
    check(!hurt_from(q,p,40,ARC,0,0,-500) && !load64(c+HIT_NEXT) && !sfx_pending,
        "an immune wizard takes no damage and emits no hit");
    actor_protect(1,0);store64(q+ROBE,PLATE);store64(q+HELMET,1);
    let hp=health(q);
    check(hurt_from(q,p,25,PULSE,500,0,0) && health(q)==hp-17 && health_trail(q)==17,
        "health trail shows only the post-armour loss");
    check(count_cue(SFX_HIT)==1 && !count_cue(SFX_KO),"one impact voice on a nonlethal hit");
    check(load64(c+HIT_HISTORY+8)==1000 && !load64(c+HIT_HISTORY+16),
        "flight vector takes precedence over caster location");
    steps(2);
    let before=checksum();
    transfer(q);let roll=chest_roll;let dip=knee_bend;
    transfer(q);
    check(roll && roll==chest_roll && dip==knee_bend && before==checksum(),
        "repeated pose sampling is stable and has no gameplay effects");
    hurt_from(q,p,25,PULSE,-500,0,0);
    check(health_trail(q)==34,"recent hits accumulate");
    steps(12);
    check(health_trail(q)>0 && health_trail(q)<34,"bar drains toward current HP");
    steps(20);
    check(!health_trail(q) && !fallen(q),"nonlethal feedback ends");
    set_health(q,5);hurt_from(q,p,100,ARC,500,0,0);
    check(health_trail(q)==5 && load64(reaction(p)+HIT_CONFIRM)==impact_stamp(),
        "overkill is capped and confirmed to the caster");
    check(!hurt_player(q,p,10) && count_cue(SFX_KO)==1,"one knockout even if hit again");
    impact_duel();store64(q+ARC_HEAT,78);
    let b=bolt(0);store64(b+KIND,ARC);store64(b+DAMAGE,7);store64(b+32,640);
    set_health(q,80);apply_hit(b,q,p);
    check(fallen(q) && load64(c+KO_DX)==1000 && !load64(c+KO_DZ),
        "a point-blank overload carries the last bolt's direction");
    impact_duel();
    store64(q+VX,80);store64(q+40,70);hurt_from(q,p,200,PULSE,0,0,-410);
    check(load64(c+KO_VX)>0 && load64(c+KO_VZ)<0 && load64(c+KO_BODY+40)>28,
        "an airborne wizard keeps their own sideways and vertical momentum");
    impact_duel();hurt_player(q,0,200);steps(44);
    check(game_y(game_ragdoll_chest(fall_rig(q)))<310 && count_cue(SFX_LAND)==1,
        "an environmental knockout still falls naturally");
}
fn check_fall(spell) {
    impact_duel();
    let q=actor(1);let c=reaction(q);let origin=game_z(q);
    hurt_from(q,self(),200,spell,0,0,-400);
    check(fallen(q) && load64(c+KO_SPELL)==spell && !living(q),"death starts a separate rig");
    let r=fall_rig(q);
    check(game_ragdoll_character(r)!=q && load64(c+KO_DZ)== -1000,"independent controller and direction");
    check(!load64(c+KO_LAND) && !count_cue(SFX_LAND),"no floor voice while airborne");
    steps(6);
    let travel=origin-game_z(r);
    check(travel>0 && game_z(q)==origin && !living(q) && watching_fall(q),
        "the visible body moves while the dead actor stays put");
    steps(46);
    check(load64(c+KO_LAND) && count_cue(SFX_LAND)==1 && !load64(c+KO_WALL),
        "one floor contact on open ground");
    check(!watching_fall(q) && recent_fall(),"the camera releases a settled body before the overlay");
    steps(8);
    check(!recent_fall() && round_wait && count_cue(SFX_LAND)==1,"round banner follows the fall");
    steps(duel_pause+1-60);
    check(living(q) && fall_age(q)<0 && !load64(c+HIT_NEXT) && !load64(reaction(self())+HIT_CONFIRM),
        "new round clears all presentations");
    return travel;
}
fn ice_and_walls() {
    impact_duel();let p=self();let q=actor(1);
    let c=reaction(q);let z=game_z(q);
    game_solid(solids,-3000,0,z-1800,3000,5000,z-760);
    check(freeze_fighter(q,p) && !fallen(q) && !health_trail(q),"Frost still freezes without damage");
    hurt_from(q,p,200,PULSE,0,0,-500);
    check(load64(c+KO_SPELL)==FROST && !count_cue(SFX_SHARD),"an iced wizard remains intact in flight");
    steps(11);
    check(load64(c+KO_WALL) && game_z(fall_rig(q))>=z-440 && count_cue(SFX_SHARD)==1,
        "a frozen body breaks at the first wall");
    let where=game_z(fall_rig(q));
    steps(35);
    check(where==game_z(fall_rig(q)) && count_cue(SFX_SHARD)==1 && !count_cue(SFX_LAND) &&
        fall_fade(q)==1000,"shatter stays at the contact and cannot land again");
    impact_duel();freeze_fighter(q,p);
    let b=bolt(0);store64(b+KIND,CAST_FLAME);store64(b+DAMAGE,200);store64(b+48,-900);
    apply_hit(b,q,p);
    check(fallen(q) && load64(c+KO_SPELL)==CAST_FLAME && !frozen(q),
        "fire thaws first and chooses a burning fall");
    impact_duel();
    wand_impact(q,0,0,-610);steps(13);
    let r=ragdoll(1);let chest=game_ragdoll_chest(r);let top=game_y(chest);
    check(tumbling(q) && top<game_y(q)+750,"wand knockdown is already in motion");
    hurt_from(q,p,200,ARC,300,0,0);
    check(fallen(q) && !tumbling(q) && game_y(game_ragdoll_chest(fall_rig(q)))==top,
        "a knockout preserves the current wand knockdown pose");
}

fn respawn_and_view() {
    setup(CTF,0);
    let p=self();let q=actor(1);let f=flag_at(1);
    store64(f+FLAG_STATE,FLAG_CARRIED);store64(f+FLAG_CARRIER,seat(p));
    hurt_from(p,q,200,GRAVITY,0,500,700);
    check(fallen(p) && actor_respawn(0)==270 && load64(f+FLAG_STATE)==FLAG_DROPPED,
        "the flag drops immediately, independently of the fall");
    check(observer()==p,"watch your own fall first");
    let original=actor_address(0);
    steps(75);
    check(observer()!=p && !hostile(observer(),p) && fallen(p),"then spectate a teammate");
    steps(50);
    check(!fallen(p) && !living(p),"body expires before respawn");
    steps(145);
    check(living(p) && actor_address(0)!=original && !load64(reaction(p)+HIT_NEXT) && observer()==p,
        "a new life never inherits a hit or body");
}
fn body_digest(p) {return mix_record(23,fall_rig(p),game_ragdoll_pose_bytes());}
fn recorded_falls() {
    arena_id=COURTYARD;versus(0);let q=actor(1);
    replay_record_path="target/impacts-test.wwr";
    check(replay_start_recording(),"start a real duel recording");
    let at=0;let pose=0;let state=0;
    while !result && tick<1800 {
        let edge=0;if round_tick%42==0 {edge=FIRE;}
        write_command(command(0),0,edge,0,0,1);write_command(command(1),0,0,0,0,0);
        step_pair();
        if fall_age(q)==22 && !at {at=tick;pose=body_digest(q);state=checksum();}
    }
    check(result && at && fallen(q) && load64(reaction(q)+KO_SPELL)==CAST_FLAME,
        "an actual firebolt wins the duel");
    let final=tick;let hash=checksum();let frame=body_digest(q);
    let data=game_replay_bytes(replay_rec);let size=game_replay_size(replay_rec);
    sfx_clear();
    check(finish_impacts(2000000,1000) && finish_impacts(2500000,1000) && impact_extra==30,
        "the result allows a short local fall");
    check(body_digest(q)!=frame && !count_cue(SFX_LAND) && !game_grounded(game_ragdoll_character(fall_rig(q))),
        "the firebolt has launched the wizard across the arena and is still airborne");
    check(finish_impacts(2750000,1000) && count_cue(SFX_LAND)==1 && !finish_impacts(3100000,1000),
        "a last knockout gets its own pose and one landing before the result");
    check(hash==checksum() && tick==final && size==game_replay_size(replay_rec),
        "no fake input, recording frames or simulation time for the ending");
    check(replay_load_buffer(data,size),"load the recorded duel");
    replay_seek(at);
    check(!replay_desync && checksum()==state && body_digest(q)==pose && !sfx_pending,
        "seek reproduces physical joints without playing past events");
    replay_seek(at-34);check(!fallen(q),"rewind removes the body");
    replay_seek(at);check(body_digest(q)==pose,"repeated seek reproduces the same fall");
    replay_seek(final);game_replay_set_paused(replay_player,1);
    replay_advance(100000);replay_advance(400000);
    check(!impact_extra && body_digest(q)==frame,"paused transport holds the exact final frame");
    game_replay_set_paused(replay_player,0);
    replay_advance(500000);replay_advance(800000);
    check(impact_extra==18 && checksum()==hash && !replay_desync,"replay tail leaves the digest alone");
    game_replay_set_paused(replay_player,1);
    let paused=body_digest(q);
    replay_advance(1200000);
    check(impact_extra==18 && body_digest(q)==paused,"pause also freezes the presentation clock");
    replay_seek(final);
    check(!impact_extra && body_digest(q)==frame && checksum()==hash,"seek restores the exact terminal pose");
    // A cold headless replay must initialise the same fall poses as a client.
    let saved=impacts;let marks=contact_marks;impacts=0;contact_marks=0;
    replay_seek(0);replay_seek(final);
    check(impacts && !replay_desync && checksum()==hash,"server and presented replays agree on every checkpoint");
    impacts=saved;contact_marks=marks;
}
fn run_game() {
    survival_init();sound_init();frame=alloc(frame_bytes);view=game_view();
    damage_feedback();
    let pulse=check_fall(PULSE);let arc=check_fall(ARC);let gravity=check_fall(GRAVITY);
    check(pulse<arc && arc<gravity,"spells impart different amounts of force");
    ice_and_walls();respawn_and_view();
    frost_finishers();stone_checks();fire_launch();blade_injuries();
    loose_gravity();loose_contacts_test();loose_wand();
    guided_strike(45,0);guided_strike(66,SEVER_HEAD);guided_strike(93,0);
    recorded_falls();
    say("Impact feedback passed, ");write_number(checks);say(" checks.\n");
    return 0;
}
