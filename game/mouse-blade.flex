// Hold V to guide the sword independently of the camera. Mouse coordinates
// are millimetres on a plane 1.5 m ahead of the eye. A drag sets the roll
// once. Reversing mid-cut therefore brings the spine around first.
global guide_active=0;
global guide_down=0;
global guide_ready=0;
global guide_phase=0;
global guide_focus=0;
global guide_x=0;
global guide_y=0;
global guide_last_x=0;
global guide_last_y=0;
global guide_goal_x=0;
global guide_goal_y=0;
global guide_edge_x=0;
global guide_edge_y=0;
global guide_roll=0;
fn guide_begin() {
    guide_active=1;guide_down=0;guide_ready=0;guide_phase=0;
    if ability(self())==STAFF {guide_x=260;guide_y= -180;}
    else {guide_x=900;guide_y= -400;}
    guide_goal_x=guide_x;guide_goal_y=guide_y;
    guide_last_x=guide_x;guide_last_y=guide_y;
    guide_edge_x=0;guide_edge_y=0;guide_roll=0;
    game_input_sample(input,game_input_held(input)&(FIRE^ -1));
}
fn guide_button(down) {
    if guide_down==down {return 0;}
    // Discard any queued positioning travel. Pressing the button on a
    // stationary mouse cannot turn an earlier move into a strike.
    if !down || guide_goal_x!=guide_x || guide_goal_y!=guide_y {guide_ready=0;}
    guide_last_x=guide_x;guide_last_y=guide_y;
    guide_goal_x=guide_x;guide_goal_y=guide_y;
    guide_down=down;guide_edge_x=0;guide_edge_y=0;
}
fn guide_motion(dx,dy) {
    guide_goal_x=as_clamp(guide_goal_x+dx*4,-1320,1320);
    guide_goal_y=as_clamp(guide_goal_y-dy*4,-1440,1120);
}
fn guide_sample(out,x,y,reset) {
    let p=self();let sn=render__sin(load64(p+PITCH));let cs=render__cos(load64(p+PITCH));
    let wrist=hand_pose;let axis=wrist+24;let side=wrist+48;let edge=wrist+72;
    let hx=x*36/100;let hy=(y*3-800)/5;
    orient_vector(wrist,hx,hy,-440,0,1000000,sn,cs);
    orient_vector(axis,(x-hx)*1000,(y-hy)*1000,-1060000,0,1000000,sn,cs);
    fixed3_normalize(axis);
    let ex=guide_edge_x;let ey=guide_edge_y;
    if !(ex || ey) {
        // Roll through the centre while repositioning. A sign flip here
        // would teleport the curved tip from one side of the hilt to the other.
        let target=as_clamp(90000-x*225,0,180000);
        guide_roll=guide_roll+as_clamp(angle_delta(target,guide_roll),-30000,30000);
        ex=render__cos(guide_roll)/1000;ey=render__sin(guide_roll)/1000;
    }
    orient_vector(edge,ex*1000,ey*1000,0,0,1000000,sn,cs);
    fixed3_cross(side,axis,edge);fixed3_normalize(side);fixed3_cross(edge,side,axis);
    return encode_hand(out,wrist,axis,HAND_MOUSE,load64(p+YAW),reset);
}
fn guide_frame(count,phase) {
    if hand_sent<hand_ready {guide_ready=0;}
    hand_ready=0;hand_sent=0;
    count=as_clamp(count,0,8);
    let span=count*1000000+phase-guide_phase;
    guide_phase=phase;
    let p=self();
    if !guide_active || !living(p) || stunned(p) || tumbling(p) || !(sword(ability(p)) || ability(p)==STAFF) {
        guide_focus=as_max(0,guide_focus-as_max(0,span));
        guide_active=0;return 0;
    }
    guide_focus=as_min(9000000,guide_focus+as_max(0,span));
    if !span {return 0;}
    if count==8 || span<0 {guide_ready=0;}
    while hand_ready<count {
        // Resample at the same tick boundaries as a tracked controller.
        // Cap the travel of the hand on a particularly fast mouse flick.
        let left=(count-hand_ready-1)*1000000+phase;
        let dx=guide_goal_x-(guide_goal_x-guide_last_x)*left/span-guide_x;
        let dy=guide_goal_y-(guide_goal_y-guide_last_y)*left/span-guide_y;
        let length=render_root(dist2(dx,dy));
        if guide_down && length>=24 && !(guide_edge_x || guide_edge_y) {
            guide_edge_x= -dx*1000/length;guide_edge_y= -dy*1000/length;
            let roll=angle_toward(guide_edge_y,guide_edge_x);
            // A large change into the chosen cutting plane places the
            // edge first. Its rotation alone cannot supply an entry.
            if game_abs(angle_delta(roll,guide_roll))>45000 {guide_ready=0;}
            guide_roll=roll;
        }
        guide_x=guide_x+dx*280/as_max(280,length);guide_y=guide_y+dy*280/as_max(280,length);
        let reset= !guide_ready || !guide_down || !(guide_edge_x || guide_edge_y) || count==8;
        if ability(p)==STAFF {reset= !guide_ready || count==8;}
        guide_ready=guide_sample(hand_outbox+hand_ready*hand_bytes,guide_x,guide_y,reset);
        hand_ready=hand_ready+1;
    }
    guide_last_x=guide_goal_x;guide_last_y=guide_goal_y;
}
