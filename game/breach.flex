import "state.flex";

// A coarse site still carries load. Only struck sites own fine geometry.
// Shared across building, paving and stair damage. Each ten units buy
// at most one contact box. A flat face costs much less than a ragged cut.
global detail_budget=491520;
global detail_used=0;
global shapes=0;
global chisel=0;
global solid_work=0;
fn detail_cost(m) {
    if !m {return 0;}
    return as_max(fracture_triangles(m)+24,10*fracture_box_count(m,solid_work));
}
fn retire_shape(field,c) {
    let m=fracture_shape(field,c);
    if m {detail_used=detail_used-detail_cost(m);fracture_forget(field,c);}
}
// Charge only the change. If a pathological scene exhausts the shared
// budget, this last hit dislodges the rest of the struck piece. Existing
// holes elsewhere always keep their shape, support and collision.
fn fit_cut(field,c,previous) {
    let m=fracture_shape(field,c);
    detail_used=detail_used-previous;
    if !fracture_remaining(m) {fracture_forget(field,c);return 0;}
    let cost=detail_cost(m);
    let budget=detail_budget;
    if !indoor_arena() {budget=budget/2;}
    if detail_used+cost>budget {fracture_forget(field,c);return 0;}
    detail_used=detail_used+cost;return 1;
}
fn piece_base(c) {
    let k=load8(c);let y=cy(c);
    if k==DECK || k==BRIDGE {return y+1000-vault_deck_thickness;}
    if !y {return ground_y(cx(c),cz(c));}
    return y;
}
fn piece_top(c) {
    if load8(c)==ICE && ice_physics {return cy(c)+ice_cap(c);}
    if load8(c)==PIER && cy(c)==2000 {return vault_deck_y-vault_deck_thickness;}
    return cy(c)+1000;
}
// A route node represents the centre of a one-metre square. Check the
// standing footprint and headroom there, including the lip of a breach.
fn piece_blocks(c) {
    if load8(c)==ICE && ice_form(c)==pool_ice {return 0;}
    if !load8(c) || load8(c)==WATER {return 0;}
    let m=fracture_shape(shapes,c);if !m {return 1;}
    let high=8;if (cy(c)%4000)==1000 {high=6;}
    let j=0;
    while j<high {
        let k=1;
        while k<7 {if load8(m+j*8+k)&126 {return 1;}k=k+1;}
        j=j+1;
    }
    return 0;
}
fn piece_floor(c) {
    if !load8(c) || load8(c)==WATER {return 0;}
    let m=fracture_shape(shapes,c);if !m {return 1;}
    return ((load8(m+59)|load8(m+60))&24)!=0;
}

fn eject_chip(c,n,salt) {
    if n<9 {return 0;}
    let p=fracture_origin(chisel);
    let i=0;
    while i<1+n/160 {
        let h=fracture_hash(salt+index_of(c)*113+i*191);
        let r=32+h%47+as_min(n/8,56);
        spawn_fragment(game_x(p),game_y(p)-r,game_z(p),load8(c),r,
            (h/113)%183-91,38+h%93,(h/523)%183-91);
        i=i+1;
    }
    if range2(self(),p)<625000000 {sounds=sounds|1048576;}
}
fn cut_piece(c,hot,salt,spray) {
    let x=cx(c);let z=cz(c);let k=load8(c);
    let previous=detail_cost(fracture_shape(shapes,c));
    let n=fracture_cut(shapes,c,chisel,x-500,piece_base(c),z-500,x+500,piece_top(c),z+500);
    if n<=0 {return n;}
    dirty=1;
    n=n+fracture_prune(shapes,c,solid_work);
    let left=fracture_remaining(fracture_shape(shapes,c));
    // Transfer less load as the cross-section shrinks. Torn ends and
    // severed posts break free, feeding the normal collapse solver.
    if !fit_cut(shapes,c,previous) || left<44 || (k==PIER && left<192) {
        strike_cell(c,126,hot,x-game_x(chisel),z-game_z(chisel));
        fracture_damage(c,100);
    }else {
        let hp=load8(c+1);
        store8(c+1,as_max(1,hp*left/(left+n)));
        if hot && k==WOOD {ignite(c);}
        if spray {eject_chip(c,n,salt);}
    }
    return n;
}
fn blast_pieces(x,y,z,r,hot,vx,vy,vz,power) {
    let source=0;
    if hot && fire_physics {room_begin();source=room_source(x,y,z);}
    let salt=fracture_hash(seed+tick*293+x*371+y*187+z*131);
    if vault_supports && pillar_blast(x,y,z,r,power) {
        power=0;vx=0;vy=0;vz=0;
    }
    if vault_upstairs {stair_blast(x,y,z,r,power,salt);}
    let speed=render_root(dist2(vx,vz)+vy*vy);
    let i=0;
    while i<piece_count {
        let c=piece(i);let k=load8(c);
        let dx=cx(c)-x;let dz=cz(c)-z;
        let dy=(piece_base(c)+piece_top(c))/2-y;
        let d2=dist2(dx,dz)+dy*dy;
        if k!=WATER && load8(c+1) && d2<(r+1000)*(r+1000) && !pillar_at(c) {
            let heat=hot;
            if hot && (k==ICE || k==WOOD) {
                if fire_physics {heat=room_exposed(source,c);}
                if heat && d2<r*r {affect_cell(c,0,1);}
            }
            if load8(c) && load8(c)!=WATER {
                // Heat fans out from the projectile. A direct hit also
                // drives a tapered channel along the incoming trajectory.
                let front=r*53/100;let back=front;let length=0;
                if power>=0 {
                    front=462+power*25;back=351+power*25;
                    if speed {length=1120+power*7;}
                    if k==DECK || k==BRIDGE {front=710+power*22;back=615+power*22;}
                    if k==WOOD || k==PIER {front=655+power*22;back=525+power*22;}
                }
                if k==ROCK {front=front*7/10;back=back*5/10;length=length/3;}
                if ice_physics && frost_level(c) {
                    front=brittle_cut(c,front);back=brittle_cut(c,back);
                }
                let d=as_max(1,speed);
                fracture_stroke(chisel,x,y,z,x+vx*length/d,y+vy*length/d,z+vz*length/d,front,back,40,salt);
                cut_piece(c,heat,salt,1);
            }
        }
        i=i+1;
    }
}
// Blades, bolts and high-speed debris nick the surface at contact. Keep
// their original ability to shear weakened material and melt ice.
fn strike_point(c,x,y,z,amount,hot,vx,vy,vz,blade) {
    let support=pillar_at(c);
    if support {
        if amount>0 {pillar_hit(support,x,y,z,as_clamp(amount/4,2,18));}
        return 0;
    }
    if detail_enabled && amount>0 && load8(c+1) && load8(c)!=WATER && !(hot && load8(c)==ICE) {
        let speed=as_max(1,render_root(dist2(vx,vz)+vy*vy));
        let r=as_clamp(90+amount*2,120,360);let depth=r;
        // A blade makes a narrow cut along its sweep. The blade contact
        // already emits the chips, with velocities from the weapon.
        if blade {r=as_clamp(72+amount/2,82,151);depth=r*3;}
        if load8(c)==ROCK {r=r*3/4;depth=depth*3/4;}
        if ice_physics && frost_level(c) {r=brittle_cut(c,r);depth=brittle_cut(c,depth);}
        let salt=fracture_hash(tick*293+index_of(c)*487+seed);
        fracture_stroke(chisel,x,y,z,x+vx*depth/speed,y+vy*depth/speed,z+vz*depth/speed,r,r/2,36,salt);
        cut_piece(c,hot,salt,!blade);
        if !load8(c+1) {return 1;}
    }
    return strike_cell(c,amount,hot,vx,vz);
}
