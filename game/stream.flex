import "../flexscript/lib/net.flex";

// Ordered, length-prefixed messages over nonblocking TCP. Reserve space per
// connection once. A slow reader can only fill its own bounded write queue.
// Header: descriptor+1, last received ms, partial read, write head and tail.
// Followed by 1 KiB of framing/input scratch and 32 KiB of output.
// A full ten-seat snapshot with ten tracked weapons takes 1,016 bytes.
global streams=0;
global stream_bytes=33832;
global stream_output=1064;
global stream_packet_max=1016;
fn stream_at(i) {return streams+i*stream_bytes;}
fn stream_fd(i) {return load64(stream_at(i))-1;}
fn stream_message(i) {return stream_at(i)+48;}
fn stream_open(i,fd,now) {
    let s=stream_at(i);bytes_fill(s,0,40);
    store64(s,fd+1);store64(s+8,now);
    store64(s+40,1);syscall(54,fd,6,1,s+40,4,0);
    store64(s+40,32768);syscall(54,fd,1,7,s+40,4,0);
}
fn stream_close(i) {
    if stream_fd(i)>=0 {tcp_close(stream_fd(i));store64(stream_at(i),0);}
}
fn stream_idle(i,now) {return now-load64(stream_at(i)+8);}
// Zero means a partial message, -1 means closed or invalid. Never read
// beyond this record, even when several frames arrive in a single burst.
fn stream_read(i,now) {
    let s=stream_at(i);let have=load64(s+16);let end=8;
    while 1 {
        if have>=8 {
            let size=load64(s+40);
            if size<8 || size>stream_packet_max || size%8 {return -1;}
            end=8+size;
            if have==end {store64(s+16,0);store64(s+8,now);return size;}
        }
        let n=syscall(0,stream_fd(i),s+40+have,end-have,0,0,0);
        if n== -11 || n== -4 {store64(s+16,have);return 0;}
        if n<=0 {return -1;}
        have=have+n;
    }
    return -1;
}
fn stream_flush(i) {
    let s=stream_at(i);let head=load64(s+24);let tail=load64(s+32);
    if head==tail {return 1;}
    let n=syscall(44,stream_fd(i),s+stream_output+head,tail-head,16384,0,0);
    if n== -11 || n== -4 {return 1;}
    if n<=0 {return 0;}
    head=head+n;
    if head==tail {head=0;store64(s+32,0);}
    store64(s+24,head);return 1;
}
fn stream_send(i,p,n) {
    if n<8 || n>stream_packet_max || n%8 || stream_fd(i)<0 {return 0;}
    let s=stream_at(i);let head=load64(s+24);let tail=load64(s+32);
    if tail+n+8>32768 {
        if tail-head+n+8>32768 {return 0;}
        bytes_copy(s+stream_output,s+stream_output+head,tail-head);tail=tail-head;store64(s+24,0);
    }
    let at=s+stream_output+tail;store64(at,n);game_copy_snapshot(at+8,p,n/8);
    store64(s+32,tail+8+n);
    return stream_flush(i);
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
// The menu accepts numeric IPv4 addresses. Initiate the connect and poll
// it in later frames so even an unreachable host cannot freeze Escape.
fn connect_ipv4(ip,port,tmp) {
    if !net_init() {return -1;}
    let parse=ffi_symbol(net_libc,"inet_pton");
    bytes_fill(tmp,0,16);store8(tmp,2);store8(tmp+2,port>>8);store8(tmp+3,port&255);
    if !parse || ffi_call_i32(parse,2,ip,tmp+4,0,0,0)!=1 {return -1;}
    let fd=syscall(41,2,0x80801,0,0,0,0);
    if fd<0 {return -1;}
    let result=syscall(42,fd,tmp,16,0,0,0);
    if result && result!= -115 {tcp_close(fd);return -1;}
    return fd;
}
fn connection_state(fd,tmp) {
    store64(tmp,(fd&4294967295)|(4<<32));
    let n=syscall(7,tmp,1,0,0,0,0);
    if !n || n== -4 {return 0;}
    store64(tmp,0);store64(tmp+8,4);
    if n<0 || syscall(55,fd,1,4,tmp,tmp+8,0) || load64(tmp) {return -1;}
    return 1;
}
