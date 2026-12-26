import "desktop.flex";
import "party.flex";
import "controls.flex";
import "hud.flex";
import "sdl-audio.flex";

global window=0;
global running=1;
global clock=0;
global capture=0;
global advance_ticks=0;
global quiet=0;
global selected_seed=0;
global has_seed=0;
global single_match=0;

fn party_hint() {return "Release Tab to return     /     Esc to leave the match";}
fn server_idle() {return stream_idle(0,gui_monotonic_ns()/1000000);}
fn make_hud_material() {
    hud_material=require(render_material(device,shader_hud_vertex(device),shader_hud_fragment(device)),"HUD material");
    render_material_state(hud_material,1,0);
    render_material_depth(hud_material,0,0);
    return hud_material;
}
fn hud_close() {
    render_texture_close(device,hud_texture);
    render_mesh_close(hud_mesh);render_material_close(hud_material);
}
fn draw_hud() {
    hud_count=0;hud_scale();
    if overview {
        panel(sw/2-130,10,260,40,ink);
        let title="ARENA MAP";
        if arena_id==VAULT {title="THE VAULT";}
        if arena_id==MINISTRY {title="THE MINISTRY";}
        center(sw/2,36,title,19,1,3,gold);
        panel(sw/2-110,sh-47,220,38,ink);
        label(sw/2-84,sh-23,"SEED",13,0,2,muted);
        label(sw/2-16,sh-23,digits(seed,1),15,0,1,gold);
    }else if replay_playing {
        if replay_cam==REPLAY_CAM_PLAYER {status();}
        else {scoreboard(sw/2);replay_spectator_bars();}
        if replay_hud {replay_hud_bar();}
    }else if mode==MENU {main_menu();if lobby {lobby_ui();}}
    else if mode==PLAY && (!holding_help || humans>1) {match_hud();}
    else if mode==LOST {
        if impact_finish_last && recent_fall() {status();}
        else {outcome();}
    }
    else {controls();}
    hud_submit();
}

fn change_mode(next) {
    if next==LOST {replay_flush();}
    if next==PAUSE && !room_stage {actor_firebolt(local_id,0,0,1);}
    clear_input();holding_help=0;market_open=0;hover_x= -1;hover_y= -1;
    game_clock_reset(clock);pose_phase=1000;
    if window {
        if !gui_relative_mouse(window,next==PLAY && !overview && !replay_playing) && next==PLAY && !replay_playing {
            say("Relative mouse unavailable. Use the arrow keys to turn.\n");
        }
    }
    if next==PLAY && !room_stage && !replay_playing && !tick {replay_start_recording();}
    mode=next;
}
fn enter_menu() {
    replay_flush();
    holster_reset();
    if humans>1 {restore_solo();}
    else {restart(seed);}
    change_mode(MENU);
}
fn choose_match(id,class) {
    holster_reset();
    if !valid_arena(id,arena_id) {arena_id=COURTYARD;}
    rules=id;build=class;restart(seed);
}
fn menu_action(code,click) {
    if mode!=MENU && (code==16 || (humans>1 && (code==40 || click))) {
        enter_menu();return 1;
    }
    if mode==MENU {
        if lobby {return lobby_action(code,click);}
        if valid_arena(rules,VAULT) && (code==16 || (click && hover(menu_left(),menu_top()+431,420,38))) {
            arena_id=(arena_id+1)%3;choose_match(rules,build);return 1;
        }
        if code==11 || (click && hover(menu_left()+211,menu_top()+597,99,52)) {show_lobby(1);return 1;}
        if code==13 || (click && hover(menu_left()+320,menu_top()+597,99,52)) {show_lobby(2);return 1;}
        let first=0;let count=5;
        if rules>=CAMPAIGN {first=CAMPAIGN;count=5;}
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
        if replay_playing {running=0;return 0;}
        if lobby {close_lobby();return 1;}
        if market_open {market_open=0;return 1;}
        if mode==PLAY && humans>1 {enter_menu();}
        else if mode==PLAY && !overview {change_mode(PAUSE);}
        else {running=0;}
        return 0;
    }
    if overview {return 0;}
    if replay_playing {return replay_handle_event(e);}
    if kind==GUI_FOCUS && mode==PLAY {
        if !code {
            if !room_stage {change_mode(PAUSE);}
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
    if down || kind==GUI_KEY_UP {play_key(code,down);}
    if kind==GUI_MOUSE_DOWN || kind==GUI_MOUSE_UP {play_mouse(gui_event_button(e),kind==GUI_MOUSE_DOWN);}
    if kind==GUI_MOUSE_MOVE {play_look(gui_event_dx(e),gui_event_dy(e));}
    if kind==GUI_WHEEL {play_wheel(gui_event_dy(e));}
    return 1;
}
fn replay_handle_event(e) {
    let kind=gui_event_kind(e);
    let code=gui_event_code(e);
    let down=kind==GUI_KEY_DOWN;
    let up=kind==GUI_KEY_UP;
    let was_looking=replay_looking;
    if kind==GUI_FOCUS {
        if !code {
            replay_move_mask=0;replay_vert_mask=0;replay_boost=0;
            replay_scrubbing=0;replay_stop_look();
        }
    }else if kind==GUI_MOUSE_MOVE {
        let w=width;let h=height;
        if window {w=gui_width(window);h=gui_height(window);}
        hover_x=gui_event_x(e)*sw/as_max(1,w);
        hover_y=gui_event_y(e)*sh/as_max(1,h);
        if replay_looking && replay_cam==REPLAY_CAM_GOD {
            game_freecam_look(replay_freecam,gui_event_dx(e)*140,-gui_event_dy(e)*140);
        }else if replay_scrubbing {
            replay_scrub_to(hover_x);
        }
    }else if kind==GUI_MOUSE_DOWN || kind==GUI_MOUSE_UP {
        let btn=gui_event_button(e);
        let pressed=kind==GUI_MOUSE_DOWN;
        let w=width;let h=height;
        if window {w=gui_width(window);h=gui_height(window);}
        hover_x=gui_event_x(e)*sw/as_max(1,w);
        hover_y=gui_event_y(e)*sh/as_max(1,h);
        if btn==1 {
            if pressed && replay_hud {
                replay_layout(sw,sh);
                replay_bar_click(hover_x,hover_y);
            }else if !pressed {replay_scrubbing=0;}
        }else if btn==3 && replay_cam==REPLAY_CAM_GOD {
            replay_looking=pressed;
            if window {gui_relative_mouse(window,pressed);}
        }
    }else if kind==GUI_WHEEL && gui_event_dy(e) {
        if replay_cam==REPLAY_CAM_OVERHEAD {
            let delta= -gui_event_dy(e)*1600;
            replay_overhead_zoom=as_clamp(replay_overhead_zoom+delta,9000,38000);
        }else if replay_cam==REPLAY_CAM_GOD {
            let next=as_clamp(load64(replay_freecam+40)+gui_event_dy(e)*2000,4000,40000);
            store64(replay_freecam+40,next);
        }
    }else if down || up {
        let mbit=0;
        if code==26 {mbit=1;}
        else if code==22 {mbit=2;}
        else if code==4 {mbit=4;}
        else if code==7 {mbit=8;}
        if mbit {
            if down {replay_move_mask=replay_move_mask|mbit;}
            else {replay_move_mask=replay_move_mask&(mbit^ -1);}
        }
        let vbit=0;
        if code==8 {vbit=1;}
        else if code==20 {vbit=2;}
        else if code==224 {vbit=4;}
        else if code==228 {vbit=8;}
        if vbit {
            if down {replay_vert_mask=replay_vert_mask|vbit;}
            else {replay_vert_mask=replay_vert_mask&(vbit^ -1);}
        }
        if code==225 || code==229 {replay_boost=down;}
        if down {
            if code==44 {
                if game_replay_cursor(replay_player)>=game_replay_ticks(replay_player) {
                    replay_seek(0);game_replay_set_paused(replay_player,0);
                }else {game_replay_toggle_pause(replay_player);}
            }else if code==55 {
                game_replay_step(replay_player,1);
            }else if code==54 {
                game_replay_set_paused(replay_player,1);
                replay_seek(game_replay_cursor(replay_player)-1);
            }else if code==47 {
                game_replay_set_speed(replay_player,game_replay_speed_index(replay_player)-1);
            }else if code==48 {
                game_replay_set_speed(replay_player,game_replay_speed_index(replay_player)+1);
            }else if code==GUI_KEY_LEFT {
                let jump=300;if replay_boost {jump=900;}
                replay_seek(game_replay_cursor(replay_player)-jump);
            }else if code==GUI_KEY_RIGHT {
                let jump=300;if replay_boost {jump=900;}
                replay_seek(game_replay_cursor(replay_player)+jump);
            }else if code==74 {
                replay_seek(0);
            }else if code==77 {
                game_replay_set_paused(replay_player,1);
                replay_seek(game_replay_ticks(replay_player));
            }else if code==10 {
                replay_enter_god_at(camera_x,camera_y,camera_z);
            }else if code==18 {
                replay_enter_overhead();
            }else if code==15 && replay_cam==REPLAY_CAM_OVERHEAD && vault_upstairs {
                replay_floor=2-vault_upper_view();
            }else if code==6 {
                if replay_cam==REPLAY_CAM_PLAYER {first_person=!first_person;fp_toast=90;}
                else {replay_stop_look();replay_cam=REPLAY_CAM_PLAYER;}
            }else if code==11 {
                replay_hud=!replay_hud;
            }else if code==9 {
                if replay_cam==REPLAY_CAM_GOD {replay_focus_god();}
                else if replay_cam==REPLAY_CAM_OVERHEAD {replay_pan_x=0;replay_pan_z=0;}
            }else if code==43 || code==17 {
                replay_cycle_seat();
                replay_stop_look();
                replay_cam=REPLAY_CAM_PLAYER;
            }else if code>=30 && code<=39 {
                let idx=code-30;
                if replay_wizard_seat(idx) {
                    replay_seat=idx;
                    replay_stop_look();
                    replay_cam=REPLAY_CAM_PLAYER;
                }
            }
        }
    }else {return 0;}
    if was_looking && !replay_looking && window {gui_relative_mouse(window,0);}
    return 1;
}
fn advance(now) {
    if replay_playing {
        let ok=replay_advance(now);
        pose_phase=replay_phase;
        return ok;
    }
    if mode==LOST && !net_error {return finish_impacts(now,1000);}
    if mode!=PLAY || overview {return 0;}
    let count=game_advance(clock,now);
    if !vr_mode && (guide_active || guide_focus || hand_ready) {guide_frame(count,game_clock_alpha(clock));}
    if room_stage==LIVE {
        if vr_session && render_vr_backend(vr_session)==VR_OPENXR {vr_room_blade(count,game_clock_alpha(clock));}
        network_frame(now,count,0);
    }
    else {
        let span=0;
        if vr_session && render_vr_backend(vr_session)==VR_OPENXR && humans==1 {
            span=vr_blade_frame(count,game_clock_alpha(clock));
        }
        while count>0 && !result {
            if span {vr_blade_step(span,count);}else {step_world();}
            count=count-1;
        }
    }
    if result || net_error {
        disconnect();change_mode(LOST);
        if !net_error {finish_impacts(now,1000);}
    }
    return 1;
}
fn present_vr_loop(swap) {
    render_vr_begin_frame(vr_session);
    let win_w=width;let win_h=height;
    if render_vr_should_render(vr_session) {
        camera_update();
        store64(vr_view_origin,camera_x);
        store64(vr_view_origin+8,camera_y);
        store64(vr_view_origin+16,camera_z);
        bytes_copy(vr_base_basis,view+136,72);
        width=render_vr_eye_width(vr_session);
        height=render_vr_eye_height(vr_session);
        finish_size();
        let base_yaw=load64(observed+YAW);
        let is_xr=render_vr_backend(vr_session)==VR_OPENXR;
        if is_xr {
            if !vr_has_head {vr_playspace_yaw=base_yaw;}
            base_yaw=vr_playspace_yaw;
        }else {
            vr_playspace_yaw=base_yaw;
        }
        let casters=effects();
        let fixed=draw_shadows(casters);
        vr_eye=0;
        while vr_eye<2 {
            if render_vr_eye_begin(vr_session,vr_eye) {
                bytes_copy(vr_view_basis,vr_base_basis,72);
                render_vr_eye_camera(vr_session,vr_eye,view,vr_eye_pos,vr_view_basis,
                    vr_view_origin,base_yaw,focal,55,180000);
                if is_xr && vr_eye==0 {vr_has_head=1;}
                bytes_copy(view+136,vr_view_basis,72);
                camera_x=load64(vr_eye_pos);camera_y=load64(vr_eye_pos+8);camera_z=load64(vr_eye_pos+16);
                render_float(frame,camera_x,1000);render_float(frame+4,camera_y,1000);render_float(frame+8,camera_z,1000);
                scene_lights();
                draw_eye_color(render_vr_eye_target(vr_session,vr_eye),fixed,casters);
                draw_hud();
                render_vr_eye_end(vr_session,vr_eye);
            }
            vr_eye=vr_eye+1;
        }
        vr_eye= -1;
    }
    width=win_w;height=win_h;
    render_vr_end_frame(vr_session,win_w,win_h);
    require(render_finish(device,swap),"Frame presentation");
}
fn present(swap) {
    let preview=swap && room_stage==LIVE && !room_host && network_view(gui_monotonic_ns()/1000);
    if vr_session && !overview && mode==PLAY {present_vr_loop(swap);}
    else {draw_world();draw_hud();require(render_finish(device,swap),"Frame presentation");}
    if preview {network_restore();}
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
        if vr_session && !render_vr_running(vr_session) {running=0;}
        if running {
            vr_poll_input();
            if mode==MENU {
                menu_tick=start/16667%36000;
                if lobby_poll() {change_mode(PLAY);}
            }
            advance(start);pump_audio();
            if mode==PLAY && !overview {
                if replay_playing {pose_phase=replay_phase;}
                else {pose_phase=game_clock_alpha(clock)/1000;}
            }
            width=gui_pixel_width(window);height=gui_pixel_height(window);
            if width>=64 && height>=64 && width<=height*64 && height<=width*64 {
                present(1);
            }else {gui_wait(20);}
            let remaining=6944-(gui_monotonic_ns()/1000-start);
            if (mode!=PLAY && !(mode==LOST && impact_finish_last && recent_fall())) || overview {gui_wait(24);}
            else if remaining>1000 {gui_delay(remaining/1000);}
        }
    }
    gui_relative_mouse(window,0);close_audio();
}
fn screenshot() {
    if replay_playing {
        if advance_ticks {replay_seek(advance_ticks);}
        pose_phase=replay_phase;
    }else if mode==PLAY && !overview {
        if room_stage==LIVE && advance_ticks {run_room(clock,advance_ticks);}
        else {
            if !room_stage {replay_start_recording();}
            while advance_ticks>0 && !result {step_world();advance_ticks=advance_ticks-1;}
            replay_flush();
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
    if same(value,"boss") {return RAID;}
    if same(value,"dungeon") {return DUNGEON;}
    if same(value,"ctf") {return CTF;}
    require(0,"Unknown game mode");return 0;
}
fn parse_build(value) {
    if same(value,"ember") {return 0;}
    if same(value,"tempest") {return 1;}
    if same(value,"weaver") {return 2;}
    require(0,"Unknown build");return 0;
}
fn arguments(argc,argv) {
    let i=1;let title=0;let count_set=0;
    while i<argc {
        let arg=load64(argv+i*8);
        if same(arg,"--map") {overview=1;}
        else if same(arg,"--mute") {quiet=1;}
        else if same(arg,"--blade") {start_slot=8;}
        else if same(arg,"--wand") {start_slot=6;}
        else if same(arg,"--crossbow") {start_slot=9;}
        else if same(arg,"--fps") {first_person=1;}
        else if same(arg,"--vr") {vr_mode=1;first_person=1;}
        else if same(arg,"--vr-sbs") {vr_mode=2;first_person=1;}
        else if same(arg,"--vr-openxr") {vr_mode=3;first_person=1;}
        else if same(arg,"--menu") {title=1;}
        else if same(arg,"--once") {single_match=1;}
        else if same(arg,"--help") {
            say("Usage: target/wizardwars [--mode duel|survival|sandbox|royale|escape|campaign|moba|boss|dungeon|ctf] [--build ember|tempest|weaver]\n");
            say("  [--arena courtyard|vault|ministry] [--seed N] [--map] [--blade] [--wand] [--crossbow] [--fps] [--vr | --vr-sbs | --vr-openxr] [--ipd N] [--mute]\n");
            say("  [--capture PNG [--ticks N | --menu]] [--host IP | --join IP | --server IP] [--port N]\n");
            say("  [--record FILE] [--replay FILE [--replay-cam player|god|overhead] [--ticks N]]\n");
            say("  --players N   Total humans including the host. Duel 2, Nexus/CTF 2-10, others 2-8.\n");
            say("  --name NAME   Optional wizard name, 1-8 letters A-Z or digits.\n");
            say("  --server IP   Dedicated headless host. Use --once for one match or --ticks N for a timed run.\n");
            return 0;
        }else if same(arg,"--capture") || same(arg,"--seed") || same(arg,"--ticks") ||
            same(arg,"--mode") || same(arg,"--arena") || same(arg,"--build") || same(arg,"--host") || same(arg,"--join") ||
            same(arg,"--server") || same(arg,"--players") || same(arg,"--port") || same(arg,"--name") ||
            same(arg,"--ipd") || same(arg,"--record") || same(arg,"--replay") || same(arg,"--replay-cam") {
            i=i+1;
            require(i<argc,"Missing option value");
            let value=load64(argv+i*8);
            if same(arg,"--capture") {capture=value;}
            else if same(arg,"--record") {replay_record_path=value;}
            else if same(arg,"--replay") {replay_path=value;}
            else if same(arg,"--replay-cam") {
                if same(value,"player") {replay_cam_override=REPLAY_CAM_PLAYER;}
                else if same(value,"god") {replay_cam_override=REPLAY_CAM_GOD;}
                else if same(value,"overhead") {replay_cam_override=REPLAY_CAM_OVERHEAD;}
                else {require(0,"Unknown replay camera (use player, god, or overhead)");}
            }
            else if same(arg,"--seed") {selected_seed=number(value);has_seed=1;}
            else if same(arg,"--mode") {rules=parse_rules(value);}
            else if same(arg,"--arena") {
                if same(value,"ministry") {arena_id=MINISTRY;}
                else if same(value,"vault") {arena_id=VAULT;}
                else if same(value,"courtyard") {arena_id=COURTYARD;}
                else {require(0,"Unknown arena (use courtyard, vault or ministry)");}
            }
            else if same(arg,"--build") {build=parse_build(value);}
            else if same(arg,"--ipd") {vr_ipd=number(value);require(vr_ipd>=45 && vr_ipd<=85,"Invalid IPD (use 45..85 mm)");}
            else if same(arg,"--name") {require(set_name(value),"Use 1-8 letters A-Z or digits for your name");}
            else if same(arg,"--players") {requested_players=number(value);count_set=1;}
            else if same(arg,"--host") || same(arg,"--join") || same(arg,"--server") {
                require(!address && load8(value),"Specify one host, server or join address");
                address=value;joining=same(arg,"--join");dedicated=same(arg,"--server");
            }else if same(arg,"--port") {
                require(net_length(value)<=5 && number(value)>0 && number(value)<=65535,"Invalid port");service=value;
            }else {advance_ticks=number(value);}
        }else {require(0,arg);}
        i=i+1;
    }
    require(valid_arena(rules,arena_id),"The Vault and The Ministry support Duel, Survival, Sandbox, Royale and Capture the Flag");
    require(capture || !title,"--menu requires --capture");
    require(!(replay_record_path && replay_path),"Cannot combine --record and --replay");
    require(!replay_record_path || (!title && !overview),"--record requires gameplay");
    require(!replay_path || (!title && !overview && !address && !dedicated && !vr_mode),
        "--replay cannot be combined with network, VR, --map or --menu");
    require(replay_cam_override<0 || replay_path,"--replay-cam requires --replay");
    require(!advance_ticks || capture || dedicated || replay_path,"--ticks requires --capture, --server or --replay");
    require(!dedicated || !capture,"A dedicated server has no capture view");
    require(!vr_mode || (!title && !overview && !dedicated),"VR mode requires active gameplay");
    require(!dedicated || !nickname,"A dedicated server has no player name");
    require(!single_match || dedicated,"--once requires --server");
    require(!advance_ticks || (!title && !overview),"--ticks requires a gameplay view");
    require(!address || (!title && !overview),"Network play cannot use --map or --menu");
    require(!service || address,"--port requires --host, --join or --server");
    require(!count_set || (address && !joining),"--players requires --host or --server");
    require(requested_players>=2 && requested_players<=player_limit(rules),"Invalid player count for this mode");
    if (capture && !title) || replay_path {mode=PLAY;}
    if !has_seed {
        selected_seed=42;
        if !capture {selected_seed=(gui_monotonic_ns()/1000)&4294967295;}
    }
    return 1;
}
