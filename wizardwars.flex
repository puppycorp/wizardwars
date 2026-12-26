import "game/app.flex";

// The dedicated host never opens a window, audio device, renderer or asset.
// Each match gets a fresh roster and world. The server buffers are reused.
fn run_server() {
    while 1 {
        if !has_seed {selected_seed=(gui_monotonic_ns()/1000)&4294967295;}
        if !room_open(0,address,service,requested_players,selected_seed) {require(0,net_error);}
        if wait_for_room() {run_room(clock,advance_ticks);}
        else if net_error {say(net_error);say("\n");}
        disconnect();
        if single_match || advance_ticks {return net_error!=0;}
    }
    return 0;
}
fn run_game() {
    let args=process_args();let argc=load64(args);let argv=args+8;
    if !arguments(argc,argv) {return 0;}
    survival_init();clock=game_clock(60,8);
    if dedicated {return run_server();}
    if replay_path {
        replay_load(replay_path);
    }else {restart(selected_seed);}
    if capture {device=render_open_headless(width,height,4);}
    else {device=render_open("Wizard Wars",width,height,GUI_RESIZABLE|GUI_HIGH_DPI);}
    require(device,"Opening OpenGL 4.5");
    graphics_init();hud_init();vr_init();
    if replay_path && advance_ticks && !capture {replay_seek(advance_ticks);}
    if address {
        if !room_open(joining,address,service,requested_players,selected_seed) {require(0,net_error);}
        if capture {
            if !wait_for_room() {require(0,net_error);}
        }else {show_lobby(3);}
    }
    if capture {screenshot();}
    else {interactive();}
    replay_flush();
    disconnect();vr_close();hud_close();graphics_close();
    render_close(device);gui_quit();
    return 0;
}
