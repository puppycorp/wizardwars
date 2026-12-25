import "../game/desktop.flex";

// Two independent clients sample different display rates. The guest's
// playspace is turned 90 degrees. Both blades start outside their own
// target and cross the exposed forearm in opposite directions.
fn tracked_match(hz,mouse) {
    spawn_in=5000;
    let i=0;
    while i<2 {
        let p=actor(i);equip(p,8);
        let q=add_mob(game_x(p),0,game_z(p)-1480,TROLL);
        set_angles(q,180000,0);set_health(q,240);stun(q,80);
        i=i+1;
    }
    vr_alloc_hands();vr_set_hand_mode(1,1);
    if mouse {guide_begin();}
    else if local_id {
        vr_playspace_yaw=90000;
        game_vector(vr_hand_basis+72,-1000000,0,0);
        game_vector(vr_hand_basis+120,0,0,-1000000);
    }else {
        game_vector(vr_hand_basis+72,0,0,-1000000);
        game_vector(vr_hand_basis+120,-1000000,0,0);
        // Buffer the complete gesture before starting the host clock so
        // OS scheduling cannot introduce a missing controller sample.
        while !load64(input_hand(1,14)) {
            require(network_frame(gui_monotonic_ns()/1000,0,14) && room_mask==3,"Receiving tracked controls");
            syscall(7,0,0,1,0,0,0);
        }
    }
    let frame_no=0;let previous=0;
    while previous<14 {
        let time=frame_no*60000000/hz;let due=time/1000000-previous;
        let x=960-frame_no*60*120/hz;
        if local_id {game_vector(vr_hand_pos+24,-425,-400,-x);}
        else {game_vector(vr_hand_pos+24,-x,-400,-425);}
        if mouse {
            if frame_no==2 {guide_button(1);}
            if frame_no>=2 {guide_motion(-30,0);}
            guide_frame(due,time%1000000);
        }else {vr_room_blade(due,time%1000000);}
        if !network_frame(gui_monotonic_ns()/1000,due,14) {require(0,net_error);}
        previous=time/1000000;frame_no=frame_no+1;
    }
    while tick<14 {
        if !network_frame(gui_monotonic_ns()/1000,0,14) {require(0,net_error);}
        syscall(7,0,0,1,0,0,0);
    }
    i=0;
    while i<2 {
        let q=actor(2+i);let sev=load64(q+SEVERED);
        require(vr_blade_direct(actor(i)) && health(q)==177 && (sev&7)==(2<<i) &&
            arm_cut(sev,2+i)>1000,"Wrong arm in a tracked socket match");
        i=i+1;
    }
    require(severed_next==2 && (!local_id || game_client_ack(replica)==14),"Unconfirmed tracked strikes");
    disconnect();return 0;
}

// A native client with real controls and clock, without a display. Mirror
// the desktop's send/receive cadence, including frames between server ticks.
fn scripted_input(t) {
    if t==5 && !local_id {game_input_sample(input,FIRE);}
    if t==6 && !local_id {game_input_sample(input,0);}
    if t==41 && local_id {game_input_sample(input,BLOCK);}
    if t==44 && local_id {game_input_sample(input,0);}
    if rules==DUEL && t==68 && local_id {choice=6;game_input_sample(input,THIRD);}
    if rules==DUEL && t==69 && local_id {game_input_sample(input,0);}
    if t==135 {choice=7;game_input_sample(input,FIRE);}
    if t==141 {game_input_sample(input,0);}
    if t==145 && !local_id {choice=1;mouse_y= -12500;game_input_sample(input,FIRE);}
    if t==235 && !local_id {game_input_sample(input,0);}
    if t==246 {mouse_x=25000;game_input_sample(input,1|SPRINT);}
    if t==253 {game_input_sample(input,0);}
    if t==265 {choice=8;game_input_sample(input,FIRE);}
    if t==304 {game_input_sample(input,0);}
    if t==332 {choice=4;mouse_y= -8001;game_input_sample(input,FIRE);}
    if t==345 {game_input_sample(input,0);}
    if t==366 {game_input_sample(input,ELIXIR|DASH|LOCK|PICK|8);}
    if t==367 {game_input_sample(input,0);}
    if t==392 && rules==MOBA {choice=26;}
}
fn run_game() {
    let args=process_args();let argc=load64(args);let argv=args+8;
    require(argc>=6 && argc<=8,"Expected role, port, mode, players, ticks and optional display rate and mouse");
    let role=number(load64(argv+8));let port=load64(argv+16);
    let expected=number(load64(argv+24));let count=number(load64(argv+32));let limit=number(load64(argv+40));
    build=role%3;rules=expected;
    if role {rules=(expected+1)%(CTF+1);}
    survival_init();
    // Joining after a different match leaves the guest with newer actor
    // generations. Those local addresses must never desync the wire state.
    let old=0;
    if role {
        restart(995);old=actor_address(0);
        require(actor_send_input(old,FIRE,FIRE,0,0,1),"Guest setup failed");
    }
    if !room_open(role,"127.0.0.1",port,count,183+role) || !wait_for_room() {require(0,net_error);}
    require(!actor_accepts(old),"Guest kept a stale address");
    require(rules==expected && seed==183 && humans==count && load64(self()+CLASS)==build,"Bad lobby settings");
    require(hostile(actor(0),actor(1))==(rules==DUEL || rules==ROYALE || rules==MOBA || rules==CTF),"Wrong teams");
    if argc>=7 {return tracked_match(number(load64(argv+48)),argc==8 && same(load64(argv+56),"mouse"));}
    let flight=0;let landed=0;let at=0;let clock=game_clock(60,8);
    let predicted=0;let seen=0;let recoiled=0;
    while !result && tick<limit {
        while at<=tick {scripted_input(at);at=at+1;}
        let now=gui_monotonic_ns()/1000;
        if !network_frame(now,game_advance(clock,now),limit) {require(0,net_error);}
        if !room_host && tick!=seen {
            let hash=checksum();let previous=load64(self()+YAW);
            if network_view(now) {
                if previous!=load64(self()+YAW) {predicted=1;}
                network_restore();
            }
            require(checksum()==hash,"Predicted view modified game state");
            seen=tick;
        }
        if rules==DUEL && reflected && tick<68 && game_z(actor(1))< -9000 && mana(actor(1))<9000 {
            recoiled=1;
        }
        if rules==DUEL && tumbling(actor(0)) {
            if game_y(actor(0))>1000 && game_z(actor(0))>10500 {flight=1;}
            if flight && game_grounded(actor(0)) {landed=1;}
        }
        syscall(7,0,0,1,0,0,0);
    }
    if rules==DUEL && limit==480 {
        require(reflected==1 && recoiled,"Expected a remote reflect, defender recoil and mana cost");
        require(flight && landed && !stunned(actor(0)),"Missing guest wand launch or recovery");
        require(crater_cells>10,"Missing charged impact on peer");
    }
    if rules==SURVIVAL && limit==480 {
        require(spawned==4 && team(actor(1))==1,"Co-op wave did not advance");
    }
    if role && limit>60 {require(game_client_ack(replica)>0,"Input never acknowledged");}
    if predicted {say("Local view predicted ahead of server\n");}
    say("Departed mask ");write_number(departed);say("\n");
    disconnect();return 0;
}
