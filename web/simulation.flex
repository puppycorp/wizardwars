// One instance per match on the host. A browser keeps its own instance
// and verifies each turn before presenting it. Only the host advances time.
import "../flexscript/libs/game/web.flex";
import "../game/replay.flex";

fn require(ok,message) {
    if !ok {syscall(231,message,0,0,0,0,0);}
    return ok;
}
fn render__sin(angle) {return fixed3_sin(angle);}
fn render__cos(angle) {return fixed3_cos(angle);}
fn gui__zero(p,n) {return bytes_fill(p,0,n);}

fn web_init() {
    survival_init();replication_init();
    room_names=alloc(max_players*16);
    return room_names;
}
fn web_start(id,count,me,map_seed,classes,arena) {
    require(valid_arena(id,arena) && count>=1 && count<=player_limit(id) &&
        me>= -1 && me<count && map_seed>=0 && map_seed<=4294967295 && classes>=0 &&
        classes<(1<<(count*2)),"Invalid match settings");
    let i=0;
    while i<count {
        require(valid_name(load64(room_name(i))) && ((classes>>(2*i))&3)<3,"Invalid player");
        i=i+1;
    }
    replication_clear();net_error=0;
    room_host=me<0;room_stage=SYNCING;
    rules=id;arena_id=arena;humans=count;local_id=as_max(0,me);party_builds=classes;
    // Solo player_build reads build directly, so seed it from the roster too.
    build=(party_builds>>(2*local_id))&3;start_slot=1;
    restart(map_seed);
    if room_host {authority_start();room_stage=LIVE;return publish_turn();}
    return checksum();
}
fn web_frame() {return frame_buffer;}
fn web_command() {return control;}
fn web_tick() {return tick;}
fn web_result() {return result;}
fn web_accept(i,n) {
    if i<0 || i>=humans {return 0;}
    return accept_control(i,control,n);
}
fn web_step(mask) {
    authority_turn(mask,-1);
    return publish_turn();
}
fn web_receive(n,now) {
    if !apply_snapshot(frame_buffer,n,room_stage==SYNCING,now) {require(0,net_error);}
    room_stage=LIVE;
    return result;
}
fn web_input(now) {
    if result || game_client_pending(replica)>=16 {return 0;}
    sample_into(decoded);
    let seq=queue_control(decoded);
    require(seq && game_client_sent(replica),"Could not queue controls");
    store64(sent_times+(seq%16)*8,now);
    require(predict_controls(),net_error);
    return control_bytes;
}
fn run_game() {return 0;}
