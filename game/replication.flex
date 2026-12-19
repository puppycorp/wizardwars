import "checksum.flex";
import "io.flex";

// The authority owns time, seats, world state and outcomes. Every snapshot
// carries the accepted turn for each occupied seat as well as its final pose.
// Replaying those turns reproduces even transient projectile and fracture
// state without ever importing the host's pointers or trusting client poses.
global protocol=0x575A575300000012;
global authority=0;
global replica=0;
global net_ids=0;
global input_extras=0;
global input_hands=0;
global input_ages=0;
global sent_times=0;
global control=0;
global control_bytes=48;
global decoded=0;
global frame_buffer=0;
global session_tick=0;
global latency=0;
global net_error=0;
global local_motion=0;
global local_grip=0;
global guest_hands=0;
global saved_fighters=0;
global snapshot_time=0;
fn net_fail(message) {net_error=message;return 0;}
fn net_id(i) {return load64(net_ids+i*8);}
fn valid_command(c) {
    return actor_valid_input(load64(c),load64(c+8),load64(c+16),load64(c+24),load64(c+32));
}
fn replication_init() {
    if net_ids {return 1;}
    // One room per process. Reuse its bounded buffers across matches.
    authority=game_server(protocol,max_players,max_players,max_players,1000000,0);
    replica=game_client(protocol,max_players,0);
    require(authority && replica,"Creating multiplayer room");
    net_ids=alloc(max_players*8);input_extras=alloc(max_players*16*8);
    input_hands=alloc(max_players*16*hand_bytes);
    input_ages=alloc(max_players*8);sent_times=alloc(16*8);
    control=alloc(48+hand_bytes);decoded=alloc(40);
    frame_buffer=alloc(game_net_snapshot_bytes(max_players)+max_players*hand_bytes+8);
    local_motion=alloc(fighter_bytes);
    local_grip=alloc(tracking_bytes);guest_hands=alloc(max_players*tracking_bytes);
    saved_fighters=alloc(fighter_bytes*max_players);
    return 1;
}
fn replication_clear() {
    if !net_ids {return 0;}
    let i=0;
    while i<max_players {
        if net_id(i) {game_server_leave(authority,net_id(i));}
        i=i+1;
    }
    game_client_reset(replica);
    bytes_fill(net_ids,0,max_players*8);bytes_fill(input_ages,0,max_players*8);
    bytes_fill(sent_times,0,16*8);latency=0;snapshot_time=0;
}
fn authority_start() {
    session_tick=game_net_tick(authority);
    let i=0;
    while i<humans {
        let p=actor(i);
        let id=game_server_join(authority,game_x(p),game_y(p),game_z(p));
        require(id,"Assigning player seat");store64(net_ids+i*8,id);
        i=i+1;
    }
}
// The SDK packet holds a sequence, sixteen held buttons and two angles.
// A final word preserves the other four buttons, between-tick press edges,
// item selection and the low pitch bit (the SDK pitch limit is 90 degrees).
fn extra_at(i,seq) {return input_extras+((i*16)+(seq%16))*8;}
fn input_hand(i,seq) {return input_hands+((i*16)+(seq%16))*hand_bytes;}
fn input_extension(c) {
    return (load64(c)>>16)|(load64(c+8)<<4)|(load64(c+32)<<24)|((load64(c+24)&1)<<29);
}
fn decode_control(c,p,extra) {
    if extra<0 || extra>=1073741824 {return 0;}
    write_command(c,game_input_buttons(p)|((extra&15)<<16),(extra>>4)&1048575,
        game_input_yaw(p),game_input_pitch(p)*2+(extra>>29),(extra>>24)&31);
    return valid_command(c);
}
fn queue_control(c) {
    if !valid_command(c) || game_client_pending(replica)>=16 {return 0;}
    let dy=load64(c+24);
    let seq=game_client_queue(replica,load64(c)&65535,load64(c+16),(dy-(dy&1))/2);
    if !seq {return 0;}
    let p=game_client_output(replica);
    if !p || game_input_seq(p)!=seq {return 0;}
    let extra=input_extension(c);
    store64(extra_at(local_id,seq),extra);
    game_copy_snapshot(control,p,5);store64(control+40,extra);
    control_bytes=48+next_hand_input(control+48)*hand_bytes;
    bytes_copy(input_hand(local_id,seq),control+48,hand_bytes);
    return seq;
}
fn accept_control(i,p,bytes) {
    // Validate the game-specific data before the SDK advances its queue.
    if bytes!=48 && (bytes!=48+hand_bytes || !decode_hand(p+48,hand_pose)) {return 0;}
    if !player_present(i) || game_input_pitch(p)< -90000 || game_input_pitch(p)>90000 ||
        !decode_control(decoded,p,load64(p+40)) || !game_server_input(authority,net_id(i),p,40) {return 0;}
    store64(extra_at(i,game_input_seq(p)),load64(p+40));
    let hand=input_hand(i,game_input_seq(p));
    if bytes>48 {bytes_copy(hand,p+48,hand_bytes);}else {store64(hand,0);}
    return 1;
}
fn collect_control(i) {
    let c=command(i);let age=input_ages+i*8;
    let p=game_server_next(authority,net_id(i));
    if !p {
        // Never repeat taps or mouse deltas. Tolerate a short gap in held
        // controls, then release them even if a silent socket is still open.
        let held=load64(c);
        store64(age,load64(age)+1);if load64(age)>6 {held=0;}
        if load64(age)>1 {store64(hand_command(i),0);}
        write_command(c,held,0,0,0,0);return 0;
    }
    store64(age,0);
    decode_control(c,p,load64(extra_at(i,game_input_seq(p))));
    let hand=hand_command(i);
    bytes_copy(hand,input_hand(i,game_input_seq(p)),hand_bytes);
    // Keep consecutive tracked positions on separate simulation ticks.
    // Combining them into one turn would double the apparent edge speed.
    if load64(hand) {return 1;}
    p=game_server_next(authority,net_id(i));
    if p {
        // A credited catch-up input can contribute edges and aim, never
        // extra movement time, mana regeneration or a second attack turn.
        decode_control(decoded,p,load64(extra_at(i,game_input_seq(p))));
        bytes_copy(hand,input_hand(i,game_input_seq(p)),hand_bytes);
        // The first command had no pose. The second sample can place the
        // blade but must not connect it across the missing interval.
        if load64(hand) {store64(hand,load64(hand)|(1<<57));}
        let slot=load64(decoded+32);if !slot {slot=load64(c+32);}
        write_command(c,load64(decoded),load64(c+8)|load64(decoded+8),
            as_clamp(load64(c+16)+load64(decoded+16),-360000,360000),
            as_clamp(load64(c+24)+load64(decoded+24),-180000,180000),slot);
    }
    return 1;
}
fn authority_turn(connected,host_seat) {
    game_server_step(authority);
    let i=0;
    while i<humans {
        if player_present(i) {
            if !(connected&(1<<i)) {
                game_server_leave(authority,net_id(i));leave_turn(i);
            }else if i==host_seat {sample_into(command(i));next_hand_input(hand_command(i));}
            else {collect_control(i);}
        }
        i=i+1;
    }
    return step_pair();
}
// The two public entity words contain no process-local identifiers.
// Flags: held[20], pressed[20], slot[5], seat[4]. Value: yaw[20], pitch[19].
fn record_wizard(e,p,c,i) {
    let flags=load64(c)|(load64(c+8)<<20)|(load64(c+32)<<40)|(i<<45);
    let value=(load64(c+16)+360000)|((load64(c+24)+180000)<<20);
    return game_entity_place(e,game_x(p),game_y(p),game_z(p)) &&
        game_entity_look(e,load64(p+YAW),load64(p+PITCH)) && game_entity_state(e,flags,value);
}
fn publish_turn() {
    let i=0;
    while i<humans {
        if player_present(i) {
            let e=game_server_entity(authority,net_id(i));
            require(record_wizard(e,actor(i),command(i),i),"Invalid player pose");
        }
        i=i+1;
    }
    return checksum();
}
fn snapshot_for(i,digest) {
    let n=game_server_snapshot(authority,net_id(i));
    require(n,"Missing player snapshot");
    game_copy_snapshot(frame_buffer,game_net_buffer(authority),n/8);
    // Only tracked seats add data. The high half of the checksum word
    // is a seat mask. The SDK's entity order differs for each viewer.
    let mask=0;let id=0;
    while id<humans {
        let hand=hand_command(id);
        if player_present(id) && load64(hand) {
            mask=mask|(1<<id);bytes_copy(frame_buffer+n,hand,hand_bytes);n=n+hand_bytes;
        }
        id=id+1;
    }
    store64(frame_buffer+n,digest|(mask<<32));return n+8;
}
fn snapshot_hands(p,n,initial) {
    if n<128 || n>game_net_snapshot_bytes(humans)+humans*hand_bytes+8 || n%8 {return 0;}
    let base=game_net_snapshot_bytes(load64(p+40));
    let mask=load64(p+n-8)>>32;
    if !base || base>n-8 || mask<0 || mask>=(1<<humans) || (initial && mask) {return 0;}
    let at=base;let i=0;
    while i<humans {
        if mask&(1<<i) {
            if at+hand_bytes>n-8 || !decode_hand(p+at,hand_pose) {return 0;}
            at=at+hand_bytes;
        }
        i=i+1;
    }
    if at!=n-8 {return 0;}
    if game_client_receive(replica,p,base)!=1 {return 0;}
    i=0;at=base;
    while i<humans {
        if mask&(1<<i) {bytes_copy(hand_command(i),p+at,hand_bytes);at=at+hand_bytes;}
        else {store64(hand_command(i),0);}
        i=i+1;
    }
    return 1;
}
fn unpack_turn(initial) {
    let seen=0;let j=0;
    while j<game_client_count(replica) {
        let e=game_client_entity(replica,j);
        let flags=game_entity_flags(e);let value=game_entity_value(e);let i=flags>>45;
        if flags<0 || value<0 || i>=humans || !player_present(i) || (seen&(1<<i)) ||
            game_entity_kind(e)!=1 || (!j && i!=local_id) {return 0;}
        seen=seen|(1<<i);
        if initial {store64(net_ids+i*8,game_entity_id(e));}
        if net_id(i)!=game_entity_id(e) {return 0;}
        let c=command(i);
        write_command(c,flags&1048575,(flags>>20)&1048575,(value&1048575)-360000,
            (value>>20)-180000,(flags>>40)&31);
        if !valid_command(c) {return 0;}
        j=j+1;
    }
    if initial {return seen==(1<<humans)-1;}
    let i=0;
    while i<humans {
        if !(seen&(1<<i)) && player_present(i) {leave_turn(i);}
        i=i+1;
    }
    return 1;
}
fn apply_snapshot(p,n,initial,now) {
    let prior=game_client_ack(replica);
    if !snapshot_hands(p,n,initial) {
        return net_fail("Invalid server snapshot");
    }
    if initial {session_tick=game_net_tick(replica);}
    let expected=tick;
    if !initial {expected=expected+1;}
    if game_net_tick(replica)-session_tick!=expected || game_client_ack(replica)>expected ||
        !unpack_turn(initial) {return net_fail("Invalid turn or player seat");}
    if !initial {step_pair();}
    if checksum()!=(load64(p+n-8)&4294967295) {return net_fail("World mismatch. Check game versions and mods");}
    let i=0;
    while i<game_client_count(replica) {
        let row=game_client_entity(replica,i);let body=actor(game_entity_flags(row)>>45);
        if game_x(body)!=game_entity_x(row) || game_y(body)!=game_entity_y(row) ||
            game_z(body)!=game_entity_z(row) || load64(body+YAW)!=game_entity_yaw(row) ||
            load64(body+PITCH)!=game_entity_pitch(row) {return net_fail("Player pose mismatch");}
        i=i+1;
    }
    snapshot_time=now*1000;
    let ack=game_client_ack(replica);
    if ack>prior {
        let ms=as_clamp(now-load64(sent_times+(ack%16)*8),0,9999);
        if latency {latency=(latency*7+ms+4)/8;}else {latency=ms;}
    }
    return 1;
}

// Replay the visual grip alongside movement. The previous confirmed pose
// is the starting point for the trail after every server correction.
fn predict_grip(data) {
    let p=self();let k=ability(p);let v=load64(data);
    if !v || stunned(p) || tumbling(p) || !(sword(k) || k==SPEAR || k==STAFF) || !decode_hand(data,hand_pose) {
        store64(local_grip,0);return 0;
    }
    let mode=(v>>55)&3;let yaw=(v>>36)&524287;let b=local_grip+T_BLADE;
    let tip=b+B_TIP;let x=game_x(tip);let y=game_y(tip);let z=game_z(tip);
    place_grip(b,game_x(local_motion),eye(p)+game_y(local_motion)-game_y(p),game_z(local_motion),
        k,hand_pose,hand_pose+24,yaw);
    let dy=game_y(tip)-y;
    let speed=render_root(dist2(game_x(tip)-x,game_z(tip)-z)+dy*dy);
    if (v>>57) || load64(local_grip)!=actor_address(local_id) || load64(local_grip+T_KIND)!=k ||
       load64(local_grip+T_MODE)!=mode || speed>1300 || game_abs(angle_delta(yaw,load64(local_grip+T_YAW)))>15000 {
        store64(local_grip+T_COUNT,0);speed=0;
    }
    store64(local_grip,actor_address(local_id));store64(local_grip+T_KIND,k);
    store64(local_grip+T_MODE,mode);store64(local_grip+T_SPEED,speed);store64(local_grip+T_YAW,yaw);
    record_hand(local_grip,b);
}
// Replay at most the sixteen unacknowledged controls after a correction.
// Never run attack logic, spend mana or write to a Fighter during prediction.
fn predict_controls() {
    if game_client_due(replica)==game_client_pending(replica) {
        game_copy_snapshot(local_motion,self(),fighter_bytes/8);
        bytes_copy(local_grip,hand_state(local_id),tracking_bytes);
    }
    let p=game_client_next(replica);
    while p {
        let extra=load64(extra_at(local_id,game_input_seq(p)));
        if !decode_control(decoded,p,extra) {return net_fail("Invalid local control");}
        if !round_wait && living(self()) {
            steer(local_motion,load64(decoded),load64(decoded+16),load64(decoded+24));
            if !stunned(self()) {
                countdown(local_motion+DASH_CD);
                move_body(local_motion,load64(decoded),load64(decoded+8),1);
            }
            predict_grip(input_hand(local_id,game_input_seq(p)));
        }
        if !record_wizard(game_client_work(replica),local_motion,decoded,local_id) ||
            !game_client_commit(replica) {return net_fail("Could not predict movement");}
        p=game_client_next(replica);
    }
    return 1;
}
// The renderer reads bodies by stable seat address. Substitute only for the
// duration of a frame, including HUD/camera queries. Never smear a teleport.
fn network_view(now) {
    if !game_client_self(replica) || round_wait {return 0;}
    game_copy_snapshot(saved_fighters,fighters,humans*fighter_bytes/8);
    bytes_copy(guest_hands,tracking,humans*tracking_bytes);view_hands=guest_hands;
    let fraction=as_clamp((now-snapshot_time)*60,0,1000000);
    let j=0;
    while j<game_client_count(replica) {
        let e=game_client_entity(replica,j);
        let p=actor(game_entity_flags(e)>>45);
        if living(p) && !tumbling(p) {
            if !j {
                let pose=game_client_local(replica);
                if game_client_pending(replica) && !stunned(p) {
                    store64(p,game_entity_x(pose));store64(p+8,game_entity_y(pose));store64(p+16,game_entity_z(pose));
                    store64(p+WALK,load64(local_motion+WALK));
                }
                set_angles(p,game_entity_yaw(pose)+mouse_x,game_entity_pitch(pose)+mouse_y);
            }else if fraction<1000000 {
                let x=game_client_lerp(replica,j,0,fraction);let y=game_client_lerp(replica,j,1,fraction);
                let z=game_client_lerp(replica,j,2,fraction);
                if dist2(x-game_x(p),z-game_z(p))<1000000 && game_abs(y-game_y(p))<1000 {
                    store64(p,x);store64(p+8,y);store64(p+16,z);
                    set_angles(p,game_client_lerp(replica,j,3,fraction),game_client_lerp(replica,j,4,fraction));
                }
            }
            bounds(p);
            let id=seat(p);let h=guest_hands+id*tracking_bytes;
            if !j && game_client_pending(replica) && load64(local_grip)==actor_address(id) && !stunned(p) {
                bytes_copy(h,local_grip,tracking_bytes);
            }else if vr_blade_direct(p) {
                let old=saved_fighters+id*fighter_bytes;
                shift_grip(h,game_x(p)-game_x(old),game_y(p)-game_y(old),game_z(p)-game_z(old));
            }
        }
        j=j+1;
    }
    return 1;
}
fn network_restore() {
    view_hands=0;
    game_copy_snapshot(fighters,saved_fighters,humans*fighter_bytes/8);
}
