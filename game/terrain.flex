import "state.flex";

// One depth byte per metre on the same grid as the buildings. Four
// walkable ledges give a fully charged crater a 900 mm deep centre.
global terrain=0;
global terrain_runs=0;
global terrain_tiles=0;
global terrain_contacts=0;
global crater_cells=0;
global excavated=0;
global ledge=225;
global depth_limit=4;
global paving=0;
global pavers=0;
global paver_count=0;
fn max_terrain_depth() {
    if rules==DUNGEON {return 7;}
    return depth_limit;
}
fn terrain_init() {
    paving=fracture_shapes(grid,10201);pavers=alloc(10201*8);
    terrain=alloc(10208);terrain_runs=alloc(101*8);
    // Original surface and the centre of newly removed paving, when cut.
    excavated=alloc(17*17*32);
}
fn terrain_reset() {
    room_reset();
    thermal_clear(surfaces);surface_revision=surface_revision+1;
    fracture_reset(paving);paver_count=0;detail_used=0;stair_reset();
    bytes_fill(terrain,0,10208);crater_cells=0;
}
fn paver_mask(i) {return fracture_shape(paving,grid+32+i*8);}
fn ground_y(x,z) {
    if !crater_cells {return 0;}
    x=as_clamp(x,-50000,50000);z=as_clamp(z,-50000,50000);
    let i=world_cell(x,z);let floor= -ledge*load8(terrain+i);
    let m=paver_mask(i);
    if !m {return floor;}
    return floor+ledge*fracture_height(m,(x-cell_x(i)+500)/125,(z-cell_z(i)+500)/125)/8;
}
fn footing(x,z,r) {
    if r<1 {return ground_y(x,z);}
    // At a jagged edge a narrow ridge can lie between the four corners.
    if paver_count {
        let low_x=as_max(0,(x-r+50500)/125);let high_x=as_min(807,(x+r+50499)/125);
        let iz=as_max(0,(z-r+50500)/125);let high_z=as_min(807,(z+r+50499)/125);
        let y= -2000;
        while iz<=high_z {
            let ix=low_x;
            while ix<=high_x {
                y=as_max(y,ground_y(ix*125-50438,iz*125-50438));
                if !y {return 0;}
                ix=ix+1;
            }
            iz=iz+1;
        }
        return y;
    }
    return as_max(as_max(ground_y(x-r,z-r),ground_y(x+r,z-r)),
                  as_max(ground_y(x-r,z+r),ground_y(x+r,z+r)));
}
// A local integer hash keeps the shape and ejection velocities identical
// on every peer without consuming the random stream used by the AI.
fn fracture_hash(n) {
    n=(n*1664525+1013904223)&4294967295;
    n=((n^(n>>16))*73244475)&4294967295;
    return n^(n>>16);
}
// A chip is an open excavation. Only the exposed course needs a mask,
// even at the bottom of a deep crater. Lower courses are merged spans.
fn cut_paving(i,x,z,r,salt,depth) {
    let c=grid+32+i*8;let px=cell_x(i);let pz=cell_z(i);
    if r<1 {return 0;}
    let front=r;
    if r>=1000 {front=r+163;}
    let back=as_max(100,r-199);
    let bottom= -depth*ledge;
    fracture_stroke(chisel,x,bottom+ledge,z,x,bottom,z,front,back,as_min(36,30600/r),salt);
    let previous=detail_cost(paver_mask(i));
    let n=fracture_excavate(paving,c,chisel,px-500,bottom,pz-500,px+500,bottom+ledge,pz+500);
    if n<=0 {return 0;}
    fit_cut(paving,c,previous);
    return 1;
}
fn carve_ground(x,y,z,power) {
    if indoor_arena() && (!detail_enabled || y>190) {return 0;}
    power=as_clamp(power,0,90);
    let radius=760+power*42;
    if detail_enabled && power<10 {radius=455+power*72;}
    if indoor_arena() {radius=455+power*21;}
    if y>=radius {return 0;}
    let extent=radius+power*17;
    if detail_enabled {extent=extent+770;}
    let salt=fracture_hash(x*371+z*131+tick*293+seed);
    let row=as_max(1,(z-extent+50500)/1000);
    let n=0;let cores=0;
    while row<=as_min(99,(z+extent+50500)/1000) {
        let col=as_max(1,(x-extent+50500)/1000);
        while col<=as_min(99,(x+extent+50500)/1000) {
            let i=row*101+col;
            let dx=cell_x(i)-x;let dz=cell_z(i)-z;
            let d=render_root(dist2(dx,dz)+as_max(0,y)*as_max(0,y));
            let base=site(col-50,0,row-50);
            // Preserve foundations and pools until their block is destroyed.
            let inside=1;
            if indoor_arena() {
                inside=game_abs(cell_x(i))<vault_bound && game_abs(cell_z(i))<vault_depth &&
                    !vault_tread(cell_x(i),cell_z(i),499);
                if arena_id==MINISTRY && !ministry_inside(col-50,row-50) {inside=0;}
            }
            if d<extent && inside && !load8(base+1) {
                // Three broad tears plus five smaller breaks and individual
                // chipped tiles. Fade the variation towards the pit floor.
                let a=angle_toward(dx,dz);
                let lobe=render__sin(a*3+salt%360000)*710/1000000+
                    render__cos(a*5+(salt/17)%360000)*459/1000000;
                let chip=fracture_hash(salt+i)%679-339;
                let rim=radius+(lobe+chip)*power*as_min(radius,d)/(radius*90);
                let before=load8(terrain+i);
                let depth=0;
                if d<rim {
                    if rules==DUNGEON {
                        depth=as_min(7,before+as_min(2,1+(rim-d)/1400));
                    }else {
                        depth=as_min(depth_limit,1+(rim-d)/1100);
                    }
                }
                if indoor_arena() {depth=as_min(2,depth);}
                let changed=depth>before;
                let cut=0;
                if detail_enabled && d<rim+770 && rim>0 {
                    let course=as_max(1,depth);
                    let partial=paver_mask(i);
                    if course>before || (course==before && partial) {
                        if course>before && partial {retire_shape(paving,base);}
                        let outer=render_root(as_max(0,rim*rim-as_max(0,y)*as_max(0,y)));
                        let inset=(course-1)*1100;
                        if rules==DUNGEON {inset=as_max(0,course-before-1)*1400;}
                        cut=cut_paving(i,x,z,outer-inset,salt,course);
                        depth=course-1+cut;
                        changed=cut || depth>before || (course>before && partial);
                    }
                }
                if changed {
                    if !before {crater_cells=crater_cells+1;}
                    // A nick at the rim cannot throw a massive slab. Prefer
                    // the interior, keeping edge chips for glancing blows.
                    let source=excavated+cores*32;
                    if d<rim {cores=cores+1;}
                    else {source=excavated+(17*17-1-n+cores)*32;}
                    store64(source,i*8+before);
                    store64(source+8,cut);
                    if cut {
                        store64(source+16,game_x(fracture_origin(chisel)));
                        store64(source+24,game_z(fracture_origin(chisel)));
                    }
                    n=n+1;
                    store8(terrain+i,depth);dirty=1;
                }
            }
            col=col+1;
        }
        row=row+1;
    }
    if cores {eject_paving(x,z,excavated,cores,power,salt);}
    else if n {eject_paving(x,z,excavated+(17*17-n)*32,n,power,salt);}
    return n;
}
// Merge identical horizontal runs on successive rows. The pristine floor
// stays one box. Only changes to the fracture grid rebuild these spans.
fn terrain_solids() {
    store64(solids,0);
    let bottom=-2000;
    if rules==DUNGEON {bottom=-2400;}
    if !crater_cells {
        game_solid(solids,-51000,bottom,-51000,51000,0,51000);
    }else {
        bytes_fill(terrain_runs,0,101*8);
        let row=0;
        while row<101 {
            let col=0;let z=row*1000-50500;
            while col<101 {
                let address=terrain+row*101;
                let depth=load8(address+col);let end=col+1;
                while end<101 && load8(address+end)==depth {end=end+1;}
                let y= -depth*ledge;let x1=end*1000-50500;
                let span=load64(terrain_runs+col*8);
                if span && load64(span+24)==x1 && load64(span+32)==y && load64(span+40)==z {
                    store64(span+40,z+1000);
                }else {
                    store64(terrain_runs+col*8,solids+16+load64(solids)*48);
                    game_solid(solids,col*1000-50500,bottom,z,x1,y,z+1000);
                }
                col=end;
            }
            row=row+1;
        }
    }
    terrain_tiles=load64(solids);paver_count=0;
    if crater_cells && load64(paving+16) {
        let i=0;
        while i<10201 {
            let m=paver_mask(i);
            if m {
                store64(pavers+paver_count*8,i);paver_count=paver_count+1;
                let x=cell_x(i);let z=cell_z(i);let y= -ledge*load8(terrain+i);
                require(fracture_solids(solids,m,solid_work,x-500,y,z-500,x+500,y+ledge,z+500),"Paving capacity");
            }
            i=i+1;
        }
    }
    terrain_contacts=load64(solids);
    bytes_fill(solid_cells,0,(terrain_contacts+5+4*vault_steps)*8);
}
fn travel_region(p,dx,dz) {
    if !detail_enabled {return solids;}
    let x=game_x(p);let z=game_z(p);let r=load64(p+24);
    return game_region(regions,x+as_min(0,dx)-r,z+as_min(0,dz)-r,x+as_max(0,dx)+r,z+as_max(0,dz)+r);
}
// Step up the crater rim without letting the controller climb walls.
// The normal swept controller still checks headroom and the landing.
fn walk_world(p,dx,dz,jump,gravity) {
    if ice_physics && surfaces && game_grounded(p) && (dx || dz) && !jump && game_y(p)<230 {
        let r=load64(p+24);let x=game_x(p)+dx;let z=game_z(p)+dz;
        if dx {x=x+r*((dx>0)-(dx<0));}
        if dz {z=z+r*((dz>0)-(dz<0));}
        let c=site((x+50500)/1000-50,0,(z+50500)/1000-50);
        if c && load8(c)==ICE && ice_form(c)==pool_ice {
            let rise=piece_top(c)-game_y(p);
            if rise>0 && rise<=230 {
                let prev=game_y(p);
                if game_sweep(p,solids,8,rise)<rise {store64(p+8,prev);store64(p+48,1);}
            }
        }
    }
    if vault_upstairs && game_y(p)>=0 && game_grounded(p) && (dx || dz) && !jump && !load64(p+40) {
        return vault_walk(p,dx,dz,gravity);
    }
    if game_y(p)<0 && game_grounded(p) && (dx || dz) && !jump {
        let rise=footing(game_x(p)+dx,game_z(p)+dz,load64(p+24))-game_y(p);
        if rise>0 && rise<=ledge*2 {game_sweep(p,solids,8,rise);}
    }
    return game_walk(p,travel_region(p,dx,dz),dx,dz,jump,gravity);
}
