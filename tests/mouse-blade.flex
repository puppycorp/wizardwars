// Use the same key, button, relative motion and game clock as the desktop.
global guide_event=0;
fn send_pointer(kind,dx,dy) {
    store64(guide_event,kind);store64(guide_event+16,25);
    store64(guide_event+40,dx);store64(guide_event+48,dy);
    store64(guide_event+56,1);handle_event(guide_event);
}
fn mouse_trial(hz,side,rise,rate,frames) {
    rules=SURVIVAL;humans=1;local_id=0;build=0;start_slot=8;
    restart(235);spawn_in=5000;
    let q=add_mob(0,0,-1480,TROLL);
    set_angles(q,180000,0);set_health(q,240);stun(q,80);
    game_clock_reset(clock);advance(0);
    send_pointer(GUI_KEY_DOWN,0,0);
    send_pointer(GUI_MOUSE_MOVE,-450*(side>0),-rise);
    let i=1;
    while i<=12 {advance((i*1000000+59)/60);i=i+1;}
    require(guide_active && !actor_frame(0) && health(q)==240 && !load64(self()+YAW) &&
        !load64(self()+PITCH),"Positioning a sword moved the camera or hit the target");
    send_pointer(GUI_MOUSE_DOWN,0,0);
    i=1;
    while i<=frames {
        send_pointer(GUI_MOUSE_MOVE,side*rate*60/hz,0);
        advance(200000+(i*1000000+hz-1)/hz);
        if side>0 && i==4 {capture_frame("target/mouse-backhand.png");}
        if hz==60 && i==4 && frames==12 {
            let before=checksum();
            first_person=1;capture_frame("target/mouse-cut.png");
            let b=tracked_blade(self());blade_point(b,blade_pt,2255,89);
            require(cursor_x==game_x(blade_pt) && cursor_y==game_y(blade_pt) &&
                cursor_z==game_z(blade_pt),"Aim marker left the cutting edge");
            first_person=0;capture_frame("target/mouse-shoulder.png");
            require(checksum()==before,"A camera change affected the stroke");
        }
        i=i+1;
    }
    let end=200000+(frames*1000000+hz-1)/hz;
    send_pointer(GUI_MOUSE_UP,0,0);advance(end+16667);
    send_pointer(GUI_KEY_UP,0,0);advance(end+33334);
    require(!guide_active && !actor_frame(0) && !vr_blade_direct(self()) && !game_input_held(input),
        "Releasing V left a strike or button active");
    return q;
}
// Follow a walking orc into reach, sweep, reposition with the button up,
// then cut higher on the same side. Keep the enemy's normal wave HP and AI.
fn mouse_double_cut() {
    restart(235);spawn_in=5000;wave=9;
    let q=add_mob(0,0,-4146,TROLL);set_angles(q,180000,0);
    game_clock_reset(clock);advance(0);
    let first=0;let t=0;let back=0;
    while t<=80 {
        if t==10 {send_pointer(GUI_KEY_DOWN,0,0);}
        if t==30 || t==57 {send_pointer(GUI_MOUSE_DOWN,0,0);}
        if (t>=30 && t<42) || (t>=57 && t<69) {send_pointer(GUI_MOUSE_MOVE,-30,0);}
        if t==42 || t==69 {send_pointer(GUI_MOUSE_UP,0,0);}
        if t>=43 && t<53 {send_pointer(GUI_MOUSE_MOVE,36,-8);}
        advance(((t+1)*1000000+59)/60);camera_update();
        if t>=10 && t<=18 {
            require(camera_z<back && back-camera_z<700,"Sword camera jumped on entry");
        }
        back=camera_z;
        if t==42 {
            first=cut_profile(load64(q+SEVERED),3);
            require(health(q)==117 && (first&2047)>1000 && game_z(q)> -2000,"Approaching forearm missed");
        }
        if t==56 {require(health(q)==117 && severed_next==1,"Repositioning caused a second hit");}
        t=t+1;
    }
    // Inspect both caps on the uploaded section before rendering can reuse
    // the scratch buffer.
    let profile=load64(severed_piece(1)+S_PROFILE);
    require(health(q)==54 && severed_next==2 && (profile>>23)==first && arm_cut(load64(q+SEVERED),3)<1000,
        "Missing second cut");
    let section=sliced_part(3,profile,1);let caps=0;
    let i=0;
    while i<load64(section+16) {
        let v=slice_buffer+i*36;let mat=load8(v+32)&15;
        if mat==9 {caps=caps|1;}
        if mat==11 {caps=caps|2;}
        require(slice_distance(v)>= -100000000,"Section extends above the new cut");
        i=i+1;
    }
    require(caps==3,"Both exposed ends of the arm must be capped");
    slice_plane(3,first);i=0;
    while i<load64(section+16) {
        require(slice_distance(slice_buffer+i*36)<=100000000,"Section grew beyond the original cut");
        i=i+1;
    }
    capture_frame("target/mouse-section.png");
    send_pointer(GUI_KEY_UP,0,0);
    while t<90 {
        advance(((t+1)*1000000+59)/60);camera_update();
        require(camera_z>back && camera_z-back<700,"Sword camera jumped on release");
        back=camera_z;t=t+1;
    }
    require(!guide_focus && !vr_blade_direct(self()),"Sword camera failed to return");
}
fn mouse_checks() {
    guide_event=gui_event();clock=game_clock(60,8);
    let hz=30;let reference=0;
    while hz<=120 {
        let q=mouse_trial(hz,-1,0,30,hz/5);
        let sev=load64(q+SEVERED);
        require(health(q)==177 && (sev&7)==SEVER_RARM && arm_cut(sev,3)>1000 &&
            (!reference || reference==sev),"Mouse cut changed with display rate");
        reference=sev;hz=hz+30;
    }
    mouse_double_cut();
    let q=mouse_trial(60,1,87,30,14);
    require(health(q)==177 && (load64(q+SEVERED)&7)==SEVER_LARM &&
        arm_cut(load64(q+SEVERED),2)<1000,"Backhand missed the upper arm");
    q=mouse_trial(60,-1,0,30,4);
    require(health(q)==197 && !load64(q+SEVERED) && active_mark(q),"Interrupted drag severed the forearm");
    q=mouse_trial(60,-1,0,8,40);
    require(health(q)==240 && !severed_next,"Slow pointer drift caused a cut");
    q=mouse_trial(60,-1,0,0,10);
    require(health(q)==240 && !severed_next,"A click without a stroke dealt damage");
    // Let go of V first. The next ordinary click must still start a combo.
    send_pointer(GUI_KEY_DOWN,0,0);advance(450000);
    send_pointer(GUI_MOUSE_DOWN,0,0);send_pointer(GUI_KEY_UP,0,0);advance(466667);
    require(!actor_frame(0) && !vr_blade_direct(self()),"A held drag became a button attack");
    send_pointer(GUI_MOUSE_UP,0,0);send_pointer(GUI_MOUSE_DOWN,0,0);advance(483334);
    require(actor_form(0)==1,"Normal click did not resume after releasing V");
}
