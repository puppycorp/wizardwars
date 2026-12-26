import "items.flex";

// A private tether runs from the caster to one endpoint. A second cast
// can bind it to another endpoint and leave a spring in the world. The
// record holds two [x,y,z,grid index,object handle] tuples, a rest length,
// then the current personal endpoint. Store stable IDs for network play.
global tethers=0;
global cord_bytes=128;
global endpoint_tmp=0;
fn cord(p) {return tethers+seat(p)*cord_bytes;}
fn end_a(p) {return cord(p)+88;}
fn forget_object(id) {
    if !tethers {return 0;}
    let i=0;
    while i<humans {
        let p=actor(i);let a=cord(p);
        if load64(a+32)==id || load64(a+72)==id {store64(a+80,0);}
        if load64(end_a(p)+32)==id {store64(p+ROPE,0);}
        i=i+1;
    }
}

// Handles 1..128 are rubble, higher ones are loose parts, negatives are loot.
fn grab_owner(id) {
    if id>0 {return object_body(id)+96;}
    return pickup(-id-1)+72;
}
fn release_grab(p) {
    let id=load64(p+GRAB);
    if id && load64(grab_owner(id))==seat(p)+1 {store64(grab_owner(id),0);}
    store64(p+GRAB,0);
}
fn grab_mass(id) {
    if id<0 {return 1;}
    if loose_handle(id) {return loose_mass(object_body(id));}
    return material_mass(load64(chunk(id-1)+56));
}
fn prop_alive(id) {
    if loose_handle(id) {return loose_enabled && load64(object_body(id)+120)>0;}
    if id>0 {return load64(chunk(id-1)+64)>0;}
    return id<0 && load64(pickup(-id-1));
}
// Keep the pre-existing order for tied wand contacts in older recordings.
fn prop_count() {
    if loose_enabled {return 128+loot_max+loose_max;}
    return 128+loot_max;
}
fn free_prop(index) {
    let id=index+1;
    if index>=128 {
        id=127-index;
        if index>=128+loot_max {id=index+1-loot_max;}
    }
    if prop_alive(id) && !load64(grab_owner(id)) {return id;}
    return 0;
}
fn loose_visible(s,x,y,z) {
    let cell=last_cell;
    let clear=scenery_hit(x,y,z,game_x(s)-x,game_y(s)+load64(s+32)/2-y,game_z(s)-z)>=1000000;
    last_cell=cell;
    return clear;
}
fn sighted_object(p,limit) {
    let best=trace(p,limit);let chosen=0;
    let i= -loot_max;
    while i<=128 {
        let q=0;
        if i<0 && load64(pickup(-i-1)) {q=pickup(-i-1)+48;}
        if i>0 && load64(chunk(i-1)+64) {q=chunk(i-1);}
        if q && !load64(grab_owner(i)) {
            let x=load64(q)-game_x(p);let y=load64(q+8)+130-eye(p);let z=load64(q+16)-game_z(p);
            if i<0 {y=load64(q+16)+400-eye(p);z=load64(q+8)-game_z(p);}
            let d=(x*load64(p+AIM_X)+y*load64(p+AIM_Y)+z*load64(p+AIM_Z))/1000000;
            if d>0 && d<best && dist2(x,z)+y*y-d*d<750*750 {
                chosen=i;best=d;
            }
        }
        i=i+1;
    }
    if loose_enabled {
        // Prefer a precise aim within a cluster of shards. Keep the centre
        // of a piece behind a wall out of reach, even near a doorway.
        let score=0;let pick=0;i=0;
        while i<loose_max {
            let s=severed_piece(i);
            if load64(s+120) && !load64(s+96) {
                let x=game_x(s)-game_x(p);let z=game_z(s)-game_z(p);
                let y=game_y(s)+load64(s+32)/2-eye(p);
                let d=(x*load64(p+AIM_X)+y*load64(p+AIM_Y)+z*load64(p+AIM_Z))/1000000;
                let miss=dist2(x,z)+y*y-d*d;let r=load64(s+24)+495;
                if d>0 && d<best && miss<r*r {
                    let cost=miss+d*4;
                    if (!pick || cost<score) && loose_visible(s,game_x(p),eye(p),game_z(p)) {
                        pick=loose_first+i;score=cost;
                    }
                }
            }
            i=i+1;
        }
        if pick {return pick;}
    }
    return chosen;
}
fn object_body(id) {
    if loose_handle(id) {return severed_piece(id-loose_first);}
    if id>0 {return chunk(id-1);}
    return loot_body(-id-1);
}
fn refresh_end(a) {
    let cell_id=load64(a+24);let id=load64(a+32);
    if cell_id {
        let c=grid+32+(cell_id-1)*8;
        return load8(c+1) && load8(c)!=WATER;
    }
    if id {
        if !prop_alive(id) {return 0;}
        let q=object_body(id);
        game_vector(a,game_x(q),game_y(q)+load64(q+32)/2,game_z(q));
    }
    return 1;
}
fn aim_end(p,a) {
    let id=sighted_object(p,26000);
    store64(a+32,id);store64(a+24,0);
    if id {return refresh_end(a);}
    let d=trace(p,26000);
    if d>=26000 || d<700 {return 0;}
    if last_cell {store64(a+24,index_of(last_cell)+1);}
    game_vector(a,game_x(p)+load64(p+AIM_X)*d/1000000,eye(p)+load64(p+AIM_Y)*d/1000000,
        game_z(p)+load64(p+AIM_Z)*d/1000000);
    return 1;
}
fn push_object(id,x,y,z) {
    if !id || load64(grab_owner(id)) {return 0;}
    let q=object_body(id);let m=grab_mass(id);
    store64(q+72,as_clamp(load64(q+72)+x/m,-330,330));
    store64(q+40,as_clamp(load64(q+40)+y/m,-220,220));
    store64(q+80,as_clamp(load64(q+80)+z/m,-330,330));
}
fn join_ends(p) {
    let a=end_a(p);let b=endpoint_tmp;let c=cord(p);
    if !aim_end(p,b) {notice(p,"Aim at a second anchor");return 0;}
    if load64(a+32)==load64(b+32) {notice(p,"Choose a loose object");return 0;}
    let x=load64(a)-load64(b);let y=load64(a+8)-load64(b+8);let z=load64(a+16)-load64(b+16);
    let distance=render_root(dist2(x,z)+y*y);
    if distance<500 || distance>26000 || !spend(p,spell_cost(p,720)) {return 0;}
    bytes_copy(c,a,40);bytes_copy(c+40,b,40);store64(c+80,distance*2/3);
    store64(p+ROPE,0);notice(p,"Tether bound");return 1;
}
fn tension_tick() {
    let i=0;
    while i<humans {
        let a=cord(actor(i));let b=a+40;let rest=load64(a+80);
        if rest {
            if !refresh_end(a) || !refresh_end(b) {store64(a+80,0);}
            else {
                let x=load64(b)-load64(a);let y=load64(b+8)-load64(a+8);let z=load64(b+16)-load64(a+16);
                let d=as_max(1,render_root(dist2(x,z)+y*y));
                let force=as_clamp((d-rest)/16,0,85);
                push_object(load64(a+32),x*force/d,y*force/d,z*force/d);
                push_object(load64(b+32),-x*force/d,-y*force/d,-z*force/d);
            }
        }
        i=i+1;
    }
}
fn lasso(p,held,pressed) {
    let a=end_a(p);
    if (pressed&FIRE) && !load64(p+ROPE) {
        if !aim_end(p,a) || !spend(p,spell_cost(p,650)) {return 0;}
        let dx=load64(a)-game_x(p);let dy=load64(a+8)-eye(p);let dz=load64(a+16)-game_z(p);
        store64(p+LENGTH,render_root(dist2(dx,dz)+dy*dy));store64(p+ROPE,1);
    }
    if !load64(p+ROPE) {
        if pressed&THIRD && load64(cord(p)+80) {store64(cord(p)+80,0);notice(p,"Tether released");}
        return 0;
    }
    if !(held&FIRE) || !refresh_end(a) || !spend(p,spell_cost(p,6)) {store64(p+ROPE,0);return 0;}
    if pressed&THIRD && join_ends(p) {return 1;}
    bytes_copy(p+ANCHOR_X,a,24);
    let x=load64(a)-game_x(p);let y=load64(a+8)-eye(p);let z=load64(a+16)-game_z(p);
    let d=as_max(1,render_root(dist2(x,z)+y*y));
    let length=as_max(1000,load64(p+LENGTH)-130);
    if held&ALT {length=as_min(26000,length+220);}
    store64(p+LENGTH,length);
    let tension=as_clamp((d-length)/21,0,37);
    let id=load64(a+32);
    if id {
        push_object(id,-x*tension/d,-y*tension/d,-z*tension/d);
        tension=tension*grab_mass(id)/(grab_mass(id)+4);
    }
    store64(p+VX,load64(p+VX)+x*tension/d);
    store64(p+VZ,load64(p+VZ)+z*tension/d);
    store64(p+40,as_clamp(load64(p+40)+y*tension/d,-230,230));
    store64(p+CHANNEL,LASSO);
}
