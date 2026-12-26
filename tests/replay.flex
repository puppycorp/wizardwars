import "../game/app.flex";

// Feed the same two streams into both seats. Varying presentation cadence
// and local camera must have no effect on a single simulation decision.
global stream=0;
global history=0;
fn fuzz(n) {
    stream=(stream*22695477+1)&4294967295;
    return (stream*n)>>32;
}
fn vary_seat(i) {
    let c=command(i);let held=load64(c);let previous=held;
    let slot=0;let yaw=0;let pitch=0;
    if tick%17==0 {
        held=fuzz(16);
        if fuzz(2) {held=held|SPRINT;}
        let a=fuzz(8);
        if a<4 {held=held|FIRE;}
        if a==4 {held=held|ALT;}
        if a==5 {held=held|FIRE|ALT;}
        if a==6 {held=held|THIRD;}
        if a==7 {held=held|BLOCK;}
        if fuzz(9)==0 {held=held|CROUCH;}
        slot=1+fuzz(12);
        if (rules==MOBA || rules==DUNGEON) && fuzz(5)==0 {slot=21+fuzz(10);}
        yaw=fuzz(120001)-60000;pitch=fuzz(44001)-22000-load64(actor(i)+PITCH);
    }
    let pressed=held&(previous^ -1);
    if fuzz(29)==0 {pressed=pressed|JUMP;}
    if fuzz(65)==0 {pressed=pressed|DASH;}
    if fuzz(280)==0 {pressed=pressed|PRONE;}
    if fuzz(62)==0 {pressed=pressed|PICK;}
    if fuzz(109)==0 {pressed=pressed|RELOAD;}
    if fuzz(230)==0 {pressed=pressed|DROP;}
    if fuzz(300)==0 {pressed=pressed|LOCK;}
    if fuzz(180)==0 {pressed=pressed|ELIXIR;}
    write_command(c,held,pressed,yaw,pitch,slot);
    require(valid_command(c),"Generated invalid frame");
}
fn verify_position(p) {
    require(game_abs(game_x(p))<=49500 && game_abs(game_z(p))<=49500,"Character escaped perimeter");
    require(game_y(p)>=ground_y(game_x(p),game_z(p)) && game_y(p)<=11000,"Character height out of bounds");
    require(mana(p)>=0 && mana(p)<=10000,"Mana outside bounds");
    require(health(p)>0 && health(p)<=load64(p+MAX_HP),"Health outside bounds");
    require(load64(p+ACTIVE)>=1 && load64(p+ACTIVE)<=max_slots && ability(p),"Empty active slot");
    let id=load64(p+GRAB);
    if id {require(load64(grab_owner(id))==seat(p)+1,"Grab ownership mismatch");}
}
// The last protocol before simulated fire. Run each stream with its
// original spread and spell rules as a separate compatibility check.
fn reference_run(id) {
    if id==DUEL {return 806867518;}
    if id==SURVIVAL {return 3380200489;}
    if id==SANDBOX {return 2826229817;}
    if id==ROYALE {return 3887239842;}
    if id==ESCAPE {return 4232623294;}
    if id==CAMPAIGN {return 109111518;}
    if id==MOBA {return 2785545656;}
    if id==RAID {return 1285005181;}
    if id==DUNGEON {return 4273054108;}
    return 3907251616;
}
fn fire_reference(id) {
    if id==DUEL {return 2670946670;}
    if id==SURVIVAL {return 3139247973;}
    if id==SANDBOX {return 713745526;}
    if id==ROYALE {return 3890620109;}
    if id==ESCAPE {return 4166331801;}
    if id==CAMPAIGN {return 3822354291;}
    if id==MOBA {return 3389209867;}
    if id==RAID {return 983352443;}
    if id==DUNGEON {return 3648258988;}
    return 2385201745;
}
fn ice_reference(id) {
    if id==DUEL {return 2808962979;}
    if id==SURVIVAL {return 2454896748;}
    if id==SANDBOX {return 3574922070;}
    if id==ROYALE {return 925299597;}
    if id==ESCAPE {return 2273830531;}
    if id==CAMPAIGN {return 1422585902;}
    if id==MOBA {return 3854506434;}
    if id==RAID {return 1980537597;}
    if id==DUNGEON {return 1878334004;}
    return 2444771357;
}
fn start_stream(value,legacy) {
    restart(value);
    if legacy {
        loose_enabled=0;
        if legacy<4 {precise_hits=0;}
        if legacy<3 {ice_physics=0;}
        if legacy==1 {fire_physics=0;}
    }
}
fn play_stream(id,n,viewer,legacy) {
    let digest=2166136261;
    rules=id;local_id=viewer;humans=2;mode=PLAY;
    build=id%3;party_builds=build|(((id+2)%3)<<2);stream=812311+id;
    start_stream(777+id,legacy);
    let i=0;
    while i<n {
        if result {start_stream(777+i+id,legacy);}
        vary_seat(0);vary_seat(1);step_pair();
        if living(actor(0)) {verify_position(actor(0));}
        if living(actor(1)) {verify_position(actor(1));}
        if i%(71+viewer*23)==0 {
            camera_update();let casters=effects();
            require(casters>0 && game_scene_ok(scene),"Replay exceeded scene capacity");
        }
        let hash=checksum();
        digest=mix_word(digest,hash);
        if viewer {
            if hash!=load64(history+i*8) {
                say("Desync in ");say(mode_name(id));say(" frame ");write_number(i);say("\n");return 0;
            }
        }else {store64(history+i*8,hash);}
        i=i+1;
    }
    let ref=ice_reference(id);
    // The katana now grazes seat 1 for two ticks in Royale (259-260).
    // Only the contact history changes. Neither hit severs a limb.
    if precise_hits && id==ROYALE {ref=1286678138;}
    // The first two detached monster parts at Campaign tick 719 now
    // contribute to the digest. The pre-prop state is unchanged.
    if loose_enabled && id==CAMPAIGN {ref=3813017781;}
    if legacy==1 {ref=reference_run(id);}
    if legacy==2 {ref=fire_reference(id);}
    if digest!=ref {
        say("Simulation changed in ");say(mode_name(id));say(" with digest ");write_number(digest);say("\n");
        return 0;
    }
    return 1;
}
fn run_game() {
    survival_init();let n=2100;history=alloc(n*8);
    scene=game_scene(world_triangles);local_points=alloc(96);grips=alloc(max_fighters*24);
    frame=alloc(frame_bytes);view=game_view();require(build_arena(),"Replay environment");
    let i=0;
    while i<=CTF {
        require(play_stream(i,n,0,1),"Legacy replay mismatch");
        require(play_stream(i,n,0,2),"Fire replay mismatch");
        require(play_stream(i,n,0,3),"Progressive ice replay mismatch");
        require(play_stream(i,n,0,4),"Finishers replay mismatch");
        require(play_stream(i,n,0,0) && play_stream(i,n,1,0),"Replay mismatch");
        i=i+1;
    }
    say("Both viewpoints matched over 21,000 mixed-input frames, plus forty legacy reference runs.\n");
    return 0;
}
