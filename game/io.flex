fn say(s) {
    let n=0;while s && load8(s+n) {n=n+1;}
    syscall(1,2,s,n,0,0,0);
}
fn require(ok,message) {
    if !ok {
        say("WizardWars: ");say(message);
        if gui_error {say(" - ");say(gui_error);}
        say("\n");syscall(231,1,0,0,0,0,0);
    }
    return ok;
}
fn same(a,b) {
    while load8(a) && load8(a)==load8(b) {a=a+1;b=b+1;}
    return load8(a)==load8(b);
}
fn number(s) {
    let v=0;
    require(load8(s),"Expected a number");
    while load8(s) {
        let c=load8(s);
        require(c>=48 && c<=57,"Expected a positive integer");
        v=v*10+c-48;
        require(v<=4294967295,"Number too large");
        s=s+1;
    }
    return v;
}
// Return an owned, NUL-terminated buffer. The preceding word is its length.
fn read_asset(path) {
    let fd=syscall(2,path,0,0,0,0,0);
    require(fd>=0,path);
    let bytes=syscall(8,fd,0,2,0,0,0);
    require(bytes>0 && bytes<=134217728,path);
    syscall(8,fd,0,0,0,0,0);
    let data=alloc(bytes+9);
    store64(data,bytes);
    data=data+8;
    let offset=0;
    while offset<bytes {
        let n=syscall(0,fd,data+offset,bytes-offset,0,0,0);
        require(n>0,path);
        offset=offset+n;
    }
    syscall(3,fd,0,0,0,0,0);
    store8(data+bytes,0);
    return data;
}
fn release_asset(p) {return syscall(11,p-8,load64(p-8)+9,0,0,0,0);}
fn write_file(path,data,bytes) {
    if !path || bytes<0 || (bytes>0 && !data) {return 0;}
    let fd=syscall(2,path,577,420,0,0,0);
    if fd<0 {return 0;}
    let off=0;
    while off<bytes {
        let n=syscall(1,fd,data+off,bytes-off,0,0,0);
        if n<=0 {syscall(3,fd,0,0,0,0,0);return 0;}
        off=off+n;
    }
    syscall(3,fd,0,0,0,0,0);
    return 1;
}
fn write_number(n) {
    if n<0 {say("-");n= -n;}
    if n>=10 {write_number(n/10);}
    syscall(1,2,"0123456789"+n%10,1,0,0,0);
}

// The SetaScript entry point takes no arguments. Linux exposes the original
// arguments as NUL-separated bytes, including spaces and empty arguments.
fn process_args() {
    let path="/proc/self/cmdline";
    let fd=syscall(2,path,0,0,0,0,0);
    require(fd>=0,path);
    let capacity=131072;let bytes=alloc(capacity);let size=0;let n=1;
    while n>0 {
        require(size<capacity,"Command line too long");
        n=syscall(0,fd,bytes+size,capacity-size,0,0,0);
        require(n>=0,path);
        size=size+n;
    }
    syscall(3,fd,0,0,0,0,0);
    require(size && !load8(bytes+size-1),path);
    let args=alloc((size+2)*8);let count=0;let i=0;
    while i<size {
        count=count+1;store64(args+count*8,bytes+i);
        while load8(bytes+i) {i=i+1;}
        i=i+1;
    }
    store64(args,count);return args;
}

fn replay_flush() {
    if !replay_record_path || !replay_rec || replay_saved || !game_replay_recorded(replay_rec) {return 0;}
    let size=game_replay_size(replay_rec);
    if !write_file(replay_record_path,game_replay_bytes(replay_rec),size) {
        say("WizardWars: could not write replay file\n");
        return 0;
    }
    replay_saved=1;
    say("Saved replay (");write_number(game_replay_recorded(replay_rec));
    say(" ticks, ");write_number(size);say(" bytes) to ");
    say(replay_record_path);say("\n");
    return 1;
}

fn replay_load(path) {
    replay_buf=read_asset(path);
    require(replay_load_buffer(replay_buf,load64(replay_buf-8)),"Invalid or incompatible replay file");
    return 1;
}
