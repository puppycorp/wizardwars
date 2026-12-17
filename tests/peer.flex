import "../game/network.flex";

// Run one end of a deterministic match. The Python harness starts two
// independent executables, then runs the actual graphical clients as well.
fn run_game() {
    let args=process_args();let argc=load64(args);let argv=args+8;
    require(argc==4,"Expected seat, port and mode");
    address="127.0.0.1";service=load64(argv+16);
    local_id=number(load64(argv+8));let expected=number(load64(argv+24));build=local_id;
    rules=expected;
    if local_id {rules=(expected+1)%7;}
    survival_init();
    // Joining after a different match leaves the guest with newer actor
    // generations. Those local addresses must never desync the wire state.
    let old=0;
    if local_id {
        restart(995);old=actor_address(0);
        require(actor_send_input(old,FIRE,FIRE,0,0,1),"Guest setup failed");
    }
    restart(network_connect(183+local_id));
    require(!actor_accepts(old),"Guest kept a stale address");
    require(network_ready(),"Initial world mismatch");
    require(rules==expected && seed==183 && load64(actor(0)+CLASS)==0 && load64(actor(1)+CLASS)==1,"Bad lobby settings");
    require(hostile(actor(0),actor(1))==(rules==DUEL || rules==ROYALE || rules==MOBA),"Wrong teams");
    let flight=0;let landed=0;
    while !result && tick<480 {
        if tick==5 && local_id==0 {game_input_sample(input,FIRE);}
        if tick==6 && local_id==0 {game_input_sample(input,0);}
        if tick==42 && local_id {game_input_sample(input,BLOCK);}
        if tick==44 && local_id {game_input_sample(input,0);}
        if rules==DUEL && tick==68 && local_id {choice=6;game_input_sample(input,FIRE);}
        if rules==DUEL && tick==69 && local_id {game_input_sample(input,0);}
        if tick==135 {choice=7;game_input_sample(input,FIRE);}
        if tick==141 {game_input_sample(input,0);}
        if tick==145 && !local_id {choice=1;mouse_y= -12500;game_input_sample(input,FIRE);}
        if tick==235 && !local_id {game_input_sample(input,0);}
        if tick==246 {mouse_x=25000;game_input_sample(input,1|SPRINT);}
        if tick==253 {game_input_sample(input,0);}
        if tick==265 {choice=8;game_input_sample(input,FIRE);}
        if tick==304 {game_input_sample(input,0);}
        if tick==332 {choice=4;mouse_y= -8000;game_input_sample(input,FIRE);}
        if tick==345 {game_input_sample(input,0);}
        require(network_step(),"Exchange failed");
        if rules==DUEL && tumbling(actor(0)) {
            if game_y(actor(0))>1000 && game_z(actor(0))>10500 {flight=1;}
            if flight && game_grounded(actor(0)) {landed=1;}
        }
    }
    if rules==DUEL {
        require(reflected==1,"Expected a remote reflect");
        require(flight && landed && !stunned(actor(0)),"Missing guest wand launch or recovery");
        require(crater_cells>10,"Missing charged impact on peer");
    }
    if rules==SURVIVAL {require(spawned==4 && team(actor(1))==1,"Co-op wave did not advance");}
    disconnect();
    return 0;
}
