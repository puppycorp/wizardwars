import "hud.flex";
import "audio.flex";

global window=0;
global running=1;
global clock=0;
global capture=0;
global advance_ticks=0;
global quiet=0;
global selected_seed=0;
global has_seed=0;

fn change_mode(next) {
    if next==PAUSE && peer<0 {actor_firebolt(local_id,0,0,1);}
    clear_input();holding_help=0;market_open=0;hover_x= -1;hover_y= -1;
    game_clock_reset(clock);pose_phase=1000;
    if window {
        if !gui_relative_mouse(window,next==PLAY && !overview) && next==PLAY {
            say("Relative mouse unavailable. Use the arrow keys to turn.\n");
        }
    }
    mode=next;
}
fn key_bit(code) {
    if code==225 || code==229 {return SPRINT;}
    if code==224 || code==228 {return CROUCH;}
    if code==44 {return JUMP;}
    if code==29 {return PRONE;}
    if code==20 {return BLOCK;}
    if code==21 {return RELOAD;}
    if code==8 {return PICK;}
    if code==10 {return DROP;}
    if code==15 {return LOCK;}
    if code==9 {return DASH;}
    if code==27 {return ELIXIR;}
    if code==GUI_KEY_LEFT {return TURN_LEFT;}
    if code==GUI_KEY_RIGHT {return TURN_RIGHT;}
    return game_move_key(code);
}
fn enter_menu() {
    disconnect();
    if local_id {build=guest_build;}
    local_id=0;humans=1;address=0;net_error=0;
    restart(seed);change_mode(MENU);
}
fn choose_match(id,class) {
    rules=id;build=class;restart(seed);
}
fn menu_action(code,click) {
    if mode!=MENU && (code==16 || (humans==2 && (code==40 || click))) {
        enter_menu();return 1;
    }
    if mode==MENU {
        if lobby {
            if click && hover(sw/2-206,sh/2+142,412,39) {close_lobby();return 1;}
            if lobby==3 {return 0;}
            if code==40 || (click && hover(sw/2-185,sh/2+72,370,50)) {
                if lobby_start() {change_mode(PLAY);}
            }else {lobby_type(code);}
            return 1;
        }
        if code==11 || (click && hover(menu_left()+211,menu_top()+597,99,52)) {show_lobby(1);return 1;}
        if code==13 || (click && hover(menu_left()+320,menu_top()+597,99,52)) {show_lobby(2);return 1;}
        let first=0;let count=5;
        if rules>=CAMPAIGN {first=CAMPAIGN;count=2;}
        if code==25 || (click && hover(menu_left()+201,menu_top()+143,218,40)) {
            if first {choose_match(DUEL,build);}
            else {choose_match(CAMPAIGN,build);}
            return 1;
        }
        if code==82 || code==81 {
            let d=1;if code==82 {d=count-1;}
            choose_match(first+(rules-first+d)%count,build);return 1;
        }
        if code==GUI_KEY_RIGHT || code==GUI_KEY_LEFT || code==43 {
            let d=1;if code==GUI_KEY_LEFT {d=2;}
            choose_match(rules,(build+d)%3);return 1;
        }
        if code>=30 && code<30+count {choose_match(first+code-30,build);return 1;}
        if click {
            let x=menu_left();let y=menu_top();let i=0;
            while i<count {
                if hover(x,y+192+i*48,420,43) {choose_match(first+i,build);return 1;}
                i=i+1;
            }
            i=0;
            while i<3 {
                if hover(x+i*143,y+495,133,44) {choose_match(rules,i);return 1;}
                i=i+1;
            }
            if !hover(x,y+597,200,52) {return 0;}
        }
    }
    if code==40 || click {
        if mode==LOST || mode==MENU {restart(seed);}
        change_mode(PLAY);return 1;
    }
    return 0;
}
fn handle_event(e) {
    let kind=gui_event_kind(e);
    let code=gui_event_code(e);
    let down=kind==GUI_KEY_DOWN;
    if kind==GUI_QUIT || kind==GUI_CLOSE {running=0;return 0;}
    if down && gui_event_repeat(e) {return 0;}
    if down && code==GUI_KEY_ESCAPE {
        if lobby {close_lobby();return 1;}
        if market_open {market_open=0;return 1;}
        if mode==PLAY && !overview && humans==1 {change_mode(PAUSE);}
        else {running=0;}
        return 0;
    }
    if overview {return 0;}
    if kind==GUI_FOCUS && mode==PLAY {
        if !code {
            if peer<0 {change_mode(PAUSE);}
            else {clear_input();holding_help=0;market_open=0;}
        }else if window {gui_relative_mouse(window,1);}
        return 0;
    }
    if mode!=PLAY {
        let click=kind==GUI_MOUSE_DOWN && gui_event_button(e)==1;
        if click || kind==GUI_MOUSE_MOVE {
            let w=width;let h=height;
            if window {w=gui_width(window);h=gui_height(window);}
            hover_x=gui_event_x(e)*sw/as_max(1,w);hover_y=gui_event_y(e)*sh/as_max(1,h);
        }
        if down {return menu_action(code,0);}
        if click {return menu_action(0,1);}
        return 0;
    }
    let bit=0;
    if down || kind==GUI_KEY_UP {
        if code==43 {holding_help=down;return 1;}
        if down && code==5 && rules==MOBA {market_open=!market_open;return 1;}
        if down && code>=30 && code<=39 {
            choice=code-29;
            if market_open {choice=choice+20;}
            return 1;
        }
        bit=key_bit(code);
    }
    if kind==GUI_MOUSE_DOWN || kind==GUI_MOUSE_UP {
        down=kind==GUI_MOUSE_DOWN;
        if gui_event_button(e)==1 {bit=FIRE;}
        if gui_event_button(e)==3 {bit=ALT;}
        if gui_event_button(e)==2 {bit=THIRD;}
    }
    if bit {
        let held=game_input_held(input);
        if down {game_input_sample(input,held|bit);}
        else {game_input_sample(input,held&(bit^ -1));}
    }
    if kind==GUI_MOUSE_MOVE {
        mouse_x=mouse_x+gui_event_dx(e)*105;mouse_y=mouse_y-gui_event_dy(e)*105;
    }
    if kind==GUI_WHEEL && gui_event_dy(e) {
        choice=11;if gui_event_dy(e)<0 {choice=12;}
    }
    return 1;
}
fn advance(now) {
    if mode!=PLAY || overview {return 0;}
    let count=game_advance(clock,now);
    while count>0 && !result && !net_error {
        network_step();
        count=count-1;
    }
    if result || net_error {disconnect();change_mode(LOST);}
    return 1;
}
fn present(swap) {
    draw_world();draw_hud();
    require(render_finish(device,swap),"Frame presentation");
}
fn interactive() {
    window=render_window(device);
    gui_gl_swap_interval(window,1);
    if !quiet && !overview && !open_audio() {say("No audio device. Continuing silently.\n");}
    let e=gui_event();
    change_mode(mode);
    while running {
        let start=gui_monotonic_ns()/1000;
        while running && gui_poll(e) {handle_event(e);}
        if running {
            if mode==MENU {
                menu_tick=start/16667%36000;
                if lobby_poll() {change_mode(PLAY);}
            }
            advance(start);pump_audio();
            if mode==PLAY && !overview {pose_phase=game_clock_alpha(clock)/1000;}
            width=gui_pixel_width(window);height=gui_pixel_height(window);
            if width>=64 && height>=64 && width<=height*64 && height<=width*64 {
                present(1);
            }else {gui_wait(20);}
            let remaining=6944-(gui_monotonic_ns()/1000-start);
            if mode!=PLAY || overview {gui_wait(24);}
            else if remaining>1000 {gui_delay(remaining/1000);}
        }
    }
    gui_relative_mouse(window,0);close_audio();
}
fn screenshot() {
    if mode==PLAY && !overview {
        while advance_ticks>0 && !result && !net_error {
            network_step();advance_ticks=advance_ticks-1;
        }
        if net_error {require(0,net_error);}
        if result {mode=LOST;}
    }
    present(0);
    require(render_capture_png(device,capture,width,height,0),"Writing capture");
    require(!render_gl(device,"glGetError",0,0,0,0,0,0),"OpenGL error");
}
fn parse_rules(value) {
    if same(value,"duel") {return DUEL;}
    if same(value,"survival") {return SURVIVAL;}
    if same(value,"sandbox") {return SANDBOX;}
    if same(value,"royale") {return ROYALE;}
    if same(value,"escape") {return ESCAPE;}
    if same(value,"campaign") {return CAMPAIGN;}
    if same(value,"moba") {return MOBA;}
    require(0,"Unknown game mode");return 0;
}
fn parse_build(value) {
    if same(value,"ember") {return 0;}
    if same(value,"tempest") {return 1;}
    if same(value,"weaver") {return 2;}
    require(0,"Unknown build");return 0;
}
fn arguments(argc,argv) {
    let i=1;let title=0;
    while i<argc {
        let arg=load64(argv+i*8);
        if same(arg,"--map") {overview=1;}
        else if same(arg,"--mute") {quiet=1;}
        else if same(arg,"--blade") {start_slot=8;}
        else if same(arg,"--menu") {title=1;}
        else if same(arg,"--help") {
            say("Usage: target/wizardwars [--mode duel|survival|sandbox|royale|escape|campaign|moba] [--build ember|tempest|weaver]\n");
            say("  [--seed N] [--map] [--blade] [--mute] [--capture PNG [--ticks N | --menu]]\n");
            say("  [--host IP | --join IP] [--port N]  (trusted two-player LAN, default 42420)\n");
            return 0;
        }else if same(arg,"--capture") || same(arg,"--seed") || same(arg,"--ticks") ||
            same(arg,"--mode") || same(arg,"--build") || same(arg,"--host") || same(arg,"--join") || same(arg,"--port") {
            i=i+1;
            require(i<argc,"Missing option value");
            let value=load64(argv+i*8);
            if same(arg,"--capture") {capture=value;}
            else if same(arg,"--seed") {selected_seed=number(value);has_seed=1;}
            else if same(arg,"--mode") {rules=parse_rules(value);}
            else if same(arg,"--build") {build=parse_build(value);}
            else if same(arg,"--host") || same(arg,"--join") {
                require(!address && load8(value),"Specify one host or join address");
                address=value;local_id=same(arg,"--join");
            }else if same(arg,"--port") {
                require(number(value)>0 && number(value)<=65535,"Invalid port");service=value;
            }else {advance_ticks=number(value);}
        }else {require(0,arg);}
        i=i+1;
    }
    require(capture || (!advance_ticks && !title),"--ticks and --menu require --capture");
    require(!advance_ticks || (!title && !overview),"--ticks requires a gameplay view");
    require(!address || (!title && !overview),"LAN play requires a gameplay view");
    require(!service || address,"--port requires --host or --join");
    if (capture && !title) || address {mode=PLAY;}
    if !has_seed {
        selected_seed=42;
        if !capture {selected_seed=(gui_monotonic_ns()/1000)&4294967295;}
    }
    return 1;
}
