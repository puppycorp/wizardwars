import "replication.flex";
import "stream.flex";

// A host plays seat zero. A dedicated server reserves no human seat.
// Clients have exactly one socket (stream 0), independent of their seat.
// Session states are waiting room, verified map load and live play.
global WAITING=1;
global SYNCING=2;
global LIVE=3;
global room_stage=0;
global room_host=0;
global dedicated=0;
global room_size=2;
global room_seat=0;
global room_mask=0;
global ready_mask=0;
global room_builds=0;
global room_mode=0;
global room_seed=0;
global room_slot=0;
global room_info=0;
global room_deadline=0;
global room_dirty=0;
global connecting=0;
global listening= -1;
global old_mode=0;
global old_slot=0;
global old_seed=0;
global address=0;
global service=0;
global joining=0;
global requested_players=2;
global room_address=0;
global room_port=0;
global nickname=0;
global room_names=0;

// Names are optional labels, never player identities. Each is one packed
// word on the wire and has a dedicated NUL terminator for the HUD.
fn local_name() {
    if !nickname {nickname=alloc(16);}
    return nickname;
}
fn room_name(i) {return room_names+i*16;}
fn name_letter(ch) {return (ch>=65 && ch<=90) || (ch>=48 && ch<=57);}
fn valid_name(word) {
    while word {
        if !name_letter(word&255) {return 0;}
        word=word>>8;
    }
    return 1;
}
fn set_name(s) {
    let dest=local_name();let n=0;
    store64(dest,0);
    while load8(s+n) {
        let ch=load8(s+n);
        if ch>=97 && ch<=122 {ch=ch-32;}
        if n>=8 || !name_letter(ch) {return 0;}
        store8(dest+n,ch);n=n+1;
    }
    return n>0;
}

fn room_count() {
    let count=0;let mask=room_mask;
    while mask {count=count+(mask&1);mask=mask>>1;}
    return count;
}
fn room_full() {return room_mask==(1<<room_size)-1;}
fn room_start_index() {
    if dedicated {return 0;}
    return 1;
}
fn room_stop_listening() {
    if listening>=0 {tcp_close(listening);listening= -1;}
}
fn disconnect() {
    if !room_stage {return 0;}
    replay_flush();
    room_stop_listening();
    if room_stage==LIVE {
        if net_error {say(net_error);say("\n");}
        say("Shared state ");write_number(checksum());say(" at tick ");write_number(tick);say("\n");
    }
    let i=0;
    while i<max_players {stream_close(i);i=i+1;}
    replication_clear();room_stage=0;room_mask=0;ready_mask=0;connecting=0;
    return 1;
}
fn restore_solo() {
    disconnect();
    local_id=0;humans=1;rules=old_mode;start_slot=old_slot;
    address=0;joining=0;service=0;net_error=0;
    restart(old_seed);
}
fn room_drop(i) {
    stream_close(i);room_mask=room_mask&((1<<i)^ -1);
    room_builds=room_builds&((3<<(2*i))^ -1);room_dirty=1;
    if room_stage==WAITING {store64(room_name(i),0);}
    if room_stage==LIVE {say("Player ");write_number(i+1);say(" left\n");}
}
fn room_launch() {
    humans=room_size;local_id=room_seat;rules=room_mode;start_slot=room_slot;
    party_builds=room_builds;restart(room_seed);
    replay_start_recording();
    if room_host {authority_start();}
}
// A graphical host can start with the people already in the room. Compact
// gaps left by cancellations before the final seat assignments go out.
fn start_group(now) {
    if !room_host || room_stage!=WAITING || room_count()<2 {return 0;}
    let i=0;let next=0;let classes=0;
    while i<room_size {
        if room_mask&(1<<i) {
            if next!=i {
                game_copy_snapshot(stream_at(next),stream_at(i),stream_bytes/8);
                store64(stream_at(i),0);
                store64(room_name(next),load64(room_name(i)));
                store64(room_name(i),0);
            }
            classes=classes|(((room_builds>>(2*i))&3)<<(2*next));
            next=next+1;
        }else {stream_close(i);}
        i=i+1;
    }
    room_size=next;room_mask=(1<<next)-1;room_builds=classes;
    room_stop_listening();room_stage=SYNCING;room_deadline=now+12000;
    ready_mask=0;if !dedicated {ready_mask=1;}
    room_launch();room_dirty=1;return 1;
}
fn announce_live() {
    room_stage=LIVE;
    say("Connected for ");say(mode_name(rules));say(" with ");write_number(humans);
    say(" players");
    if !dedicated {say(" as player ");write_number(local_id+1);}
    say("\n");return 1;
}
// Client handshake and readiness share a fixed, versioned envelope. The
// server selects all settings except the build and name on each socket.
fn send_hello(kind,value) {
    store64(room_info,protocol);store64(room_info+8,kind);store64(room_info+16,value);
    if kind==WAITING {
        store64(room_info+24,load64(local_name()));
        return stream_send(0,room_info,32);
    }
    return stream_send(0,room_info,24);
}
fn room_open(join,ip,port,count,map_seed) {
    replication_init();replication_clear();
    if !streams {
        streams=alloc(max_players*stream_bytes);room_info=alloc(72+max_players*8);
        room_names=alloc(max_players*16);
    }
    bytes_fill(room_names,0,max_players*16);
    old_mode=rules;old_slot=start_slot;old_seed=map_seed;
    room_host=!join;room_mask=0;ready_mask=0;room_builds=0;room_dirty=0;
    room_mode=rules;room_seed=map_seed;room_size=count;room_slot=start_slot;
    room_seat=0;net_error=0;connecting=0;
    let now=gui_monotonic_ns()/1000000;
    room_deadline=now+120000;
    if !port {port="42420";}
    room_address=ip;room_port=port;
    if join {
        let fd= -1;
        if valid_ip(ip) {
            fd=connect_ipv4(ip,number(port),room_info);
            connecting=1;
        }else {
            // Only command-line startup accepts a DNS name.
            fd=tcp_connect(ip,port,2000);
        }
        if fd<0 {return net_fail("Could not reach that host");}
        stream_open(0,fd,now);
        if !connecting && !send_hello(WAITING,build) {stream_close(0);return net_fail("Host closed the room");}
    }else {
        if count<2 || count>player_limit(rules) {return net_fail("Invalid player count for this mode");}
        listening=tcp_listen(ip,port,max_players);
        if listening<0 {return net_fail("Cannot listen on this address and port");}
        if !dedicated {room_mask=1;room_builds=build;store64(room_name(0),load64(local_name()));}
        say("Waiting for ");write_number(room_size-room_count());say(" player(s) on ");
        say(ip);say(" port ");say(port);say("\n");
    }
    room_stage=WAITING;return 1;
}
fn room_accept(now) {
    let budget=max_players;
    while budget>0 {
        let fd=syscall(288,listening,0,0,0x80800,0,0);
        if fd== -11 || fd== -4 {return 1;}
        if fd<0 {return net_fail("Could not accept a connection");}
        let i=room_start_index();
        while i<room_size && stream_fd(i)>=0 {i=i+1;}
        if i<room_size {stream_open(i,fd,now);}
        else {tcp_close(fd);}
        budget=budget-1;
    }
    return 1;
}
fn room_broadcast() {
    let p=room_info;
    store64(p,protocol);store64(p+8,room_stage);store64(p+16,room_size);
    store64(p+32,room_mask);store64(p+40,room_builds);store64(p+48,room_mode);
    store64(p+56,room_seed);store64(p+64,room_slot);
    let i=0;
    while i<room_size {store64(p+72+i*8,load64(room_name(i)));i=i+1;}
    i=room_start_index();room_dirty=0;
    while i<room_size {
        if room_mask&(1<<i) {
            store64(p+24,i);
            if !stream_send(i,p,72+room_size*8) {
                if room_stage==SYNCING {return net_fail("A player left during loading");}
                room_drop(i);
            }
        }
        i=i+1;
    }
    return 1;
}
fn room_member(i,now) {
    if !stream_flush(i) {return 0;}
    let n=stream_read(i,now);
    if !n {return (room_mask&(1<<i)) || stream_idle(i,now)<5000;}
    let p=stream_message(i);
    if n<24 || load64(p)!=protocol || load64(p+8)!=room_stage {return 0;}
    let value=load64(p+16);
    if room_stage==WAITING {
        if n!=32 || (room_mask&(1<<i)) || value<0 || value>2 || !valid_name(load64(p+24)) {return 0;}
        store64(room_name(i),load64(p+24));
        room_mask=room_mask|(1<<i);room_builds=room_builds|(value<<(2*i));room_dirty=1;
    }else {
        if n!=24 || (ready_mask&(1<<i)) || value!=checksum() {return 0;}
        ready_mask=ready_mask|(1<<i);
    }
    return 1;
}
fn room_send_turn() {
    let hash=publish_turn();let i=room_start_index();
    while i<humans {
        if room_mask&(1<<i) {
            let n=snapshot_for(i,hash);
            if !stream_send(i,frame_buffer,n) {room_drop(i);}
        }
        i=i+1;
    }
}
fn host_wait(now) {
    if room_stage==WAITING && !room_accept(now) {return 0;}
    let i=room_start_index();
    while i<room_size {
        if stream_fd(i)>=0 && !room_member(i,now) {
            if room_stage==SYNCING {return net_fail("Player left or game versions differ");}
            room_drop(i);
        }
        i=i+1;
    }
    if room_stage==WAITING && room_full() {start_group(now);}
    if room_dirty && !room_broadcast() {return 0;}
    if room_stage==SYNCING && ready_mask==room_mask {
        room_send_turn();return announce_live();
    }
    return 0;
}
fn accept_roster(p,n) {
    if n<88 || load64(p)!=protocol {return 0;}
    let stage=load64(p+8);let size=load64(p+16);let me=load64(p+24);
    let mask=load64(p+32);let classes=load64(p+40);let id=load64(p+48);
    let map=load64(p+56);let slot=load64(p+64);
    if (stage!=WAITING && stage!=SYNCING) || id<0 || id>DUNGEON || size<2 || size>player_limit(id) ||
        n!=72+size*8 || me<0 || me>=size || map<0 || map>4294967295 || (slot!=1 && slot!=8 && slot!=9) ||
        mask<1 || mask>=(1<<size) || !(mask&(1<<me)) || classes<0 || classes>=(1<<(2*size)) ||
        ((classes>>(2*me))&3)!=build || load64(p+72+me*8)!=load64(local_name()) ||
        (stage==SYNCING && mask!=(1<<size)-1) {return 0;}
    let i=0;
    while i<size {
        if ((classes>>(2*i))&3)==3 || !valid_name(load64(p+72+i*8)) {return 0;}
        i=i+1;
    }
    i=0;
    while i<size {store64(room_name(i),load64(p+72+i*8));i=i+1;}
    room_stage=stage;room_size=size;room_seat=me;room_mode=id;room_seed=map;
    room_slot=slot;room_builds=classes;room_mask=mask;return 1;
}
fn guest_wait(now) {
    if connecting {
        let state=connection_state(stream_fd(0),room_info);
        if state<0 || stream_idle(0,now)>6000 {return net_fail("Could not reach that host");}
        if !state {return 0;}
        connecting=0;
        if !send_hello(WAITING,build) {return net_fail("Host closed the room");}
    }
    if !stream_flush(0) {return net_fail("Host closed the room");}
    let n=stream_read(0,now);let p=stream_message(0);
    if n<0 {return net_fail("Host closed the room. Check game versions");}
    if !n {return 0;}
    if room_stage==SYNCING {
        if !apply_snapshot(p,n,1,now) {return 0;}
        return announce_live();
    }
    if !accept_roster(p,n) {return net_fail("Invalid room or game version");}
    if room_stage==SYNCING {
        room_deadline=now+12000;room_launch();
        if !send_hello(SYNCING,checksum()) {return net_fail("Host left during loading");}
    }
    return 0;
}
fn room_poll(now) {
    if room_stage==LIVE {return 1;}
    if !room_stage || net_error {return 0;}
    if dedicated && !room_mask {room_deadline=now+120000;}
    if now>=room_deadline {return net_fail("Timed out waiting for other players");}
    if room_host {return host_wait(now);}
    return guest_wait(now);
}
fn wait_for_room() {
    while !net_error {
        if room_poll(gui_monotonic_ns()/1000000) {return 1;}
        syscall(7,0,0,2,0,0,0);
    }
    return 0;
}

// Only the clock can advance a match. Poll each stream independently and
// cap reads so a silent, slow or malformed peer cannot stall the others.
fn host_read(i,now) {
    if !stream_flush(i) || stream_idle(i,now)>8000 {return 0;}
    let budget=16;
    while budget {
        let n=stream_read(i,now);
        if !n {return 1;}
        if n<0 || !accept_control(i,stream_message(i),n) {return 0;}
        budget=budget-1;
    }
    return 1;
}
fn host_frame(now,due) {
    let i=room_start_index();
    while i<humans {
        if (room_mask&(1<<i)) && !host_read(i,now) {room_drop(i);}
        i=i+1;
    }
    if !room_mask {return net_fail("All players left");}
    let seat_id=0;if dedicated {seat_id= -1;}
    while due>0 && !result {
        authority_turn(room_mask,seat_id);
        room_send_turn();due=due-1;
    }
    return 1;
}
fn guest_frame(now,due,until) {
    let budget=8;
    while budget>0 && !result && (!until || tick<until) {
        let n=stream_read(0,now);
        if n<0 {return net_fail("Host disconnected");}
        if !n {budget=0;}
        else {
            if !apply_snapshot(stream_message(0),n,0,now) {return 0;}
            budget=budget-1;
        }
    }
    if result || (until && tick>=until) {return 1;}
    if stream_idle(0,now)>8000 {return net_fail("Server timed out");}
    if !stream_flush(0) {return net_fail("Host disconnected");}
    while due>0 && game_client_pending(replica)<16 {
        sample_into(decoded);
        let seq=queue_control(decoded);
        if !seq || !stream_send(0,control,control_bytes) || !game_client_sent(replica) {
            return net_fail("Unable to send controls");
        }
        store64(sent_times+(seq%16)*8,now);due=due-1;
    }
    return predict_controls();
}
fn network_frame(now,due,until) {
    if until {due=as_min(due,until-tick);}
    if room_host {return host_frame(now/1000,due);}
    return guest_frame(now/1000,due,until);
}
// Used by the display-free server and the real client capture path.
fn run_room(clock,until) {
    game_clock_reset(clock);
    while !result && !net_error && (!until || tick<until) {
        let now=gui_monotonic_ns()/1000;
        network_frame(now,game_advance(clock,now),until);
        syscall(7,0,0,1,0,0,0);
    }
    return !net_error;
}
