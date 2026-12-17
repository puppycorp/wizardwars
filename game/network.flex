import "match.flex";
import "io.flex";
import "../flexscript/lib/net.flex";

// Two peers exchange one bounded input record per simulation tick. No world
// pointers, code, assets or paths cross the wire. The host chooses the map.
// This synchronous protocol is intended for a trusted, low-latency LAN.
global address=0;
global service=0;
global peer= -1;
global outbound=0;
global inbound=0;
global protocol=0x575A575300000009;
global net_error=0;
global lobby=0;
global lobby_ip=0;
global lobby_error=0;
global listening= -1;
global lobby_deadline=0;
fn mix_word(h,n) {
    return ((h^(n&4294967295)^((n>>32)&4294967295))*16777619)&4294967295;
}
fn mix_record(h,p,bytes) {
    let end=p+bytes;
    while p<end {h=mix_word(h,load64(p));p=p+8;}
    return h;
}
// Addresses identify local lifetimes. Compare their resolved seats so peers
// that have previously played different matches can still join the same game.
fn mix_bodies(h,base,count) {
    let end=base+count*chunk_size;let next=base+THROWN_BY;
    while next<end {
        let owner=load64(next);
        if owner>0 {
            h=mix_record(h,base,next-base);
            let seat_id=actor_resolve(owner);
            if seat_id<0 {h=mix_word(h,-1);}else {h=mix_word(h,seat_id+1);}
            base=next+8;
        }
        next=next+chunk_size;
    }
    return mix_record(h,base,end-base);
}
// The first HP word exists for every seat.
// Occupied seats include the body, actor attributes and inventory in full.
fn mix_fighter(h,id) {
    let hp=actor_hp(id);let side=actor_team(id);
    h=mix_word(h,hp);
    if !side {return h;}
    let p=actor(id);
    h=mix_record(h,p,56);h=mix_word(h,hp);h=mix_word(h,actor_mana(id));
    h=mix_word(h,load64(p+YAW));h=mix_word(h,load64(p+PITCH));
    h=mix_word(h,side);h=mix_word(h,actor_kind(id));h=mix_word(h,load64(p+ACTIVE));
    h=mix_word(h,actor_stun(id));h=mix_word(h,actor_guard(id));
    // Include both samples, rig, impulse scale and clock. The transient
    // physics arena is rebuilt from these words and the world each tick.
    if actor_tumble(id) {h=mix_record(h,ragdoll(id),game_ragdoll_state_bytes());}
    h=mix_word(h,actor_parry(id));h=mix_word(h,actor_recovery(id));
    h=mix_record(h,p+STANCE,WALK+8-STANCE);h=mix_word(h,actor_frame(id));
    h=mix_word(h,actor_windup(id));h=mix_word(h,actor_form(id));
    if species(p)==TROLL {h=mix_word(h,actor_heavy(id));}
    h=mix_record(h,p+CHANNEL,CHARGE+8-CHANNEL);h=mix_word(h,actor_strike(id));
    h=mix_word(h,actor_fire_ticks(id));
    if actor_frame(id) {
        h=mix_word(h,actor_recoil(id));h=mix_word(h,actor_rollback(id));
        h=mix_word(h,actor_hits_a(id));h=mix_word(h,actor_hits_b(id));
        // Only the most recent centreline can affect next tick's sweep.
        h=mix_record(h,blade_at(id,0)+B_ROOT,72);
    }
    h=mix_record(h,p+DASH_CD,MESSAGE-DASH_CD);
    h=mix_word(h,actor_immunity(id));h=mix_record(h,p+BOTTLES,BLOCK_TYPE+8-BOTTLES);
    h=mix_word(h,actor_trigger(id));h=mix_word(h,actor_combo(id));
    h=mix_word(h,actor_sidestep(id));h=mix_word(h,actor_reaction(id));
    h=mix_record(h,p+DESCENDING,GOLD+8-DESCENDING);h=mix_word(h,actor_respawn(id));
    return mix_record(h,p+RANK,fighter_bytes-RANK);
}
// Hash simulation data in seat/grid order. A toast's string pointer, the
// viewer, rendering caches, input queue and audio state are local only.
fn checksum() {
    let h=mix_word(2166136261,tick);h=mix_word(h,random_state);
    h=mix_word(h,rules);h=mix_word(h,round_no);h=mix_word(h,round_wait);
    h=mix_word(h,score_a);h=mix_word(h,score_b);h=mix_word(h,result);
    h=mix_word(h,chapter);h=mix_word(h,lane_waves);
    h=mix_word(h,wave);h=mix_word(h,spawned);h=mix_word(h,spawn_in);
    h=mix_word(h,mission);h=mix_word(h,banished);h=mix_word(h,capture_ticks);h=mix_word(h,ring);
    let i=0;
    while i<max_fighters {h=mix_fighter(h,i);i=i+1;}
    i=0;
    while i<piece_count {
        let c=piece(i);h=mix_word(h,index_of(c));h=mix_word(h,load64(c));i=i+1;
    }
    i=0;
    while i<shot_max {
        let b=bolt(i);
        if load64(b) {
            h=mix_word(h,i);h=mix_record(h,b,SOURCE);h=mix_word(h,actor_resolve(load64(b+SOURCE)));
            h=mix_record(h,b+KIND,shot_bytes-KIND);
        }
        i=i+1;
    }
    if crater_cells {h=mix_record(h,terrain,10208);}
    h=mix_bodies(h,rubble,128);
    h=mix_record(h,tethers,humans*cord_bytes);
    h=mix_bodies(h,loot_bodies,loot_max);
    return mix_record(h,loot,loot_max*80);
}
fn exchange(timeout) {
    let deadline=net_now()+timeout;
    if !tcp_write(peer,outbound,64,deadline) {return 0;}
    let read=0;
    while read<64 {
        let n=tcp_read(peer,inbound+read,64-read,deadline);
        if n<=0 {return 0;}
        read=read+n;
    }
    return load64(inbound)==protocol;
}
fn valid_command(c) {
    return actor_valid_input(load64(c),load64(c+8),load64(c+16),load64(c+24),load64(c+32));
}
fn network_connect(map_seed) {
    if !address {return map_seed;}
    if !service {service="42420";}
    humans=2;
    if local_id {
        peer=tcp_connect(address,service,8000);
        require(peer>=0,"Could not join the host");
    }else {
        let listener=tcp_listen(address,service,1);
        require(listener>=0,"Cannot listen on this address and port");
        say("Waiting for one player on ");say(address);say(" port ");say(service);say("\n");
        peer=tcp_accept(listener,net_now()+120000);tcp_close(listener);
        require(peer>=0,"Timed out waiting for a player");
    }
    let agreed=agree_settings(map_seed);
    require(agreed>=0,"Incompatible peer or handshake timeout");
    return agreed;
}
fn agree_settings(map_seed) {
    if !inbound {inbound=alloc(64);outbound=alloc(64);}
    store64(outbound,1);syscall(54,peer,6,1,outbound,4,0);
    store64(outbound,protocol);store64(outbound+8,local_id);
    store64(outbound+16,rules);store64(outbound+24,map_seed);store64(outbound+32,build);
    store64(outbound+40,start_slot);
    if !exchange(4500) || load64(inbound+8)!=1-local_id ||
        load64(inbound+32)<0 || load64(inbound+32)>2 {return -1;}
    if local_id {
        let id=load64(inbound+16);map_seed=load64(inbound+24);let slot=load64(inbound+40);
        if id<0 || id>MOBA || map_seed<0 || map_seed>4294967295 || (slot!=1 && slot!=8) {return -1;}
        rules=id;start_slot=slot;guest_build=build;build=load64(inbound+32);
    }else {guest_build=load64(inbound+32);}
    say("Connected for ");say(mode_name(rules));say("\n");
    return map_seed;
}
fn network_ready() {
    if peer<0 {return 1;}
    store64(outbound+8,-1);store64(outbound+16,checksum());
    return exchange(9000) && load64(inbound+8)== -1 && load64(inbound+16)==load64(outbound+16);
}
fn network_step() {
    sample_command();
    if peer>=0 {
        store64(outbound+8,tick);store64(outbound+16,checksum());
        bytes_copy(outbound+24,command(local_id),40);
        if !exchange(4500) {net_error="Peer left or timed out";return 0;}
        if load64(inbound+8)!=tick || !valid_command(inbound+24) {
            net_error="Invalid input frame";return 0;
        }
        if load64(inbound+16)!=load64(outbound+16) {net_error="Simulation mismatch";return 0;}
        bytes_copy(command(1-local_id),inbound+24,40);
    }
    return step_pair();
}
fn disconnect() {
    if peer>=0 {
        if net_error {say(net_error);say("\n");}
        tcp_close(peer);peer= -1;
        say("Shared state ");write_number(checksum());say(" at tick ");write_number(tick);say("\n");
    }
    if listening>=0 {tcp_close(listening);listening= -1;}
}
fn valid_ip(s) {
    let n=0;let dots=0;let value=0;
    while load8(s) {
        let ch=load8(s);
        if ch==46 {
            if !n || dots>=3 {return 0;}
            n=0;dots=dots+1;value=0;
        }else {
            if ch<48 || ch>57 || n>=3 || (n && !value) {return 0;}
            n=n+1;value=value*10+ch-48;
            if value>255 {return 0;}
        }
        s=s+1;
    }
    return n && dots==3;
}
fn show_lobby(id) {
    if !lobby_ip {lobby_ip=alloc(16);}
    lobby=id;lobby_error=0;
}
fn close_lobby() {
    if listening>=0 {tcp_close(listening);listening= -1;}
    lobby=0;lobby_error=0;
}
fn paired(fd,seat_id) {
    let prior_mode=rules;let prior_build=build;let prior_seed=seed;let prior_slot=start_slot;
    peer=fd;local_id=seat_id;humans=2;
    let agreed=agree_settings(seed);
    if agreed>=0 {
        restart(agreed);
        if network_ready() {close_lobby();return 1;}
    }
    disconnect();local_id=0;humans=1;rules=prior_mode;build=prior_build;start_slot=prior_slot;
    restart(prior_seed);show_lobby(seat_id+1);lobby_error="Check game versions and mods";
    return 0;
}
fn lobby_start() {
    let ip=lobby_ip;
    if !load8(ip) {ip="127.0.0.1";}
    if !valid_ip(ip) {lobby_error="Enter four numbers separated by dots";return 0;}
    if lobby==1 {
        listening=tcp_listen(ip,"42420",1);
        if listening<0 {lobby_error="Cannot host on this address";return 0;}
        lobby_deadline=net_now()+120000;show_lobby(3);
    }else if lobby==2 {
        let fd=tcp_connect(ip,"42420",1800);
        if fd<0 {lobby_error="Could not connect to that host";return 0;}
        return paired(fd,1);
    }
    return 0;
}
fn lobby_poll() {
    if lobby!=3 {return 0;}
    if net_now()>=lobby_deadline {
        close_lobby();show_lobby(1);lobby_error="Nobody joined in two minutes";return 0;
    }
    // The listener is nonblocking, so Escape and window close still work.
    let fd=syscall(288,listening,0,0,0x80800,0,0);
    if fd>=0 {
        tcp_close(listening);listening= -1;
        return paired(fd,0);
    }
    if fd!= -11 && fd!= -4 {close_lobby();show_lobby(1);lobby_error="Connection failed";}
    return 0;
}
fn lobby_type(code) {
    if lobby==3 {return 0;}
    let n=net_length(lobby_ip);let ch=0;
    if code==42 && n>0 {store8(lobby_ip+n-1,0);lobby_error=0;return 1;}
    if code==76 {store8(lobby_ip,0);lobby_error=0;return 1;}
    if code==55 || code==99 {ch=46;}
    if code>=30 && code<=39 {ch=48+(code-29)%10;}
    if code>=89 && code<=98 {ch=48+(code-88)%10;}
    if ch && n<15 {store8(lobby_ip+n,ch);store8(lobby_ip+n+1,0);lobby_error=0;return 1;}
    return 0;
}
