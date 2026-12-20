import "replication.flex";

global WAITING=1;
global SYNCING=2;
global LIVE=3;
global room_stage=0;
global room_host=0;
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
