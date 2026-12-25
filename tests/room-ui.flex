import "../game/app.flex";

// Feed the actual menu and gameplay event handlers, including the guest
// loading a different mode from the one selected on their own computer.
global ui_event=0;
fn press_key(code) {
    store64(ui_event,GUI_KEY_DOWN);store64(ui_event+16,code);handle_event(ui_event);
    store64(ui_event,GUI_KEY_UP);handle_event(ui_event);
}
fn click_at(x,y) {
    store64(ui_event,GUI_MOUSE_DOWN);store64(ui_event+24,x);store64(ui_event+32,y);
    store64(ui_event+56,1);handle_event(ui_event);
    store64(ui_event,GUI_MOUSE_UP);handle_event(ui_event);
}
fn type_address(s) {
    while load8(s) {
        let c=load8(s);
        if c==46 {press_key(55);}
        else if c==48 {press_key(39);}
        else {press_key(29+c-48);}
        s=s+1;
    }
}
fn wizard_name(class) {
    if class==1 {return "LUMEN7";}
    if class==2 {return "WILLOW99";}
    return "SOLAR";
}
fn type_name(s) {
    while load8(s) {
        let c=load8(s);
        if c>=65 {press_key(4+c-65);}
        else {press_key(29+c-48);}
        s=s+1;
    }
}
fn ui_frame(path) {
    present(0);
    require(render_capture_png(device,path,width,height,0),"Capture multiplayer menu");
}
fn run_game() {
    let args=process_args();let argv=args+8;
    require(load64(args)==3,"Expected player and port");
    let role=number(load64(argv+8));let port=load64(argv+16);
    survival_init();clock=game_clock(60,8);
    device=require(render_open_headless(width,height,4),"Opening OpenGL 4.5");
    graphics_init();hud_init();hud_scale();ui_event=gui_event();
    restart(183+role);change_mode(MENU);
    press_key(16);require(arena_id==VAULT,"M selects The Vault");
    press_key(16);require(arena_id==MINISTRY,"M selects The Ministry");
    click_at(menu_left()+110,menu_top()+447);
    require(arena_id==COURTYARD,"Map row returns to Courtyard");
    press_key(16);press_key(34);
    require(rules==ESCAPE && arena_id==COURTYARD,"Dedicated modes restore their own map");
    press_key(30);
    if !role {
        press_key(31);press_key(11);
        require(lobby==1 && rules==SURVIVAL,"Choose Survival and Host");
        click_at(sw/2+206,sh/2+43);press_key(GUI_KEY_RIGHT);
        require(requested_players==4,"Room size controls");
    }else {
        press_key(43);if role==2 {press_key(43);}
        click_at(menu_left()+351,menu_top()+620);
        require(lobby==2 && build==role,"Pick a build and Join");
    }
    type_address("127.0.0.1");press_key(43);type_address(port);
    require(same(lobby_ip,"127.0.0.1") && same(lobby_port,port),"IP or port entry");
    if role {press_key(43);}else {click_at(sw/2+100,sh/2-8);}
    type_name("RESETME");press_key(76);type_name(wizard_name(role));
    if role==2 {press_key(4);}
    require(same(local_name(),wizard_name(role)) && same(lobby_ip,"127.0.0.1"),"Optional wizard name");
    if !role {ui_frame("target/room-host.png");}
    if role==1 {ui_frame("target/room-join.png");}
    click_at(sw/2,sh/2+143);
    require(lobby==3 && room_stage==WAITING,"Open waiting room");
    while lobby==3 {
        if !role && room_stage==WAITING && room_count()==3 {
            ui_frame("target/room-wait.png");press_key(40);
        }
        if lobby_poll() {change_mode(PLAY);}
        syscall(7,0,0,2,0,0,0);
    }
    require(!lobby && mode==PLAY && room_stage==LIVE && humans==3 && seed==183 &&
        rules==SURVIVAL && player_build(local_id)==role,"Launch a three-player room early");
    let i=0;
    while i<humans {
        require(same(room_name(i),wizard_name(player_build(i))),"Name and build stayed together");
        i=i+1;
    }
    store64(ui_event,GUI_KEY_DOWN);store64(ui_event+16,26);handle_event(ui_event);
    require(run_room(clock,72),"Drive multiplayer character");
    require(game_z(self())< -1000,"Live movement from UI");
    if !role {
        store64(ui_event+16,43);handle_event(ui_event);
        require(holding_help,"Open player list");ui_frame("target/room-board.png");
        store64(ui_event,GUI_KEY_UP);handle_event(ui_event);
    }
    if role==1 {ui_frame("target/room-play.png");}
    store64(ui_event,GUI_FOCUS);store64(ui_event+16,0);handle_event(ui_event);
    require(!game_input_held(input) && mode==PLAY,"Focus releases input without pausing");
    press_key(GUI_KEY_ESCAPE);
    require(mode==MENU && !room_stage && humans==1 && !local_id && build==role && running,
        "Leave multiplayer and restore local selection");
    if role {require(rules==DUEL && seed==183+role,"Restore guest's mode and seed");}
    press_key(40);require(mode==PLAY && !tick,"Start solo after disconnect");
    hud_close();graphics_close();render_close(device);gui_quit();
    return 0;
}
