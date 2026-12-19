// Feed a real guest command through the queue and replay the resulting
// snapshots from an independent restart. The other player has no headset.
fn room_target(id) {
    spawn_in=5000;
    let p=actor(id);equip(p,8);
    let q=add_mob(game_x(p),0,game_z(p)-1480,TROLL);
    set_angles(q,180000,0);set_health(q,240);stun(q,80);
    return q;
}
fn queue_pose(x,flat,reset) {
    game_vector(hand_pose,x,-400,-425);game_vector(hand_pose+24,0,0,-1000000);
    game_vector(hand_pose+72,(!flat)*1000000,flat*1000000,0);
    require(encode_hand(hand_outbox,hand_pose,hand_pose+24,1,0,reset),"Encoding wrist");
    hand_sent=0;hand_ready=1;
}
fn room_stroke(id,flat,reset) {
    baseline(SURVIVAL,2,1);
    let q=room_target(id);let turns=alloc(13*264);
    let t=0;
    while t<13 {
        queue_pose(840-t*115,flat,!t || t==reset);
        if id {
            write_command(decoded,0,0,0,0,0);
            require(queue_control(decoded) && game_client_sent(replica) && control_bytes==72 &&
                accept_control(id,control,control_bytes),"Tracked guest command");
        }
        authority_turn(3,0);
        let n=snapshot_for(1,publish_turn());
        require(n==224,"Only the tracked player adds a hand sample");
        bytes_copy(turns+t*264,frame_buffer,n);
        t=t+1;
    }
    let hp=health(q);let sev=load64(q+SEVERED);
    if flat {require(hp==230 && !sev,"A networked flat strike stays blunt");}
    else if reset {require(hp==197 && !sev,"Tracking loss breaks a networked stroke");}
    else {require(hp==177 && (sev&7)==SEVER_RARM && arm_cut(sev,3)>1000,"Physical networked cut");}
    restart(183);q=room_target(id);t=0;
    while t<13 {
        require(apply_snapshot(turns+t*264,224,0,17*t),"Client disagreed on a tracked turn");
        t=t+1;
    }
    require(health(q)==hp && load64(q+SEVERED)==sev && vr_blade_direct(actor(id)) &&
        !vr_blade_direct(actor(1-id)),"Client reproduced the exact cut on the correct arm");
}
fn tracked_room_checks() {
    room_stroke(1,0,0);room_stroke(0,0,0);room_stroke(1,1,0);room_stroke(1,0,6);
    // Queue the complete local sweep before any command is acknowledged.
    // The guest can see the edge immediately while jumping forward. Only
    // the host may resolve the crossing or credit damage.
    baseline(SURVIVAL,2,1);let q=room_target(1);let digest=checksum();
    guide_begin();let turn=0;
    while turn<9 {
        if turn==1 {guide_button(1);}
        if turn {guide_motion(-30,0);}
        guide_frame(1,0);write_command(decoded,1,JUMP*(!turn),0,0,0);
        require(queue_control(decoded) && game_client_sent(replica) && predict_controls(),"Predict guided grip");
        turn=turn+1;
    }
    require(network_view(1000) && game_y(self())>0 && display_hand(self()),"No pending grip in guest view");
    let h=display_hand(self());let b=h+T_BLADE;
    require(game_x(b)==game_x(self())+guide_x*36/100 && game_y(b)==eye(self())-400 &&
        game_z(b)==game_z(self())-440 && load64(h+T_COUNT)==blade_history &&
        game_x(h+T_HISTORY+24)==game_x(b+B_TIP),"Grip or trail separated from predicted eyes");
    network_restore();
    require(!display_hand(self()) && checksum()==digest && health(q)==240 && !actor_frame(1) &&
        !severed_next && !active_mark(q),"A preview leaked contact into the confirmed world");
    baseline(SURVIVAL,2,1);
    game_server_step(authority);collect_control(1);
    queue_pose(840,0,1);write_command(decoded,0,0,0,0,0);
    require(queue_control(decoded) && game_client_sent(replica),"Guest pose");
    let v=load64(control+48);let edge=load64(control+64);
    store64(control+48,v|4095);
    require(!accept_control(1,control,72),"Reject out-of-reach hands");
    store64(control+48,v);store64(control+64,load64(control+56));
    require(!accept_control(1,control,72),"Reject parallel grip axes");
    store64(control+64,edge);
    require(accept_control(1,control,72),"Bad tracking data consumed a sequence");
    queue_pose(794,0,0);
    require(queue_control(decoded) && game_client_sent(replica) && accept_control(1,control,72),"Second guest pose");
    game_server_step(authority);collect_control(1);
    require(decode_hand(hand_command(1),hand_pose) && game_x(hand_pose)==840,"Catch-up skipped first wrist");
    game_server_step(authority);collect_control(1);
    require(decode_hand(hand_command(1),hand_pose) && game_x(hand_pose)==794,"Catch-up combined two wrists");
    equip(self(),8);hand_keys(1);
    game_server_step(authority);collect_control(1);
    submit(0,0,0,0,0);queue_pose(420,0,0);
    require(queue_control(decoded) && game_client_sent(replica) && accept_control(1,control,72),"Returning wrist");
    game_server_step(authority);collect_control(1);
    require((load64(hand_command(1))&(1<<57)) && !hand_keys(1) && !tracked_speed(self()),
        "Merging a tracking gap cannot supply stroke speed");
    game_server_step(authority);collect_control(1);
    require(load64(hand_command(1)),"A single late packet can hold the static pose");
    game_server_step(authority);collect_control(1);hand_keys(1);
    require(!load64(hand_command(1)) && !vr_blade_direct(self()),"A silent guest releases the weapon pose");
    baseline(MOBA,10,9);
    let i=0;
    while i<10 {
        queue_pose(i*100,0,1);next_hand_input(hand_command(i));
        i=i+1;
    }
    let n=snapshot_for(9,publish_turn());
    require(n==1016 && n<=stream_packet_max,"Ten tracked players fit the stream");
    let trailer=load64(frame_buffer+n-8);
    store64(frame_buffer+n-8,trailer|(1<<42));
    require(!snapshot_hands(frame_buffer,n,0),"Reject a hand outside the room");
    store64(frame_buffer+n-8,trailer);
    require(!snapshot_hands(frame_buffer,n-8,0),"Reject a truncated hand array");
}
