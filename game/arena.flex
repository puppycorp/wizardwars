import "terrain.flex";
import "../mods/rules.flex";

// X/Z are in [-49,49], Y in [0,6]. Keep a dense index of occupied
// cells for collision, rendering and fire. The fracture grid owns links.
global grid=0;
global solids=0;
global solid_cells=0;
global pieces=0;
global piece_count=0;
global dirty=0;
global revision=0;
global scenery_revision=0;
global occupied=0;
global route=0;
global queue=0;
global destination=0;
global last_cell=0;
global rubble=0;
global chunk_size=120;
global THROWN_BY=104;
global IMPACT_TIME=112;
global rubble_next=0;
global pulled_cell=0;
global pulled_chunk=0;
global sparks=0;
global next_spark=0;
fn spark(i) {return sparks+i*40;}
fn burst(x,y,z,color) {
    let p=spark(next_spark);next_spark=(next_spark+1)%32;
    store64(p,16);store64(p+8,x);store64(p+16,y);store64(p+24,z);store64(p+32,color);
}
fn cell(x,z) {return (z+50)*101+x+50;}
fn world_cell(x,z) {return ((z+50500)/1000)*101+(x+50500)/1000;}
fn cell_x(i) {return (i%101-50)*1000;}
fn cell_z(i) {return (i/101-50)*1000;}
fn site(x,y,z) {return fracture_at(grid,x+50,y,z+50);}
fn piece(i) {return load64(pieces+i*8);}
fn index_of(c) {return (c-grid-32)/8;}
fn cx(c) {return cell_x(index_of(c)%10201);}
fn cy(c) {return index_of(c)/10201*1000;}
fn cz(c) {return cell_z(index_of(c)%10201);}
fn chunk(i) {return rubble+i*chunk_size;}
fn arena_init() {
    grid=fracture_grid(101,7,101);
    terrain_init();
    let capacity=10201+4+2048;
    solids=game_solids(capacity);solid_cells=alloc(capacity*8);
    pieces=alloc(2048*8);occupied=alloc(10201);
    route=alloc(10201*8);queue=alloc(10201*8);
    rubble=alloc(128*chunk_size);sparks=alloc(32*40);
}
fn put_cell(x,y,z,k) {
    if game_abs(x)>49 || game_abs(z)>49 || y<0 || y>=7 || !k {return 0;}
    let c=site(x,y,z);
    if !load8(c) {
        if piece_count>=2048 {return 0;}
        store64(pieces+piece_count*8,c);piece_count=piece_count+1;
    }
    let loss=28;
    if k==ROCK {loss=45;}
    if k==ICE {loss=55;}
    if k==WATER {loss=255;}
    fracture_set(c,k,loss);
    dirty=1;
    return c;
}
fn building(x,z,axis) {
    let i= -3;
    while i<=3 {
        let a=x+i*(1-axis);let b=z+i*axis;
        if game_abs(i)>=2 {
            put_cell(a,0,b,ROCK);
            put_cell(a,1,b,WOOD);
            put_cell(a,2,b,WOOD);
        }
        put_cell(a,3,b,WOOD);
        if game_abs(i)==3 || i==0 {put_cell(a,4,b,ROCK);}
        i=i+1;
    }
}
// Open ground floor, eight supports, a connected wooden deck, battlements
// and three stone steps. Removing a post weakens the surrounding span.
fn watch_house(side) {
    let i= -3;
    while i<=3 {
        let j= -3;
        while j<=3 {
            let x=(18+i)*side;let z=(21+j)*side;
            let edge=game_abs(i)==3 || game_abs(j)==3;
            let post=edge && i%3==0 && j%3==0;
            if post {
                put_cell(x,0,z,ROCK);put_cell(x,1,z,WOOD);put_cell(x,2,z,WOOD);
            }
            put_cell(x,3,z,WOOD);
            if edge && game_abs(i+j)%2==0 && !(i==3 && j== -1) {put_cell(x,4,z,ROCK);}
            j=j+1;
        }
        i=i+1;
    }
    i=0;
    while i<3 {
        let h=0;
        while h<=i {
            put_cell((24-i)*side,h,20*side,ROCK);
            h=h+1;
        }
        i=i+1;
    }
}
fn fragments(c) {
    if dist2(cx(c)-game_x(self()),cz(c)-game_z(self()))<625000000 {sounds=sounds|64;}
    let i=0;
    while i<3 {
        // Never recycle a fragment that someone is holding.
        while load64(chunk(rubble_next)+96) || rubble_next+1==pulled_chunk {
            rubble_next=(rubble_next+1)%128;
        }
        let p=chunk(rubble_next);
        if i==0 && c==pulled_cell {pulled_chunk=rubble_next+1;}
        forget_object(rubble_next+1);
        rubble_next=(rubble_next+1)%128;
        bytes_fill(p,0,chunk_size);
        game_place(p,cx(c)+random(401)-200,cy(c)+220,cz(c)+random(401)-200);
        store64(p+24,130);store64(p+32,260);
        store64(p+40,random(90)+50);
        store64(p+56,load8(c));store64(p+64,390);
        store64(p+72,random(171)-85);store64(p+80,random(171)-85);
        store64(p+88,6);store64(p+96,0);
        i=i+1;
    }
}
fn affect_cell(c,amount,hot) {
    if !c || !load8(c+1) {return 0;}
    let k=load8(c);
    if k==WATER {return 0;}
    if hot && k==ICE {put_cell(cx(c)/1000,cy(c)/1000,cz(c)/1000,WATER);return 1;}
    if hot && k==WOOD && !load8(c+4) {store8(c+4,1);}
    if k==ROCK {amount=as_max(1,amount/3);}
    dirty=1;
    if fracture_damage(c,amount) {return 1;}
    return 0;
}
fn ignite(c) {
    if c && load8(c)==WOOD && !load8(c+4) {
        store8(c+4,1);scenery_revision=scenery_revision+1;
    }
}
fn burn(c) {
    let age=load8(c+4)+1;
    if age%20==0 {fire_hazard(c);}
    if age==55 {
        let x=cx(c)/1000;let z=cz(c)/1000;let y=cy(c)/1000;
        ignite(site(x-1,y,z));ignite(site(x+1,y,z));ignite(site(x,y+1,z));
        ignite(site(x,y,z-1));ignite(site(x,y,z+1));ignite(site(x,y-1,z));
    }
    store8(c+4,age);
    if age%10==0 {affect_cell(c,9,0);}
}
fn rebuild() {
    // All contacts, walking, camera occlusion and navigation share the
    // surviving geometry. A removed support cannot leave an invisible wall.
    fracture_solve(grid);
    destination=0;terrain_solids();
    game_solid(solids,-51000,0,-51000,-49500,30000,51000);
    game_solid(solids,49500,0,-51000,51000,30000,51000);
    game_solid(solids,-49500,0,-51000,49500,30000,-49500);
    game_solid(solids,-49500,0,49500,49500,30000,51000);
    let i=0;
    while i<10201 {
        store8(occupied+i,i%101==0 || i%101==100 || i<101 || i>=10100);
        i=i+1;
    }
    i=0;let n=0;
    while i<piece_count {
        let c=piece(i);let k=load8(c);
        if !load8(c+3) {
            if k && k!=WATER {fragments(c);}
            store64(c,0);
        }else {
            store64(pieces+n*8,c);n=n+1;
            if k!=WATER {
                let x=cx(c);let z=cz(c);let y=cy(c);
                if y<2000 {store8(occupied+world_cell(x,z),1);}
                store64(solid_cells+load64(solids)*8,c);
                let base=y;if !y {base=ground_y(x,z);}
                game_solid(solids,x-500,base,z-500,x+500,y+1000,z+500);
            }
        }
        i=i+1;
    }
    piece_count=n;dirty=0;revision=revision+1;scenery_revision=scenery_revision+1;
}
fn clear_spawn(x,z) {
    if (game_abs(game_abs(x)-11)<4 && game_abs(game_abs(z)-20)<4) || (game_abs(x)<=7 && game_abs(game_abs(z)-20)<4) {return 0;}
    if (game_abs(x)<=8 && game_abs(z)<=22) || game_abs(x)<=4 || game_abs(z)<=3 {return 0;}
    if game_abs(game_abs(x)-8)<5 && game_abs(z)<16 {return 0;}
    if game_abs(game_abs(x)-20)<6 && game_abs(z)<26 {return 0;}
    if game_abs(game_abs(x)-12)<5 && game_abs(game_abs(z)-10)<5 {return 0;}
    let i= -1;
    while i<=1 {
        let j= -1;
        while j<=1 {if load8(site(x+i,0,z+j)) {return 0;}j=j+1;}
        i=i+1;
    }
    return 1;
}
fn arena_generate(value) {
    seed=value;random_state=seed;terrain_reset();
    bytes_fill(grid+32,0,10201*7*8);piece_count=0;
    bytes_fill(rubble,0,128*chunk_size);rubble_next=0;
    bytes_fill(sparks,0,32*40);next_spark=0;
    // Rotate the layout by 180 degrees for equal duel approaches.
    let side= -1;
    while side<=1 {
        watch_house(side);
        building(side*8,-5*side,0);building(side*20,side*12,1);
        building(side*13,side*27,0);
        let x= -2;
        while x<=2 {
            let z= -2;
            while z<=2 {put_cell(side*12+x,0,side*10+z,WATER);z=z+1;}
            x=x+1;
        }
        put_cell(side*5,0,side*5,ROCK);
        put_cell(side*5,1,side*5,WOOD);
        put_cell(side*5,0,side*6,WOOD);
        side=side+2;
    }
    let i=0;
    while i<162 {
        let x=random(93)-46;let z=random(93)-46;
        if clear_spawn(x,z) && clear_spawn(-x,-z) {
            let k=ROCK;
            if random(3)==0 {k=WOOD;}
            put_cell(x,0,z,k);put_cell(-x,0,-z,k);
            if random(4)==0 {put_cell(x,1,z,k);put_cell(-x,1,-z,k);}
        }
        i=i+1;
    }
    rebuild();
}
fn drift(p) {
    let vx=load64(p+72);let vz=load64(p+80);
    if !game_grounded(p) || game_y(p)>ground_y(game_x(p),game_z(p)) || vx || vz || load64(p+88)<0 || load64(p+40) {
        let vy=as_clamp(load64(p+40)-load64(p+88),-190,190);
        let x=game_x(p);let y=game_y(p);let z=game_z(p);
        if game_sweep(p,solids,0,vx)!=vx {vx=0;}
        if game_sweep(p,solids,16,vz)!=vz {vz=0;}
        if game_sweep(p,solids,8,vy)!=vy {vy=0;}
        if load64(p+IMPACT_TIME) || vy< -105 {
            impact(p,x,y,z,game_x(p)-x,game_y(p)-y,game_z(p)-z);
        }
        countdown(p+IMPACT_TIME);
        if game_y(p)>11000 {store64(p+8,11000);vy=0;}
        store64(p+40,vy);
        let drag=98;if game_grounded(p) {drag=81;}
        store64(p+72,vx*drag/100);store64(p+80,vz*drag/100);
    }
}
fn move_debris() {
    let i=0;
    while i<128 {
        let p=chunk(i);
        if load64(p+64) && !load64(p+96) {
            countdown(p+64);
            drift(p);
        }
        i=i+1;
    }
}
fn world_materials() {
    let i=0;
    while i<piece_count {
        let c=piece(i);if load8(c+4) {burn(c);}
        i=i+1;
    }
    if dirty {rebuild();}
    move_debris();
}
// One reverse flood from the player's cell serves the whole wave. The
// target itself can be occupied when the player is standing on a block.
fn visit(i,parent,tail) {
    if load64(route+i*8) || load8(occupied+i) {return tail;}
    store64(route+i*8,parent);
    store64(queue+tail*8,i);
    return tail+1;
}
fn navigate(x,z) {
    let goal=world_cell(as_clamp(x,-49000,49000),as_clamp(z,-49000,49000));
    if goal==destination {return 0;}
    destination=goal;
    let i=0;
    while i<10201 {store64(route+i*8,0);i=i+1;}
    store64(route+goal*8,goal);
    store64(queue,goal);
    let head=0;let tail=1;
    while head<tail {
        let p=load64(queue+head*8);
        tail=visit(p-1,p,tail);
        tail=visit(p+1,p,tail);
        tail=visit(p-101,p,tail);
        tail=visit(p+101,p,tail);
        head=head+1;
    }
}

// Segment / box slab test. Return the first contact in millionths of
// the segment, or a sentinel beyond its end. Also used for line of sight.
fn contact(x,y,z,dx,dy,dz,b) {
    return contact_radius(x,y,z,dx,dy,dz,b,0);
}
fn contact_radius(x,y,z,dx,dy,dz,b,r) {
    let lo=0;let hi=1000000;let axis=0;
    while axis<24 {
        let p=x;let v=dx;
        if axis==8 {p=y;v=dy;}
        if axis==16 {p=z;v=dz;}
        let a=load64(b+axis)-p-r;
        let c=load64(b+24+axis)-p+r;
        if !v {
            if a>0 || c<0 {return 1000001;}
        }else {
            if v<0 {let tmp=c;c=a;a=tmp;}
            lo=as_max(lo,a*1000000/v);
            hi=as_min(hi,c*1000000/v);
            if lo>hi {return 1000001;}
        }
        axis=axis+8;
    }
    return lo;
}
fn scenery_hit(x,y,z,dx,dy,dz) {
    return scenery_radius(x,y,z,dx,dy,dz,0);
}
fn scenery_radius(x,y,z,dx,dy,dz,r) {
    let best=1000001;last_cell=0;
    let i=0;
    while i<load64(solids) {
        let b=solids+16+i*48;
        if x+as_min(dx,0)-r<=load64(b+24) && x+as_max(dx,0)+r>=load64(b) &&
           z+as_min(dz,0)-r<=load64(b+40) && z+as_max(dz,0)+r>=load64(b+16) {
            let t=contact_radius(x,y,z,dx,dy,dz,b,r);
            if t<best {best=t;last_cell=load64(solid_cells+i*8);}
        }
        i=i+1;
    }
    return best;
}
