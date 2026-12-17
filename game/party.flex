// Multiplayer menu and in-match overlay. All positions use HUD units.
fn lobby_action(code,click) {
    let x=sw/2;let y=sh/2;
    if click && hover(x-130,y+192,260,42) {close_lobby();return 1;}
    if lobby==3 {
        if code==40 || code==88 || (click && hover(x-201,y+133,402,46)) {
            return start_group(gui_monotonic_ns()/1000000);
        }
        return 0;
    }
    if click {
        if hover(x-224,y-102,292,51) {lobby_field=0;return 1;}
        if hover(x+84,y-102,140,51) {lobby_field=1;return 1;}
        if hover(x-25,y-38,249,51) {lobby_field=2;return 1;}
        if lobby==1 {
            if hover(x-68,y-145,136,41) {return choose_lan_address();}
            if hover(x+46,y+27,48,44) {return lobby_type(GUI_KEY_LEFT);}
            if hover(x+176,y+27,48,44) {return lobby_type(GUI_KEY_RIGHT);}
        }
    }
    if code==40 || code==88 || (click && hover(x-224,y+121,448,52)) {return lobby_start();}
    return lobby_type(code);
}
fn room_field(x,y,w,value,fallback,active) {
    let edge=0xff554760;let c=ivory;
    if active {edge=gold;}
    if !load8(value) {value=fallback;c=muted;}
    rect(x,y,w,51,0xff29203b);rect(x,y+48,w,3,edge);
    center(x+w/2,y+32,value,20,0,1,c);
}
fn room_form(x,y) {
    let title="Host a match";let prompt="ENTER     OPEN ROOM";
    let hint="Tab switches fields. Leave the address blank for local play.";
    if lobby==2 {title="Join a match";prompt="ENTER     JOIN ROOM";}
    center(x,y-184,title,35,1,1,ivory);
    flourish(x,y-159,183);
    label(x-224,y-118,"HOST ADDRESS",12,0,2,gold);
    label(x+84,y-118,"TCP PORT",12,0,2,gold);
    if lobby==1 {
        let c=cyan;if hover(x-68,y-145,136,41) {c=ivory;}
        right_label(x+64,y-118,"L   Use LAN IP",13,c);
    }
    room_field(x-224,y-102,292,lobby_ip,"127.0.0.1",!lobby_field);
    room_field(x+84,y-102,140,lobby_port,"42420",lobby_field==1);
    label(x-224,y-7,"WIZARD NAME",12,0,2,gold);
    room_field(x-25,y-38,249,local_name(),"Optional",lobby_field==2);
    if lobby==1 {
        label(x-224,y+55,mode_name(rules),17,1,1,ivory);
        let c=muted;
        if requested_players>2 {c=gold;}
        panel(x+46,y+27,48,44,0xff493657);center(x+70,y+55,"-",22,0,0,c);
        center(x+135,y+52,digits(requested_players,1),20,0,0,ivory);
        center(x+135,y+70,"PLAYERS",10,0,1,muted);
        c=muted;if requested_players<player_limit(rules) {c=gold;}
        panel(x+176,y+27,48,44,0xff493657);center(x+200,y+55,"+",22,0,0,c);
        if rules==DUEL {hint="Duel is one-on-one. Other modes support larger groups.";}
    }else {
        label(x-224,y+55,"YOUR BUILD",13,0,1,muted);
        right_label(x+224,y+55,build_name(build),17,cyan);
    }
    if lobby_field==2 {hint="Use up to eight letters A-Z or digits. Delete clears the name.";}
    if lobby_error {center(x,y+101,lobby_error,14,0,0,red);}
    else {center(x,y+101,hint,13,0,0,muted);}
    let bg=gold;if hover(x-224,y+121,448,52) {bg=ivory;}
    panel(x-224,y+121,448,52,bg);center(x,y+153,prompt,15,0,2,plum);
}
fn seat_label(x,y,i,size,c) {
    return label(label(x,y,"P",size,0,0,c),y,digits(i+1,1),size,0,0,c);
}
fn waiting_room(x,y) {
    let title="Waiting for players";
    if !room_mask {title="Connecting";}
    if room_stage==SYNCING {title="Loading the arena";}
    center(x,y-192,title,28,1,1,ivory);
    let ip=room_address;
    if !valid_ip(ip) {ip="Custom host";}
    let at=x-(measure(ip,17,0,0)+measure(room_port,17,0,0)+9)/2;
    at=label(at,y-158,ip,17,0,0,cyan);
    label(label(at,y-158,":",17,0,0,cyan),y-158,room_port,17,0,0,cyan);
    flourish(x,y-134,208);
    if !room_mask {center(x,y+16,"Requesting a seat",16,0,1,muted);return 0;}
    label(x-230,y-96,mode_name(room_mode),16,1,1,gold);
    at=label(x+102,y-96,digits(room_count(),1),15,0,0,ivory);
    at=label(at,y-96," / ",15,0,0,muted);
    at=label(at,y-96,digits(room_size,1),15,0,0,ivory);
    label(at+9,y-96,"PLAYERS",12,0,1,muted);
    let i=0;
    while i<room_size {
        let xx=x-232+(i%2)*237;let yy=y-72+i/2*40;
        let c=muted;let bg=0xff211b30;let text="OPEN";
        if room_mask&(1<<i) {
            bg=0xff362947;c=pale;text=build_name((room_builds>>(2*i))&3);
            if i==room_seat {c=cyan;bg=0xff21354b;}
        }
        plate(xx,yy,227,35,bg,2);seat_label(xx+11,yy+23,i,14,c);
        if (room_mask&(1<<i)) && load8(room_name(i)) {
            label(xx+47,yy+23,room_name(i),12,0,0,c);
            right_label(xx+215,yy+23,text,12,muted);
            if i==room_seat {rect(xx,yy+4,3,27,cyan);}
        }else {
            label(xx+61,yy+23,text,13,0,1,c);
            if i==room_seat {right_label(xx+210,yy+23,"YOU",11,cyan);}
        }
        i=i+1;
    }
    if room_host && room_count()>=2 && room_stage==WAITING {
        let c=gold;if hover(x-201,y+133,402,46) {c=ivory;}
        panel(x-201,y+133,402,46,c);
        center(x,y+162,"ENTER    START NOW",15,0,2,plum);return 1;
    }
    let text="The match starts when the room fills.";
    if room_host && same(ip,"127.0.0.1") {text="Local room. Join from another copy on this computer.";}
    else if room_host {text="Share the address and port with your friends.";}
    center(x,y+162,text,14,0,0,muted);
}
fn lobby_ui() {
    let x=sw/2;let y=sh/2;
    rect(0,0,sw,sh,0xa3110d22);panel(x-287,y-243,574,486,0xfa110d22);
    if lobby==3 {waiting_room(x,y);}else {room_form(x,y);}
    let c=muted;if hover(x-130,y+192,260,42) {c=ivory;}
    center(x,y+217,"ESC    BACK",13,0,2,c);
}
fn party_badge() {
    let x=sw-92;let y=174;
    panel(x-72,y-17,144,31,ink);
    seat_label(x-59,y+4,local_id,13,cyan);
    if room_host {right_label(x+56,y+4,"HOST",12,ivory);}
    else {
        let c=ivory;if latency>120 {c=gold;}
        right_label(x+30,y+4,digits(latency,1),13,c);right_label(x+56,y+4,"ms",12,c);
        if stream_idle(0,gui_monotonic_ns()/1000000)>600 {toast(190,"Waiting for host",gold);}
    }
}
// Keep the combat controls nearby while Tab shows the live roster.
fn party_board() {
    let x=sw/2;let y=sh/2;
    rect(0,0,sw,sh,0x62120323);panel(x-411,y-239,822,478,0xf5100d22);
    label(x-362,y-180,mode_name(rules),25,1,1,ivory);
    if rules==DUNGEON {
        let at=label(x-216,y-180,"FLOOR",15,0,2,gold);
        label(at+8,y-180,digits(dungeon_floor,1),18,0,0,ivory);
    }
    label(x+114,y-180,"Controls",24,1,1,ivory);
    rect(x-362,y-156,724,1,gold);
    label(x-355,y-125,"PLAYER",12,0,1,muted);
    label(x-184,y-125,"BUILD",12,0,1,muted);
    label(x-82,y-125,"STATUS",12,0,1,muted);
    right_label(x+44,y-125,"KILLS",12,muted);
    let i=0;
    while i<humans {
        let line=y-94+i*29;let p=actor(i);let c=cyan;let state_text="ALIVE";
        if hostile(p,self()) {c=red;}
        if !living(p) {state_text="DOWN";}
        if !player_present(i) {
            state_text="LEFT";if rules==ROYALE || rules==MOBA {state_text="BOT";}
        }
        if i==local_id {
            rect(x-365,line-19,426,26,0xff342a46);rect(x-365,line-19,3,26,gold);
        }
        let name=room_name(i);let nc=ivory;
        if i==local_id {nc=gold;if !load8(name) {name="YOU";}}
        seat_label(x-355,line,i,14,c);label(x-311,line,name,13,0,0,nc);
        label(x-184,line,build_name(player_build(i)),13,0,1,ivory);
        label(x-82,line,state_text,12,0,1,c);right_label(x+44,line,digits(load64(p+KILLS),1),14,ivory);
        i=i+1;
    }
    let a=x+114;
    guide_row(a,y-107,"WASD","Move");guide_row(a,y-76,"MOUSE","Aim");
    guide_row(a,y-45,"L / R / MID","Use ability");guide_row(a,y-14,"1 - 0","Select slot");
    guide_row(a,y+17,"Q","Parry or guard");guide_row(a,y+48,"F / SHIFT","Dash or sprint");
    guide_row(a,y+79,"SPACE","Jump");guide_row(a,y+110,"E / G","Take or drop");
    guide_row(a,y+141,"X / R","Flask or reload");
    center(x,y+207,"Release Tab to return     /     Esc to leave the match",13,0,1,muted);
}
