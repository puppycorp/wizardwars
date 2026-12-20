import "network.flex";

global lobby=0;
global lobby_ip=0;
global lobby_error=0;
global lobby_port=0;
global lobby_field=0;
global lan_choice=0;
fn show_lobby(id) {
    if !lobby_ip {lobby_ip=alloc(16);lobby_port=alloc(6);}
    if id==1 {requested_players=as_clamp(requested_players,2,player_limit(rules));}
    lobby=id;lobby_error=0;lobby_field=0;
}
fn close_lobby() {
    if room_stage {restore_solo();}
    lobby=0;lobby_error=0;
}
fn lobby_start() {
    let ip=lobby_ip;let port=lobby_port;
    if !load8(ip) {ip="127.0.0.1";}
    if !load8(port) {port="42420";}
    if !valid_ip(ip) {lobby_error="Enter four numbers separated by dots";return 0;}
    if number(port)<1 || number(port)>65535 {lobby_error="Choose a port from 1 to 65535";return 0;}
    if !room_open(lobby==2,ip,port,requested_players,seed) {
        lobby_error=net_error;net_error=0;return 0;
    }
    show_lobby(3);return 1;
}
fn lobby_poll() {
    if lobby!=3 {return 0;}
    if room_poll(gui_monotonic_ns()/1000000) {lobby=0;return 1;}
    if net_error {
        let message=net_error;let form=2;
        if room_host {form=1;}
        restore_solo();show_lobby(form);lobby_error=message;
    }
    return 0;
}
fn lobby_type(code) {
    if lobby==3 {return 0;}
    if code==43 {lobby_field=(lobby_field+1)%3;return 1;}
    if lobby==1 && (code==GUI_KEY_LEFT || code==GUI_KEY_RIGHT) {
        let delta=1;if code==GUI_KEY_LEFT {delta= -1;}
        requested_players=as_clamp(requested_players+delta,2,player_limit(rules));
        return 1;
    }
    if lobby==1 && code==15 && lobby_field!=2 {return choose_lan_address();}
    let field=lobby_ip;let limit=15;
    if lobby_field==1 {field=lobby_port;limit=5;}
    if lobby_field==2 {field=local_name();limit=8;}
    let n=net_length(field);let ch=0;
    if code==42 && n>0 {store8(field+n-1,0);lobby_error=0;return 1;}
    if code==76 {bytes_fill(field,0,limit+1);lobby_error=0;return 1;}
    if !lobby_field && (code==55 || code==99) {ch=46;}
    if lobby_field==2 && code>=4 && code<=29 {ch=65+code-4;}
    if code>=30 && code<=39 {ch=48+(code-29)%10;}
    if code>=89 && code<=98 {ch=48+(code-88)%10;}
    if ch && n<limit {store8(field+n,ch);store8(field+n+1,0);lobby_error=0;return 1;}
    return 0;
}
// Linux x86-64 getifaddrs. Only inspect local, up, non-loopback IPv4
// interfaces on explicit request. Multiple presses cycle the suggestions.
fn write_octet(out,n) {
    if n>=10 {out=write_octet(out,n/10);}
    store8(out,48+n%10);return out+1;
}
fn choose_lan_address() {
    let selected=0;let count=0;
    if net_init() {
        let get=ffi_symbol(net_libc,"getifaddrs");let release=ffi_symbol(net_libc,"freeifaddrs");
        let list=alloc(8);
        if get && release && !ffi_call_i32(get,list,0,0,0,0,0) {
            let item=load64(list);
            while item {
                let addr=load64(item+24);
                if (load64(item+16)&9)==1 && addr && (load64(addr)&65535)==2 && load8(addr+4)!=127 {
                    if !selected || count==lan_choice {selected=addr+4;}
                    count=count+1;
                }
                item=load64(item);
            }
            if selected {
                let out=lobby_ip;let i=0;
                while i<4 {
                    if i {store8(out,46);out=out+1;}
                    out=write_octet(out,load8(selected+i));i=i+1;
                }
                store8(out,0);lan_choice=(lan_choice+1)%count;lobby_field=0;lobby_error=0;
            }
            ffi_call(release,load64(list),0,0,0,0,0);
        }
        syscall(11,list,8,0,0,0,0);
    }
    if !selected {lobby_error="No active LAN address found";}
    return selected!=0;
}
