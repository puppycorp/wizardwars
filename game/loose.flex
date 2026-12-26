// Positive handles 1..128 point into rubble. The next range holds
// detached parts and ice. No client ever sends a handle or a velocity.
global loose_first=129;
global ice_next=0;
fn loose_handle(id) {return id>=loose_first && id<loose_first+loose_max;}
fn loose_body(s) {return s>=severed && s<severed+loose_max*severed_bytes;}
fn loose_mass(s) {
    let part=load64(s+64)&255;
    if load64(s+56)==WIZARD && part>3 {
        if load64(s+24)<105 {return 1;}
        return 2;
    }
    if part==1 {return 4;}
    if part<=3 {return 2+((load64(s+S_PROFILE)&2047)<1000);}
    return 1;
}
fn forget_loose(s) {
    let i=(s-severed)/severed_bytes;
    if loose_enabled && !impact_extra {forget_object(i+loose_first);}
    if i>=severed_max && impacts {
        let c=reaction(actor(load64(s+S_SEAT)));let part=load64(s+64);
        if impact_piece(c,part)==s {store64(c+KO_PIECES,load64(c+KO_PIECES)&((1<<part)^ -1));}
    }
    store64(s+120,0);
}
fn allocate_loose(q,wizard) {
    let start=0;let count=severed_max;let i=severed_next;
    if wizard {start=severed_max;count=loose_max-start;i=ice_next;}
    // Both rings are larger than the maximum number of simultaneous grabs.
    while load64(severed_piece(i)+96) {i=start+(i+1-start)%count;}
    if wizard {ice_next=start+(i+1-start)%count;}
    else {severed_next=(i+1)%count;}
    let s=severed_piece(i);
    if load64(s+120) {forget_loose(s);}
    bytes_fill(s,0,severed_bytes);
    store64(s+S_SEAT,seat(q));store64(s+S_BORN,impact_stamp());
    store64(s+S_OWNER,actor_address(seat(q)));
    return s;
}

// A released piece can always finish a flight, even if it was caught
// during the last moments of its lifetime. Don't restart wound effects.
fn grip_loose(s) {
    piece_previous(s);
    // The grip supplies lift. Only an explicit reverse-gravity cast
    // should leave a piece floating when its caster lets go.
    store64(s+88,6);
    store64(s+120,as_max(120,load64(s+120)));
    store64(s+THROWN_BY,-1);store64(s+IMPACT_TIME,0);
    sfx_emit(SFX_SURGE,game_x(s),game_y(s)+load64(s+32)/2,game_z(s),500,1380,3,-1);
}
fn hover_loose(s,p) {
    piece_previous(s);
    let spin=load64(s+S_SPIN)*7/8;store64(s+S_SPIN,spin);
    let yaw=load64(s+S_YAW);
    if (load64(s+64)&255)==1 {
        // Let the catch right itself and turn to face the throw.
        yaw=yaw+angle_delta(load64(p+YAW),yaw)/6;
        store64(s+S_PITCH,angle_delta(load64(s+S_PITCH),0)*5/6);
        store64(s+S_ROLL,angle_delta(load64(s+S_ROLL),0)*5/6);
    }else {yaw=yaw+spin/2+1300;}
    store64(s+S_YAW,(yaw+360000)%360000);
}
fn fling_body(body,p) {
    store64(body+88,6);store64(body+THROWN_BY,actor_address(seat(p)));store64(body+IMPACT_TIME,40);
    if loose_body(body) {
        let spin=as_clamp(render_root(dist2(load64(body+72),load64(body+80)))*31,2600,12500);
        if load64(body+72)<0 {spin= -spin;}
        store64(body+S_SPIN,spin);
        sfx_emit(SFX_AIR,game_x(body),game_y(body),game_z(body),750,1070,3,seat(p));
    }
}

// Small swept spheres keep two flying pieces from passing through one
// another. Solve in slot order and transfer normal momentum only. A
// gripped body follows its caster and never transfers hit credit.
fn bump_loose(a,b) {
    let r=load64(a+24)+load64(b+24);
    let x=game_x(a)-game_x(b);let z=game_z(a)-game_z(b);
    if game_abs(x)>r+920 || game_abs(z)>r+920 {return 0;}
    let y=game_y(a)+load64(a+32)/2-game_y(b)-load64(b+32)/2;
    if game_abs(y)>r+920 {return 0;}
    let u=game_x(a+S_PREV)-game_x(b+S_PREV);
    let v=game_y(a+S_PREV)-game_y(b+S_PREV);
    let w=game_z(a+S_PREV)-game_z(b+S_PREV);
    let dx=x-u;let dy=y-v;let dz=z-w;
    let speed2=dist2(dx,dz)+dy*dy;
    if speed2<9 {return 0;}
    let t=as_clamp(-(u*dx+v*dy+w*dz)*1000/speed2,0,1000);
    let near=v+dy*t/1000;
    let d2=dist2(u+dx*t/1000,w+dz*t/1000)+near*near;
    if d2>=r*r {return 0;}
    // Use the entry normal, not the normal after crossing the centre.
    t=as_max(0,t-render_root((r*r-d2)*1000000/speed2));
    x=u+dx*t/1000;y=v+dy*t/1000;z=w+dz*t/1000;
    let norm=dist2(x,z)+y*y;
    if !norm {return 0;}
    let inward=x*(load64(b+72)-load64(a+72))+y*(load64(b+40)-load64(a+40))+z*(load64(b+80)-load64(a+80));
    if inward<=0 {return 0;}
    let ma=loose_mass(a);let mb=loose_mass(b);
    if load64(a+96) {mb=0;}
    if load64(b+96) {ma=0;}
    if !(ma+mb) {return 0;}
    // Keep both centres on the entry side. Velocities alone would reverse
    // a pair that crossed this tick back into a second artificial contact.
    let length=render_root(norm);
    let gap=r+2-(x*(game_x(a)-game_x(b))+y*(game_y(a)+load64(a+32)/2-game_y(b)-load64(b+32)/2)+
        z*(game_z(a)-game_z(b)))/length;
    if gap>0 {
        separate_loose(a,x,y,z,gap*mb,length*(ma+mb));
        separate_loose(b,x,y,z,-gap*ma,length*(ma+mb));
    }
    let denom=norm*(ma+mb)*10;
    kick_loose(a,x,y,z,inward*14*mb,denom);
    kick_loose(b,x,y,z,-inward*14*ma,denom);
}
fn separate_loose(s,x,y,z,offset,denom) {
    if !offset {return 0;}
    let dx=x*offset/denom;let dz=z*offset/denom;
    let nearby=travel_region(s,dx,dz);
    game_sweep(s,nearby,0,dx);
    game_sweep(s,nearby,16,dz);
    game_sweep(s,nearby,8,y*offset/denom);
}
fn kick_loose(s,x,y,z,impulse,denom) {
    if !impulse {return 0;}
    store64(s+72,as_clamp(load64(s+72)+x*impulse/denom,-440,440));
    store64(s+40,as_clamp(load64(s+40)+y*impulse/denom,-270,270));
    store64(s+80,as_clamp(load64(s+80)+z*impulse/denom,-440,440));
}
fn loose_contacts() {
    let i=0;
    while i<loose_max {
        let a=severed_piece(i);
        if load64(a+120) {
            let j=i+1;
            while j<loose_max {
                let b=severed_piece(j);
                if load64(b+120) {bump_loose(a,b);}
                j=j+1;
            }
        }
        i=i+1;
    }
}
