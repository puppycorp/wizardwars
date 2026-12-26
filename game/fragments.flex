// The same swept bodies support collapsing structures, excavated paving,
// gravity throws and loose inventory. Material zero is an inventory item.
global fragment_life=390;
global dust_origin=0;
fn spawn_fragment(x,y,z,k,r,vx,vy,vz) {
    // At most one held piece per wizard, plus the one being pulled out.
    while load64(chunk(rubble_next)+96) || rubble_next+1==pulled_chunk {
        rubble_next=(rubble_next+1)%128;
    }
    let id=rubble_next+1;let p=chunk(rubble_next);
    let origin=dust_origin+rubble_next*32;
    game_vector(origin,x,y,z);store64(origin+24,tick);
    forget_object(id);rubble_next=id%128;
    bytes_fill(p,0,chunk_size);
    game_place(p,x,y,z);store64(p+24,r);store64(p+32,2*r);
    store64(p+40,vy);store64(p+56,k);store64(p+64,fragment_life);
    store64(p+72,vx);store64(p+80,vz);store64(p+88,6);
    store64(p+IMPACT_TIME,86);
    return id;
}
fn eject_paving(x,z,sources,n,power,salt) {
    // Sample all sides of the actual hole, including off-centre tears.
    // Repeated shots into bedrock cannot generate unlimited missiles.
    let count=as_min(n,3+power/4);let i=0;
    while i<count {
        let h=fracture_hash(salt+i*99991);
        let sample=(i*n+h%n)/count;
        let source=sources+sample*32;
        let v=load64(source);
        let px=cell_x(v/8)+(h%427)-213;
        let pz=cell_z(v/8)+(h/991%427)-213;
        let py= -(v%8)*ledge;
        if load64(source+8) && ground_y(px,pz)>=py {
            px=load64(source+16);pz=load64(source+24);
            py=as_max(py,ground_y(px,pz));
        }
        let a=angle_toward(px-x,pz-z)+h%32001-16000;
        let r=54+power/2+(h/19)%(31+power*3/2);
        let speed=58+power+(h/71)%(43+power*2);
        let lift=64+power/2+(h/311)%(60+power/2);
        spawn_fragment(px,py+14,pz,ROCK,r,
            render__sin(a)*speed/1000000,lift,render__cos(a)*speed/1000000);
        i=i+1;
    }
    if sfx_enabled {sfx_material(ROCK,x,ground_y(x,z)+80,z,525,805,2);}
    else if dist2(x-game_x(self()),z-game_z(self()))<625000000 {sounds=sounds|1048576;}
}
// Two scratch bytes on each damaged block hold the direction of the
// strongest blow until the fracture solver decides which supports failed.
fn strike_cell(c,amount,hot,vx,vz) {
    if !c || !load8(c+1) || load8(c)==WATER {return 0;}
    let push=as_min(126,amount);
    let d=as_max(1,render_root(dist2(vx,vz)));
    if push*push>dist2(load8(c+5)-128,load8(c+6)-128) || !load8(c+5) {
        store8(c+5,128+vx*push/d);store8(c+6,128+vz*push/d);
    }
    return affect_cell(c,amount,hot);
}
fn fragments(c) {
    if sfx_enabled {sfx_material(load8(c),cx(c),cy(c),cz(c),495,815,1);}
    else if dist2(cx(c)-game_x(self()),cz(c)-game_z(self()))<625000000 {
        sounds=sounds|64;
        if load8(c)==PIER || load8(c)==BRIDGE {sounds=sounds|(1<<31);}
        else {sounds=sounds|1048576;}
    }
    let vx=0;let vz=0;
    if load8(c+5) {vx=(load8(c+5)-128)*2;vz=(load8(c+6)-128)*2;}
    let i=0;
    while i<3 {
        let h=fracture_hash(seed+index_of(c)*113+tick*23+i*5381);
        let r=108+(h%123);let lift=45+(h/127)%127;
        if load8(c)==WOOD {r=r*4/5;lift=lift+32;}
        let y=cy(c)+165;
        if load8(c)==BRIDGE || load8(c)==DECK {y=vault_deck_y-366;}
        let id=spawn_fragment(cx(c)+h%461-230,y,cz(c)+(h/71)%461-230,
            load8(c),r,vx+(h/109)%221-110,lift,vz+(h/631)%221-110);
        if i==0 && c==pulled_cell {pulled_chunk=id;}
        i=i+1;
    }
}
// The controller has already stopped the body at the nearest face. Sample
// just beyond it so a fast stone can splinter a second wall without tunnelling.
fn chip_wall(p,vx,vz) {
    let mass=material_mass(load64(p+56));
    let momentum=mass*render_root(dist2(vx,vz));
    if momentum<740 {return 0;}
    let r=load64(p+24)+3;
    let x=game_x(p)+r*vx/as_max(1,game_abs(vx));
    let z=game_z(p)+r*vz/as_max(1,game_abs(vz));
    let y=game_y(p)+load64(p+32)/2;
    if y<0 {return 0;}
    let c=site((x+50500)/1000-50,y/1000,(z+50500)/1000-50);
    if c && load8(c+1) && load8(c)!=WATER {
        strike_point(c,x,y,z,as_min(110,momentum/16),0,vx,0,vz,0);
        burst(x,y,z,0xffd294);
    }
}
fn drift(p) {
    let vx=load64(p+72);let vz=load64(p+80);
    if game_grounded(p) && game_y(p)<=ground_y(game_x(p),game_z(p)) && !vx && !vz &&
        load64(p+88)>=0 && !load64(p+40) {return 0;}
    let vy=as_clamp(load64(p+40)-load64(p+88),-190,210);
    let x=game_x(p);let y=game_y(p);let z=game_z(p);
    let shard=load64(p+56);let nearby=travel_region(p,vx,vz);
    if game_sweep(p,nearby,0,vx)!=vx {
        if shard {chip_wall(p,vx,0);vx= -vx/3;}else {vx=0;}
    }
    if game_sweep(p,nearby,16,vz)!=vz {
        if shard {chip_wall(p,0,vz);vz= -vz/3;}else {vz=0;}
    }
    if game_sweep(p,nearby,8,vy)!=vy {
        if shard && vy< -66 {
            if vy< -115 {
                if sfx_enabled {sfx_material(shard,x,y,z,-vy,1220,0);}
                else if range2(p,self())<144000000 {sounds=sounds|2097152;}
            }
            vy= -vy*2/5;
        }else {vy=0;}
    }
    if load64(p+IMPACT_TIME) || vy< -105 {
        // Share the actual rebound velocity with the shield before drag.
        let rx= -vx/3;let ry=as_max(38,vy/4);let rz= -vz/3;
        if impact(p,x,y,z,rx,ry,rz) {
            vx=rx;vy=ry;vz=rz;
        }
    }
    countdown(p+IMPACT_TIME);
    if game_y(p)>11000 {store64(p+8,11000);vy=0;}
    store64(p+40,vy);
    let drag=98;if game_grounded(p) {drag=81;}
    store64(p+72,vx*drag/100);store64(p+80,vz*drag/100);
}
