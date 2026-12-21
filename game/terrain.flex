import "state.flex";

// One depth byte per metre on the same grid as the buildings. Four
// walkable ledges give a fully charged crater a 900 mm deep centre.
global terrain=0;
global terrain_runs=0;
global terrain_tiles=0;
global crater_cells=0;
global excavated=0;
global ledge=225;
global depth_limit=4;
fn max_terrain_depth() {
    if rules==DUNGEON {return 7;}
    return depth_limit;
}
fn terrain_init() {
    terrain=alloc(10208);terrain_runs=alloc(101*8);
    // Each entry pairs a cell index with its surface before the blast.
    excavated=alloc(17*17*8);
}
fn terrain_reset() {
    bytes_fill(terrain,0,10208);crater_cells=0;
}
fn ground_y(x,z) {
    if !crater_cells {return 0;}
    return -ledge*load8(terrain+world_cell(as_clamp(x,-50000,50000),as_clamp(z,-50000,50000)));
}
fn footing(x,z,r) {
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
fn carve_ground(x,y,z,power) {
    if arena_id==VAULT {return 0;}
    power=as_clamp(power,0,90);
    let radius=760+power*42;
    if y>=radius {return 0;}
    let extent=radius+power*17;
    let salt=fracture_hash(x*371+z*131+tick*293+seed);
    let row=as_max(1,(z-extent+50500)/1000);
    let n=0;
    while row<=as_min(99,(z+extent+50500)/1000) {
        let col=as_max(1,(x-extent+50500)/1000);
        while col<=as_min(99,(x+extent+50500)/1000) {
            let i=row*101+col;
            let dx=cell_x(i)-x;let dz=cell_z(i)-z;
            let d=render_root(dist2(dx,dz)+as_max(0,y)*as_max(0,y));
            let base=site(col-50,0,row-50);
            // Preserve foundations and pools until their block is destroyed.
            if d<extent && !load8(base+1) {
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
                if depth>before {
                    if !before {crater_cells=crater_cells+1;}
                    store64(excavated+n*8,i*8+before);n=n+1;
                    store8(terrain+i,depth);dirty=1;
                }
            }
            col=col+1;
        }
        row=row+1;
    }
    if n {eject_paving(x,z,n,power,salt);}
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
    terrain_tiles=load64(solids);
    bytes_fill(solid_cells,0,(terrain_tiles+5+4*vault_steps)*8);
}
// Step up the crater rim without letting the controller climb walls.
// The normal swept controller still checks headroom and the landing.
fn walk_world(p,dx,dz,jump,gravity) {
    if vault_upstairs && game_grounded(p) && (dx || dz) && !jump && !load64(p+40) {
        return vault_walk(p,dx,dz,gravity);
    }
    if game_y(p)<0 && game_grounded(p) && (dx || dz) && !jump {
        let rise=footing(game_x(p)+dx,game_z(p)+dz,load64(p+24))-game_y(p);
        if rise>0 && rise<=ledge*2 {game_sweep(p,solids,8,rise);}
    }
    return game_walk(p,solids,dx,dz,jump,gravity);
}
