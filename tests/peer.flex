import "../game/network.flex";

// A native client with real controls and clock, without a display. Mirror
// the desktop's send/receive cadence, including frames between server ticks.
fn scripted_input(t) {
    if t==5 && !local_id {game_input_sample(input,FIRE);}
    if t==6 && !local_id {game_input_sample(input,0);}
    if t==41 && local_id {game_input_sample(input,BLOCK);}
    if t==44 && local_id {game_input_sample(input,0);}
    if rules==DUEL && t==68 && local_id {choice=6;game_input_sample(input,FIRE);}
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
    require(argc==6,"Expected role, port, mode, players and ticks");
    let role=number(load64(argv+8));let port=load64(argv+16);
    let expected=number(load64(argv+24));let count=number(load64(argv+32));let limit=number(load64(argv+40));
    build=role%3;rules=expected;
    if role {rules=(expected+1)%(DUNGEON+1);}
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
    require(hostile(actor(0),actor(1))==(rules==DUEL || rules==ROYALE || rules==MOBA),"Wrong teams");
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
