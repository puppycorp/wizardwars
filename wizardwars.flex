import "game/app.flex";

fn run_game() {
    let args=process_args();let argc=load64(args);let argv=args+8;
    if !arguments(argc,argv) {return 0;}
    survival_init();
    restart(network_connect(selected_seed));
    clock=game_clock(60,8);
    if capture {device=render_open_headless(width,height,4);}
    else {device=render_open("Wizard Wars",width,height,GUI_RESIZABLE|GUI_HIGH_DPI);}
    require(device,"Opening OpenGL 4.5");
    graphics_init();hud_init();
    require(network_ready(),"Peer unavailable or world does not match");
    if capture {screenshot();}
    else {interactive();}
    disconnect();hud_close();graphics_close();
    render_close(device);gui_quit();
    return 0;
}
