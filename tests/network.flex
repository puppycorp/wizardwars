import "../game/lobby.flex";
import "tracked-room.flex";

fn baseline(id,size,seat_id) {
    replication_clear();net_error=0;
    rules=id;humans=size;local_id=seat_id;party_builds=0;
    let i=0;
    while i<size {party_builds=party_builds|((i%3)<<(2*i));i=i+1;}
    restart(183);authority_start();
    let n=snapshot_for(local_id,publish_turn());
    require(apply_snapshot(frame_buffer,n,1,0),"Initial snapshot");
    require(game_client_self(replica)==net_id(local_id) && game_client_count(replica)==size,"Seat assignment");
}
fn submit(held,pressed,yaw,pitch,slot) {
    write_command(decoded,held,pressed,yaw,pitch,slot);
    let seq=queue_control(decoded);
    require(seq && game_client_sent(replica),"Queue client command");
    require(accept_control(local_id,control,48),"Accept valid command");
    return seq;
}
fn input_checks() {
    baseline(MOBA,10,9);
    require(team(self())==2 && player_build(9)==0 && team(actor(8))==1,"Alternating human teams");
    submit(1048575,1048575,-360000,-179999,30);
    require(!accept_control(9,control,48),"Reject duplicate sequence");
    game_server_step(authority);collect_control(9);
    let c=command(9);
    require(load64(c)==1048575 && load64(c+8)==1048575 && load64(c+16)== -360000 &&
            load64(c+24)== -179999 && load64(c+32)==30,"Every command bit survives transport");
    game_server_step(authority);collect_control(9);
    require(load64(c)==1048575 && !load64(c+8) && !load64(c+16) && !load64(c+24) && !load64(c+32),
        "Never repeat press, aim or slot on an empty turn");
    submit(1,DASH,310000,180000,6);submit(2,FIRE,90000,1,0);
    game_server_step(authority);collect_control(9);
    require(load64(c)==2 && load64(c+8)==(DASH|FIRE) && load64(c+16)==360000 &&
        load64(c+24)==180000 && load64(c+32)==6,"Two credited inputs merge into one bounded turn");
    let i=0;
    while i<7 {game_server_step(authority);collect_control(9);i=i+1;}
    require(!load64(c),"Lost inputs release held controls");
    baseline(SANDBOX,2,1);
    write_command(decoded,1,0,0,0,1);
    require(queue_control(decoded)==1,"First sequence on a fresh match");
    require(!accept_control(1,control,40) && !accept_control(1,control,56),"Reject malformed input size");
    store64(control+8,2);require(!accept_control(1,control,48),"Reject skipped sequence");
    store64(control+8,1);store64(control+16,65536);
    require(!accept_control(1,control,48),"Reject invalid SDK buttons");
    store64(control+16,0);store64(control+40,26<<24);
    require(!accept_control(1,control,48),"Reject market orders outside Nexus");
    require(!decode_control(decoded,control,1<<30),"Reject reserved bits");
    store64(control+40,0);
    require(accept_control(1,control,48),"Rejected command did not consume the sequence");
    baseline(SANDBOX,2,1);
    i=0;
    while i<16 {submit(1,0,0,0,0);i=i+1;}
    require(!queue_control(decoded),"Bounded client input window");
    store64(control+8,17);require(!accept_control(1,control,48),"Bounded host input window");
    authority_turn(3,-1);
    require(game_z(self())==8895,"A backlog cannot speed up the player");
}
fn prediction_checks() {
    baseline(SURVIVAL,4,3);
    let start=checksum();let previous=game_z(self());
    submit(SPRINT|1,JUMP,20001,-15,0);
    require(predict_controls() && !game_client_due(replica),"Predict local input");
    require(network_view(1000) && game_z(self())<previous && game_y(self())>0 &&
        load64(self()+YAW)==20001 && load64(self()+PITCH)== -15,"Immediate movement and aim");
    network_restore();
    require(checksum()==start,"Prediction leaked into the world");
    authority_turn(15,-1);
    let digest=publish_turn();let n=snapshot_for(3,digest);
    // Act as the client again. The same turn must replay from its baseline.
    restart(183);
    require(apply_snapshot(frame_buffer,n,0,18) && game_client_ack(replica)==1 &&
        checksum()==digest && !game_client_pending(replica),"Authoritative turn and acknowledgement");
    require(!apply_snapshot(frame_buffer,n,0,19),"Reject a stale turn");
    baseline(SANDBOX,2,1);
    start=checksum();
    submit(FIRE|1,DASH|FIRE,0,0,1);
    require(predict_controls() && checksum()==start && mana(self())==10000 && !actor_fire_ticks(1),
        "Predicting a dash cannot spend mana, charge or cast");
    // A server-side obstruction changes the confirmed position. A later
    // pending input must be replayed from that correction, not the old pose.
    submit(8,0,1500,0,0);require(predict_controls(),"Second prediction");
    let old=game_entity_z(game_client_local(replica));
    game_server_step(authority);collect_control(1);
    tick=1;let p=self();game_place(p,6000,0,11000);bounds(p);
    n=snapshot_for(1,publish_turn());
    require(game_client_receive(replica,frame_buffer,n-8)==1 && game_client_due(replica)==1 &&
        predict_controls() && game_entity_z(game_client_local(replica))>old+1000 &&
        game_entity_x(game_client_local(replica))>6000,"Replay from authoritative pose");
    baseline(ROYALE,8,7);
    n=snapshot_for(7,publish_turn());
    // Tamper with the public seat field while retaining a valid SDK row.
    store64(frame_buffer+48+56,0);
    require(game_client_receive(replica,frame_buffer,n-8)==0,"No duplicate authoritative ticks");
    game_client_reset(replica);
    require(!apply_snapshot(frame_buffer,n,1,0),"Reject a spoofed self seat");
    baseline(ROYALE,8,7);
    n=snapshot_for(7,publish_turn());game_client_reset(replica);
    store64(frame_buffer+n-8,load64(frame_buffer+n-8)^1);
    require(!apply_snapshot(frame_buffer,n,1,0),"Reject a divergent world");
}
fn party_checks() {
    baseline(SURVIVAL,8,7);
    let i=0;
    while i<8 {
        require(fits(actor(i),game_x(actor(i)),0,game_z(actor(i)),1800),"Clear multiplayer spawn");
        if i<7 {set_health(actor(i),0);}
        i=i+1;
    }
    leave_turn(1);
    let m=add_mob(0,0,-7400,SPIDER);wave_routes();
    require(nearest_enemy(m,humans)==actor(7) && load64(extra_routes+6*10201*8+world_cell(0,-7400)*8),
        "Enemies find a surviving player beyond the second seat");
    step_pair();require(!result,"Co-op continues while player eight is alive");
    revive_team();
    require(health(actor(0))==50 && !living(actor(1)) && living(actor(6)),"Revive allies, skip leavers");
    while alive<mob_limit {require(add_mob(0,0,-9000,TROLL),"Fill monster pool");}
    require(!add_mob(0,0,-9000,TROLL) && living(actor(71)),"Eight humans and 64 enemies fit");
    baseline(DUEL,2,0);
    round_wait=90;authority_turn(1,0);
    require(result==1 && score_a==duel_score() && !round_wait,"Duel forfeit between rounds");
    baseline(MOBA,10,0);
    authority_turn(511,0);
    require(!result && !player_present(9) && living(actor(9)) && actor_trigger(9)==11,
        "A bot takes over a departed lane hero");
    baseline(SANDBOX,4,3);
    write_command(command(3),FIRE,FIRE,0,0,10);step_pair();
    require(ability(self())==BUILD_TOOL,"The fourth player can build");
}
fn deflection_turn(viewer) {
    baseline(DUEL,2,viewer);
    // Strafe while the other seat charges, then catch the shot off centre
    // without turning. Both seats must see the same lateral kick and fee.
    let q=actor(1);
    while tick<134 && !reflected {
        let fire=0;if tick<90 {fire=FIRE;}
        let keys=0;if tick<8 {keys=4;}else if tick>=122 {keys=BLOCK;}
        write_command(command(0),fire,fire&(load64(actor(0)+HELD)^ -1),0,0,1);
        write_command(command(1),keys,keys&(load64(q+HELD)^ -1),0,0,2);
        require(step_pair(),"Missing duel turn");
    }
    require(reflected==1 && game_abs(load64(q+WARD_U))>ward_flat && load64(q+VX)*load64(bolt(0)+32)<0 &&
        load64(q+SHIELD_PAID)>0 && load64(q+SHIELD_PAID)<2900,"Missing lateral deflection");
    return checksum();
}
fn debris_turn(viewer) {
    baseline(SANDBOX,2,viewer);
    let p=actor(1);
    spawn_fragment(game_x(p),740,game_z(p)-2000,ROCK,199,0,31,297);
    while tick<10 {require(step_pair(),"Missing sandbox turn");}
    require(health(p)<100 && load64(p+TOAST),"Flying rock hits the second seat");
    return checksum();
}
fn raid_checks() {
    let hit=debris_turn(0);
    require(hit==debris_turn(1),"Hit notification did not desync remote debris");

    baseline(RAID,6,3);
    let boss=sovereign();let hp=health(boss);
    require(species(boss)==KING && hp>5000 && !wand_impact(boss,0,0,610),"Giant boss resists knockdowns");
    let n=piece_count;
    while tick<king_impact(1)-1 {require(step_pair(),"Encounter stopped early");}
    require(actor_heavy(humans)==1 && !crater_cells && health(actor(0))==100,
        "Long two-handed windup does no early damage");
    step_pair();
    require(crater_cells>20 && rubble_next && health(actor(0))==100,"Fists hit before shock front reaches players");
    while tick<178 {require(step_pair(),"Encounter stopped early");}
    write_command(command(0),JUMP,JUMP,0,0,0);
    write_command(command(1),BLOCK,BLOCK,0,0,0);
    step_pair();write_command(command(0),0,0,0,0,0);write_command(command(1),BLOCK,0,0,0,0);
    while tick<213 {require(step_pair(),"Encounter stopped early");}
    require(health(actor(0))==100 && health(actor(1))==100 && health(actor(2))==78 && tumbling(actor(2)),
        "Jump and block stop the advancing wave, standing still is punished");
    while tick<235 {require(step_pair(),"Encounter stopped early");}
    require(piece_count<n,"Wave shears the perimeter supports");
    write_command(command(1),0,0,0,0,0);
    while tick<king_duration(1)+king_duration(2) {
        let block=0;if incoming(actor(0)) {block=BLOCK;}
        write_command(command(0),block,block,0,0,0);require(step_pair(),"Volley stopped early");
    }
    require(reflected && health(boss)<hp,"Volley can be reflected into the King");
    step_pair();
    require(actor_heavy(humans)==3 && game_y(king_mark(0)),"Eruptions mark living players");
    let marked=game_x(king_mark(0));
    write_command(command(0),4,0,0,0,0);
    while actor_windup(humans)<76 {require(step_pair(),"Encounter stopped early");}
    write_command(command(0),0,0,0,0,0);
    require(game_x(king_mark(0))==marked && range2(actor(0),king_mark(0))>king_pit*king_pit,
        "An eruption stays at the warned location");
    let a=health(actor(0));let b=health(actor(1));
    while actor_windup(humans)<king_impact(3) {require(step_pair(),"Encounter stopped early");}
    require(health(actor(0))==a && health(actor(1))<=b-25,"Walking out of the mark evades the impact");
    while actor_heavy(humans)==3 || actor_windup(humans)<king_impact(4)-1 {require(step_pair(),"Encounter stopped early");}
    game_place(actor(0),0,0,5550);bounds(actor(0));a=health(actor(0));
    step_pair();
    require(health(actor(0))==a-28 && tumbling(actor(0)),"Claws connect on the committed swing");
    set_health(boss,0);step_pair();require(!result && king_fall==1,"Wait for the kneeling pose");
    while !result && king_fall<163 {require(step_pair(),"Encounter stopped early");}
    require(result==1 && king_fall==162,"Boss victory after the collapse");
    baseline(RAID,2,0);
    require(health(sovereign())<hp && !king_fall && !crater_cells,"Smaller party starts with a fresh arena and boss");
    set_health(actor(0),0);step_pair();require(!result,"Keep the room live for the final survivor");
    set_health(actor(1),0);step_pair();require(result== -1,"No allies left ends the hunt");
}
fn dungeon_net_step(viewer) {
    baseline(DUNGEON,2,viewer);
    let i=humans;
    while i<max_fighters {
        if living(actor(i)) {set_health(actor(i),0);}
        i=i+1;
    }
    dungeon_reserve=0;alive=enemies_left();
    step_pair();
    require(dungeon_cleared,"Dungeon floor cleared across peers");
    i=0;
    while i<2 {
        let p=actor(i);
        game_place(p,0,0,dungeon_gate_z);bounds(p);
        i=i+1;
    }
    while dungeon_floor==1 && tick<200 {require(step_pair(),"Dungeon descent stalled");}
    require(dungeon_floor==2,"Peers descended to floor 2");
    return checksum();
}
fn dungeon_net_checks() {
    baseline(DUNGEON,4,3);
    require(team(self())==1 && dungeon_floor==1,"Four-player dungeon party");
    submit(0,0,0,0,21);
    game_server_step(authority);collect_control(3);
    require(load64(command(3)+32)==21,"Dungeon shrine command survives transport");
    let h0=dungeon_net_step(0);
    require(h0==dungeon_net_step(1),"Dungeon clear and descent matched across peers");
}
fn ctf_net_checks() {
    baseline(CTF,6,3);
    require(team(self())==2 && ctf_roster()==6,"Six-player CTF roster");
    let p=actor(0);let bz1=ctf_base_z(1);let bz2=ctf_base_z(2);
    // Move seat 0 straight to red flag, pick up, toss forward, let seat 2 pick up & carry home.
    game_place(p,0,ground_y(0,bz2),bz2);bounds(p);
    require(step_pair(),"CTF pickup turn");
    require(ctf_carrying(p)==1,"Seat 0 picked up red flag");
    write_command(command(0),0,DROP,0,0,0);
    require(step_pair(),"CTF toss turn");
    require(ctf_carrying(p)== -1 && load64(flag_at(1)+FLAG_STATE)==FLAG_DROPPED,"CTF flag tossed");
    let h0=checksum();
    // Replay the exact same setup on a fresh baseline and confirm identical digest.
    baseline(CTF,6,3);p=actor(0);
    game_place(p,0,ground_y(0,bz2),bz2);bounds(p);
    require(step_pair(),"CTF replay pickup turn");
    write_command(command(0),0,DROP,0,0,0);
    require(step_pair(),"CTF replay toss turn");
    require(checksum()==h0,"CTF state diverged across identical peer turns");
    require(load64(flag_at(0)+FLAG_Z)==bz1,"Blue flag remains home");
}
// A busy guest can have more than a frame's read budget already queued
// when the host publishes its last knockout and closes the socket.
fn closing_guest(complete) {
    let pair=alloc(8);
    require(!syscall(53,1,2049,0,pair,0,0),"Nonblocking local socket pair");
    stream_open(0,load64(pair)&4294967295,0);stream_open(1,load64(pair)>>32,0);
    baseline(DUEL,2,1);
    score_a=duel_score()-1;set_health(actor(1),1);
    while !result && tick<64 {
        game_server_step(authority);
        let edge=0;if !tick {edge=FIRE;}
        write_command(command(0),0,edge,0,0,1);write_command(command(1),0,0,0,0,0);
        step_pair();
        let n=snapshot_for(1,publish_turn());
        if !result || complete {require(stream_send(1,frame_buffer,n),"Buffer the closing snapshots");}
    }
    require(tick>8 && result && fallen(actor(1)),"Host published a finishing shot");
    stream_close(1);
    let digest=checksum();let final=tick;
    // Keep the original SDK seats and read the queued snapshots as guest.
    restart(183);score_a=duel_score()-1;set_health(actor(1),1);
    let ok=guest_frame(50,1,0);
    if complete {
        require(ok && !net_error && result && tick==final && checksum()==digest && fallen(self()),
            "A closed write side cannot hide the final knockout");
    }else {
        require(!ok && net_error && !result,"A missing final turn is a real disconnect");
    }
    stream_close(0);
}
fn run_game() {
    survival_init();replication_init();
    require(!valid_name(65<<8) && !valid_name(127) && !valid_name(-1) && valid_name(0),
        "Reject hidden trailing bytes and invalid name characters");
    require(set_name("wizard12") && same(local_name(),"WIZARD12") && valid_name(load64(local_name())),
        "Normalize a command-line name");
    input_checks();prediction_checks();tracked_room_checks();party_checks();
    let deflected=deflection_turn(0);
    require(deflected==deflection_turn(1),"The two seats disagree on the wing return");
    raid_checks();dungeon_net_checks();ctf_net_checks();
    init_impacts();streams=alloc(max_players*stream_bytes);
    closing_guest(0);closing_guest(1);replication_clear();
    say("Multiplayer controls, prediction, authority, departures and party rules passed.\n");
    return 0;
}
