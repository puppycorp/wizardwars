import "state.flex";

// Two timber members carry the bridge. Each of the four corner halls
// rests on a stone column. Keep one reserve for the entire shaft so an
// explosion straddling a joint counts once, regardless of its diameter.
global vault_pillars=0;
global ministry_pillars=0;
global pillars=0;
global pillar_index=0;
global collapsing=0;
global pillar_count=6;
global pillar_max=16;
global slabs=0;
global slab_count=0;
global slab_limit=768;
global loose_tiles=0;
global loose_count=0;
global braced=0;
global landing_tick= -100;
global landing_x=0;
global landing_z=0;
fn pillar(i) {return load64(pillars+i*8);}
fn pillars_init() {
    vault_pillars=alloc(6*8);
    ministry_pillars=alloc(pillar_max*8);
    pillars=vault_pillars;pillar_count=6;
    pillar_index=alloc(10201*8);
    slabs=alloc(slab_limit*chunk_size);
    loose_tiles=alloc(8192*8);braced=alloc(pillar_max*4*16);
    let i=0;
    while i<6 {
        let hp=150;let grace=36;
        if i<2 {hp=100;grace=27;}
        store64(vault_pillars+i*8,fracture_member(4,hp,grace));
        i=i+1;
    }
    i=0;
    while i<pillar_max {
        let hp=150;let grace=36;
        if i<4 {hp=100;grace=27;}
        store64(ministry_pillars+i*8,fracture_member(4,hp,grace));
        i=i+1;
    }
}
fn pillar_bind(i,x,z,levels) {
    let m=pillar(i);fracture_rearm(m);let j=0;
    store64(pillar_index+cell(x,z)*8,m);
    while j<levels {
        require(fracture_attach(m,site(x,j,z)),"Pillar missing a course");
        j=j+1;
    }
}
fn vault_bind_pillars() {
    pillars=vault_pillars;pillar_count=6;
    bytes_fill(pillar_index,0,10201*8);collapsing=0;slab_count=0;loose_count=0;landing_tick= -100;
    pillar_bind(0,3,1,3);pillar_bind(1,-3,-1,3);
    pillar_bind(2,13,11,4);pillar_bind(3,-13,11,4);
    pillar_bind(4,13,-11,4);pillar_bind(5,-13,-11,4);
}
fn pillar_at(c) {
    if !vault_supports || !c {return 0;}
    let i=index_of(c);let m=load64(pillar_index+(i%10201)*8);
    if m && fracture_deadline(m)!= -2 && fracture_member_site(m,i/10201)==c {return m;}
    return 0;
}
fn pillar_tick() {
    let i=0;
    while i<pillar_count {
        let m=pillar(i);
        if fracture_release(m,tick) {
            collapsing=1;dirty=1;
            let foot=fracture_member_site(m,0);
            if sfx_enabled {sfx_material(load8(foot),cx(foot),cy(foot),cz(foot),900,630,4);}
            else if dist2(cx(foot)-game_x(self()),cz(foot)-game_z(self()))<25000*25000 {
                sounds=sounds|(1<<31);
            }
        }
        i=i+1;
    }
}
// Predict the affected tiles with the same solver that will actually
// drop them. Restore the members before rebuilding the real contacts.
fn pillar_forecast() {
    let i=0;let n=0;loose_count=0;
    while i<pillar_count {
        let m=pillar(i);
        if fracture_deadline(m)>=0 {
            let j=0;let c=fracture_member_site(m,j);
            while c {
                store64(braced+n*16,c);store64(braced+n*16+8,load64(c));
                store8(c+1,0);n=n+1;
                j=j+1;c=fracture_member_site(m,j);
            }
        }
        i=i+1;
    }
    if !n {return 0;}
    fracture_solve_shapes(shapes);
    i=0;
    while i<piece_count {
        let c=piece(i);
        if cy(c)==3000 && !load8(c+3) && (load8(c)==DECK || load8(c)==BRIDGE || pillar_at(c)) {
            store64(loose_tiles+loose_count*8,c);loose_count=loose_count+1;
        }
        i=i+1;
    }
    while n {
        n=n-1;store64(load64(braced+n*16),load64(braced+n*16+8));
    }
    return loose_count;
}
fn floor_danger(p) {
    if !vault_supports {return 0;}
    let i=0;let r=500+load64(p+24);
    while i<loose_count {
        let c=load64(loose_tiles+i*8);
        if load8(c) && game_abs(cx(c)-game_x(p))<r && game_abs(cz(c)-game_z(p))<r {return 1;}
        i=i+1;
    }
    return 0;
}
fn pillar_hit(m,x,y,z,amount) {
    if !fracture_weaken(m,amount,tick) {return 0;}
    let foot=fracture_member_site(m,0);
    let u=cx(foot);let w=cz(foot);let timber=load8(foot)==PIER;
    let hp=fracture_reserve_left(m);let limit=150;
    if timber {limit=100;}
    let wear=(limit-hp)*100/limit;
    // Chisel the nearest exterior face. Keep the central spine solid
    // until the bindings snap, even if both sides take a direct hit.
    let side=game_abs(x-u)>game_abs(z-w);
    let a=as_clamp(x,u-453,u+453);let b=as_clamp(z,w-453,w+453);
    if side {a=u+545;if x<u {a=u-545;}}
    else {b=w+545;if z<w {b=w-545;}}
    let radius=169+wear*5/2;
    let salt=fracture_hash(seed+tick*293+index_of(foot)*131);
    fracture_stroke(chisel,a,y,b,a,y,b,radius,radius,26,salt);
    let j=0;let c=foot;
    while c {
        // Leave the load path and existing scars untouched at capacity.
        if detail_used+5200<=detail_budget {
            let previous=detail_cost(fracture_shape(shapes,c));
            let n=fracture_cut(shapes,c,chisel,u-500,piece_base(c),w-500,u+500,piece_top(c),w+500);
            if n>0 {fit_cut(shapes,c,previous);eject_chip(c,n,salt);}
        }
        j=j+1;c=fracture_member_site(m,j);
    }
    dirty=1;
    if sfx_enabled {
        sfx_material(load8(foot),a,y,b,570+wear*3,970-wear*3,3);
        if !hp {sfx_emit(SFX_COLLAPSE,u,y,w,870,795,5,-1);}
    }else if dist2(u-game_x(self()),w-game_z(self()))<25000*25000 {
        if !hp {sounds=sounds|(1<<32);}else {sounds=sounds|(1<<31);}
    }
    return 1;
}
// Damage by distance to the entire member. A direct hit spends most
// of the blast in the pillar instead of boring straight into its deck.
fn pillar_blast(x,y,z,r,power) {
    let i=0;let direct=0;
    while i<pillar_count {
        let m=pillar(i);let c=fracture_member_site(m,0);
        if fracture_deadline(m)!= -2 {
            let u=cx(c);let w=cz(c);let cap=vault_deck_y;
            if load8(c)==PIER {cap=cap-vault_deck_thickness;}
            let dx=as_max(0,game_abs(u-x)-500);let dz=as_max(0,game_abs(w-z)-500);
            let dy=as_max(0,as_max(-y,y-cap));
            let d=render_root(dist2(dx,dz)+dy*dy);
            let contact=260;let strength=as_clamp(r/120,6,40);
            if power>=0 {contact=fire_size(power)+80;strength=25+power*5/12;}
            let reach=as_max(contact+1,r*2/3);
            if d<reach {
                if d<=contact {direct=1;}
                else {strength=strength*(reach-d)/(2*(reach-contact));}
                pillar_hit(m,x,as_clamp(y,90,cap-90),z,strength);
            }
        }
        i=i+1;
    }
    return direct;
}
fn mix_pillars(h) {
    let i=0;
    while i<pillar_count {
        let m=pillar(i);
        h=mix_word(h,fracture_reserve_left(m));h=mix_word(h,fracture_deadline(m));
        i=i+1;
    }
    return mix_record(mix_word(h,slab_count),slabs,slab_count*chunk_size);
}

// Keep large sections out of the round-robin chip pool until landing.
// Each falling piece uses the original footprint, height and material.
// Its former site index seeds the tumble independently of camera order.
fn slab(i) {return slabs+i*chunk_size;}
fn drop_slab(c) {
    if !collapsing || !load8(c+1) || cy(c)<3000 || slab_count>=slab_limit ||
        fracture_shape(shapes,c) {return 0;}
    let b=slab(slab_count);slab_count=slab_count+1;
    bytes_fill(b,0,chunk_size);
    let h=fracture_hash(index_of(c)*3517+tick+seed);
    let y=piece_base(c);game_place(b,cx(c),y,cz(c));
    store64(b+24,469);store64(b+32,piece_top(c)-y);
    store64(b+40,-(h%26));store64(b+56,load8(c));
    store64(b+72,(h/71)%29-14);store64(b+80,(h/1051)%29-14);
    store64(b+88,index_of(c));return 1;
}
fn shatter_slab(b) {
    let x=game_x(b);let z=game_z(b);let y=game_y(b);
    if sfx_enabled {sfx_emit(SFX_COLLAPSE,x,y,z,1230,1000,5,-1);}
    if tick-landing_tick>20 && dist2(x-game_x(self()),z-game_z(self()))<25000*25000 {
        landing_x=x;landing_z=z;landing_tick=tick;sfx_fallback(1<<33);
    }
    let i=0;
    while i<2 {
        let h=fracture_hash(load64(b+88)*811+seed+tick*293+i*607);
        let r=86+h%132;
        spawn_fragment(x+h/353%427-213,y+19,z+h/3739%427-213,load64(b+56),r,
            h/11%239-119,39+h/29%91,h/71%239-119);
        i=i+1;
    }
}
fn falling_slabs() {
    let i=0;
    while i<slab_count {
        let b=slab(i);let x=game_x(b);let y=game_y(b);let z=game_z(b);
        let vx=load64(b+72);let vz=load64(b+80);let vy=as_max(-240,load64(b+40)-6);
        let nearby=travel_region(b,vx,vz);
        game_sweep(b,nearby,0,vx);game_sweep(b,nearby,16,vz);
        let stopped=game_sweep(b,nearby,8,vy)!=vy;
        store64(b+40,vy);store64(b+64,load64(b+64)+1);
        // Sweep overhead blows against actors and shields before landing.
        // The common debris grace period covers the whole shower.
        if impact(b,x,y,z,0,0,0) || stopped {
            shatter_slab(b);slab_count=slab_count-1;
            if i<slab_count {bytes_copy(b,slab(slab_count),chunk_size);}
        }else {i=i+1;}
    }
}
