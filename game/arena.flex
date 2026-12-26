import "terrain.flex";
import "../flexscript/libs/game/spatial.flex";
import "vault.flex";
import "ministry.flex";
import "fragments.flex";
import "breach.flex";
import "pillars.flex";
import "air.flex";
import "thermal.flex";
import "../mods/rules.flex";

// X/Z are in [-49,49], Y in [0,6]. Keep a dense index of occupied
// cells for collision, rendering and fire. The fracture grid owns links.
global grid=0;
global solids=0;
global regions=0;
global solid_cells=0;
global pieces=0;
global piece_count=0;
global dirty=0;
global revision=0;
global scenery_revision=0;
global occupied=0;
global route=0;
global route_cells=10201;
global stair_levels=0;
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
global spark_bytes=72;
fn spark(i) {return sparks+i*spark_bytes;}
fn burst(x,y,z,color) {
    if contact_marks {store64(contact_marks+next_spark*32,0);}
    let p=spark(next_spark);next_spark=(next_spark+1)%32;
    store64(p,16);store64(p+8,x);store64(p+16,y);store64(p+24,z);store64(p+32,color);
    return p;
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
    timber_heat=alloc(10201*7);
    terrain_init();stair_init();pillars_init();
    shapes=fracture_shapes(grid,8192);
    chisel=fracture_brush();solid_work=alloc(64);
    let capacity=as_min(65536,10201+5+96*vault_steps+8192+detail_budget/10);
    solids=game_solids(capacity);solid_cells=alloc(capacity*8);
    regions=game_spatial(solids,50,2048,512);
    pieces=alloc(8192*8);occupied=alloc(2*10201);
    stair_levels=alloc(10201);
    route=alloc(2*10201*8);queue=alloc(2*10201*8);
    rubble=alloc(128*chunk_size);dust_origin=alloc(128*32);sparks=alloc(32*spark_bytes);
}
fn inside_vault(x,y,z) {
    if vault_upstairs && y*1000<vault_tread(x*1000,z*1000,499) {return 0;}
    if arena_id==MINISTRY && !ministry_inside(x,z) {return 0;}
    return game_abs(x)*1000<vault_bound && game_abs(z)*1000<vault_depth && y*1000<vault_height;
}
fn put_cell(x,y,z,k) {
    if game_abs(x)>49 || game_abs(z)>49 || y<0 || y>=7 || !k {return 0;}
    if indoor_arena() && !inside_vault(x,y,z) {return 0;}
    let c=site(x,y,z);
    if !load8(c) {
        if piece_count>=8192 {return 0;}
        store64(pieces+piece_count*8,c);piece_count=piece_count+1;
    }
    let loss=28;
    if k==ROCK {loss=45;}
    if k==BRICK {loss=14;}
    if k==DECK {loss=11;}
    if k==BRIDGE {loss=17;}
    if k==PIER {loss=100;}
    if k==ICE {loss=55;}
    if k==WATER {loss=255;}
    retire_shape(shapes,c);
    forget_surface(c);
    store8(timber_heat+index_of(c),0);
    fracture_set(c,k,loss);
    if k==BRICK {store8(c+1,80);}
    if k==DECK || k==BRIDGE || k==PIER {store8(c+1,82);}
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
fn affect_cell(c,amount,hot) {
    if !c || !load8(c+1) {return 0;}
    let m=pillar_at(c);
    if m {
        pillar_hit(m,cx(c),cy(c)+500,cz(c),as_min(32,amount/4));
        return 0;
    }
    let k=load8(c);
    if k==WATER {return 0;}
    if hot && k==ICE {
        if ice_physics {heat_surface(c,1800);}
        else {put_cell(cx(c)/1000,cy(c)/1000,cz(c)/1000,WATER);}
        return 1;
    }
    if ice_physics {
        if hot {heat_surface(c,1150);}
        else if k==WOOD || k==ROCK || k==BRICK {amount=brittle_hit(c,amount);}
    }
    if hot && k==WOOD && !load8(c+4) {ignite(c);}
    if k==ROCK {amount=as_max(1,amount/3);}
    dirty=1;
    if fracture_damage(c,amount) {return 1;}
    return 0;
}
fn ignite(c) {
    if c && load8(c)==WOOD && !load8(c+4) {
        if ice_physics && frost_level(c)>=150 {return 0;}
        if fire_physics && load8(timber_heat+index_of(c))>=128 {return 0;}
        store8(timber_heat+index_of(c),0);
        store8(c+4,1);scenery_revision=scenery_revision+1;
    }
}
fn burn(c) {
    let age=load8(c+4)+1;
    if age%20==0 {fire_hazard(c);}
    if !fire_physics && age==55 {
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
    if vault_supports {pillar_forecast();}
    fracture_solve_shapes(shapes);
    destination=0;terrain_solids();
    let b=49500;let floor_y=0;
    if rules==DUNGEON {b=dungeon_bound;floor_y=-2400;}
    if indoor_arena() {
        b=vault_bound;if detail_enabled {floor_y= -2000;}
        game_solid(solids,-b,vault_height,-vault_depth,b,30000,vault_depth);
    }
    let depth=b;if indoor_arena() {depth=vault_depth;}
    game_solid(solids,-51000,floor_y,-51000,-b,30000,51000);
    game_solid(solids,b,floor_y,-51000,51000,30000,51000);
    game_solid(solids,-b,floor_y,-51000,b,30000,-depth);
    game_solid(solids,-b,floor_y,depth,b,30000,51000);
    if arena_id==MINISTRY {ministry_outer_solids(floor_y);}
    let fixed_end=load64(solids);
    if fixed_end>terrain_contacts {bytes_fill(solid_cells+terrain_contacts*8,0,(fixed_end-terrain_contacts)*8);}
    if vault_upstairs {vault_staircases();}
    let i=0;
    while i<10201 {
        let ix=i%101-50;let iz=i/101-50;
        let out=game_abs(ix)>b/1000 || game_abs(iz)>depth/1000;
        if arena_id==MINISTRY && !ministry_inside(ix,iz) {out=1;}
        store8(occupied+i,out);
        i=i+1;
    }
    i=0;let n=0;
    while i<piece_count {
        let c=piece(i);let k=load8(c);
        if !load8(c+3) {
            if k && k!=WATER && !drop_slab(c) {fragments(c);}
            forget_surface(c);retire_shape(shapes,c);store64(c,0);
        }else {
            store64(pieces+n*8,c);n=n+1;
            store8(c+5,0);store8(c+6,0);
            if k!=WATER {
                let x=cx(c);let z=cz(c);let y=cy(c);
                if y<2000 && piece_blocks(c) {store8(occupied+world_cell(x,z),1);}
                let first=load64(solids);
                require(fracture_solids(solids,fracture_shape(shapes,c),solid_work,
                    x-500,piece_base(c),z-500,x+500,piece_top(c),z+500),"Arena solid capacity");
                while first<load64(solids) {store64(solid_cells+first*8,c);first=first+1;}
            }
        }
        if air_live {room_barrier(c);}
        i=i+1;
    }
    if vault_upstairs {vault_paths();}
    if detail_enabled {game_spatial_build(regions);}
    piece_count=n;dirty=0;revision=revision+1;scenery_revision=scenery_revision+1;
    if air_live {room_terrain();}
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
    fracture_reset(shapes);
    bytes_fill(grid+32,0,10201*7*8);piece_count=0;
    bytes_fill(rubble,0,128*chunk_size);rubble_next=0;
    bytes_fill(sparks,0,32*spark_bytes);next_spark=0;
    if arena_id==VAULT {vault_generate();rebuild();return 1;}
    if arena_id==MINISTRY {ministry_generate();rebuild();return 1;}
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
    if vault_supports {pillar_tick();}
    let i=0;let burning=0;
    while i<piece_count {
        let c=piece(i);if load8(c+4) {burn(c);burning=1;}
        i=i+1;
    }
    if dirty {rebuild();}
    collapsing=0;
    move_debris();
    if vault_supports && slab_count {falling_slabs();}
    // Debris can shear another support after the first fracture solve.
    // Rebuild this tick, but let any newly freed pieces move next turn.
    if dirty {rebuild();}
    if fire_physics && tick%6==0 {room_step(burning);}
    if ice_physics && tick%6==0 {
        surface_step();
        if dirty {rebuild();}
    }
}
// One reverse flood from the player's cell serves the whole wave. The
// target itself can be occupied when the player is standing on a block.
fn visit(i,parent,tail) {
    if i<0 || i>=route_cells {return tail;}
    if load64(route+i*8) || load8(occupied+i) {return tail;}
    if vault_upstairs && !vault_link(i,parent) {return tail;}
    if rules==DUNGEON && crater_cells {
        if load8(terrain+i)>load8(terrain+parent)+2 {return tail;}
    }
    store64(route+i*8,parent);
    store64(queue+tail*8,i);
    return tail+1;
}
fn navigate(x,z) {
    return navigate_to(world_cell(as_clamp(x,-49000,49000),as_clamp(z,-49000,49000)));
}
fn navigate_to(goal) {
    if goal==destination {return 0;}
    destination=goal;
    bytes_fill(route,0,route_cells*8);
    store64(route+goal*8,goal);
    store64(queue,goal);
    let head=0;let tail=1;
    while head<tail {
        let p=load64(queue+head*8);
        tail=visit(p-1,p,tail);
        tail=visit(p+1,p,tail);
        tail=visit(p-101,p,tail);
        tail=visit(p+101,p,tail);
        if vault_upstairs && (p>=10201 || load8(stair_levels+p)==8) {
            let other=p+10201;if p>=10201 {other=p-10201;}
            tail=visit(other-1,p,tail);tail=visit(other+1,p,tail);
            tail=visit(other-101,p,tail);tail=visit(other+101,p,tail);
        }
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
    let best=1000001;let first=0;last_cell=0;
    let left=x+as_min(dx,0)-r;let right=x+as_max(dx,0)+r;
    let front=z+as_min(dz,0)-r;let back=z+as_max(dz,0)+r;
    let nearby=solids;
    if detail_enabled {nearby=game_region(regions,left,front,right,back);}
    let i=0;
    while i<load64(nearby) {
        let b=nearby+16+i*48;
        if nearby!=solids || (left<=load64(b+24) && right>=load64(b) && front<=load64(b+40) && back>=load64(b+16)) {
            let t=contact_radius(x,y,z,dx,dy,dz,b,r);
            let id=game_region_id(regions,nearby,i);
            if t<best || (t==best && id<first) {best=t;first=id;last_cell=load64(solid_cells+id*8);}
        }
        i=i+1;
    }
    return best;
}
