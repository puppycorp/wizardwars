import "king.flex";

// Endless co-op PvE dungeon crawl. Every floor generates a connected 3x3
// subterranean chamber layout (with Crypt Regent sanctums on floors 3, 9, ...
// and Hollow King vaults on floors 6, 12, ...). Clearing all enemies unseals
// the northern descent gate, revives fallen allies and lets the party descend.
global dungeon_biome=0;
global dungeon_layout=0;
global dungeon_boss=0;
global dungeon_reserve=0;
global dungeon_cleared=0;
global dungeon_gate_z= -21000;
global dungeon_gate_ticks=0;
global dungeon_gate_goal=240;
global dungeon_banner=0;
global dungeon_total_kills=0;
global dungeon_enraged_adds=0;
global dungeon_scratch=0;
global dungeon_saved_hp=0;

fn has_king() {return rules==RAID || (rules==DUNGEON && dungeon_boss==2);}
fn dungeon_biome_for(floor) {
    if floor%6==0 {return 2;}
    return ((floor-1)/3)%3;
}
fn dungeon_boss_for(floor) {
    if floor%6==0 {return 2;}
    if floor%3==0 {return 1;}
    return 0;
}
fn dungeon_cycle_slot(seed_val,cycle,target_slot,avoid) {
    let used=0;let k=0;
    while k<6 {
        let h=fracture_hash(seed_val*977+cycle*131+k*37);
        let rem=6-k;
        if k==0 && avoid>=0 {rem=5;}
        let pick=h%rem;let cand=0;
        while cand<6 {
            let skip=(used&(1<<cand))!=0 || (k==0 && cand==avoid);
            if !skip {
                if pick==0 {
                    if k==target_slot {return cand;}
                    used=used|(1<<cand);
                    cand=6;
                }else {pick=pick-1;}
            }
            cand=cand+1;
        }
        k=k+1;
    }
    return 0;
}
fn dungeon_layout_for(floor) {
    let boss=dungeon_boss_for(floor);
    if boss==2 {return 7;}
    if boss==1 {return 6;}
    let non_boss=floor-1-(floor-1)/3;
    let cycle=non_boss/6;let slot=non_boss%6;
    let avoid= -1;
    if cycle>0 {avoid=dungeon_cycle_slot(seed,cycle-1,5,-1);}
    return dungeon_cycle_slot(seed,cycle,slot,avoid);
}
fn dungeon_floor_title() {
    if dungeon_boss==2 {return "THE HOLLOW THRONE";}
    if dungeon_boss==1 && dungeon_floor>=9 {return "ARCH-REGENT COVEN";}
    if dungeon_boss==1 {return "THE CRYPT REGENT";}
    if dungeon_layout==0 {return "THE SUNKEN NAVE";}
    if dungeon_layout==1 {return "THE SHADOW GORGE";}
    if dungeon_layout==2 {return "THE SPIRAL PIT";}
    if dungeon_layout==3 {return "THE BROKEN CATACOMBS";}
    if dungeon_layout==4 {return "THE TWIN AQUEDUCTS";}
    return "THE SHATTERED KEEP";
}
fn dungeon_set_depth(x,z,depth) {
    if game_abs(x)>27 || game_abs(z)>27 {return 0;}
    store8(terrain+world_cell(x*1000,z*1000),as_clamp(depth,0,7));
    return 1;
}
fn dungeon_fill_depth(x0,z0,x1,z1,depth) {
    let z=z0;
    while z<=z1 {
        let x=x0;
        while x<=x1 {dungeon_set_depth(x,z,depth);x=x+1;}
        z=z+1;
    }
}
fn dungeon_stair_z(x0,x1,z0,z1,d0,d1) {
    let step=1;if z1<z0 {step= -1;}
    let len=game_abs(z1-z0);let z=z0;
    while 1 {
        let t=game_abs(z-z0);
        let d=d0;if len {d=d0+(d1-d0)*t/len;}
        dungeon_fill_depth(x0,z,x1,z,d);
        if z==z1 {return 1;}
        z=z+step;
    }
}
fn dungeon_stair_x(x0,x1,z0,z1,d0,d1) {
    let step=1;if x1<x0 {step= -1;}
    let len=game_abs(x1-x0);let x=x0;
    while 1 {
        let t=game_abs(x-x0);
        let d=d0;if len {d=d0+(d1-d0)*t/len;}
        dungeon_fill_depth(x,z0,x,z1,d);
        if x==x1 {return 1;}
        x=x+step;
    }
}
fn dungeon_ring_depth(r0,r1,depth) {
    let z= -r1;
    while z<=r1 {
        let x= -r1;
        while x<=r1 {
            let r=as_max(game_abs(x),game_abs(z));
            if r>=r0 && r<=r1 {dungeon_set_depth(x,z,depth);}
            x=x+1;
        }
        z=z+1;
    }
}
fn dungeon_finalize_terrain() {
    let n=0;let i=0;
    while i<10201 {
        if load8(terrain+i) {n=n+1;}
        i=i+1;
    }
    crater_cells=n;
}
fn dungeon_pillar(x,z,h,mat) {
    let y=0;
    while y<h {
        let k=ROCK;
        if mat && y>=1 && y<h-1 {k=mat;}
        put_cell(x,y,z,k);y=y+1;
    }
}
fn dungeon_arch(x,z,span,h,axis,mat) {
    if axis==0 {
        dungeon_pillar(x-span,z,h,mat);
        dungeon_pillar(x+span,z,h,mat);
        let i= -span;
        while i<=span {put_cell(x+i,h-1,z,WOOD);i=i+1;}
    }else {
        dungeon_pillar(x,z-span,h,mat);
        dungeon_pillar(x,z+span,h,mat);
        let i= -span;
        while i<=span {put_cell(x,h-1,z+i,WOOD);i=i+1;}
    }
}
fn dungeon_safe_zone(x,z) {
    if game_abs(x)<=6 && z>=16 {return 1;}
    if game_abs(x)<=5 && z<= -18 {return 1;}
    return 0;
}
fn dungeon_build_nave(biome) {
    let accent=WOOD;let pool=WATER;
    if biome==1 {accent=ICE;pool=ICE;}
    // Raised aisles & entry/sanctum overlook enclosing a -900 mm sunken nave.
    dungeon_fill_depth(-24,-15,-17,15,1);
    dungeon_fill_depth(17,-15,24,15,1);
    dungeon_fill_depth(-11,-14,11,13,4);
    dungeon_stair_z(-3,3,-18,-14,0,4);
    dungeon_stair_z(-3,3,17,13,0,4);
    dungeon_stair_x(-16,-12,-11,-8,1,4);
    dungeon_stair_x(-16,-12,7,10,1,4);
    dungeon_stair_x(16,12,-11,-8,1,4);
    dungeon_stair_x(16,12,7,10,1,4);
    if biome==2 {
        dungeon_fill_depth(-2,-2,2,2,7);
    }else {
        dungeon_fill_depth(-2,-2,2,2,5);
        let x= -1;
        while x<=1 {
            let z= -1;
            while z<=1 {put_cell(x,0,z,pool);z=z+1;}
            x=x+1;
        }
    }
    let side= -1;
    while side<=1 {
        let pz= -10;
        while pz<=10 {
            dungeon_pillar(side*12,pz,5,accent);
            pz=pz+10;
        }
        put_cell(side*14,0,-3,ROCK);put_cell(side*14,1,-3,accent);
        put_cell(side*14,0,3,ROCK);put_cell(side*14,1,3,accent);
        put_cell(side*7,0,-6,accent);put_cell(side*7,0,-5,ROCK);
        put_cell(side*7,0,5,ROCK);put_cell(side*7,0,6,accent);
        dungeon_arch(side*21,-13,2,4,0,accent);
        dungeon_arch(side*21,13,2,4,0,accent);
        side=side+2;
    }
}
fn dungeon_build_gorge(biome) {
    let accent=WOOD;if biome==1 {accent=ICE;}
    dungeon_fill_depth(-27,-12,27,-9,1);
    dungeon_fill_depth(-27,9,27,12,1);
    dungeon_fill_depth(-27,-8,27,-6,3);
    dungeon_fill_depth(-27,6,27,8,3);
    if biome==2 {
        dungeon_fill_depth(-27,-5,27,5,7);
    }else {
        dungeon_fill_depth(-27,-5,27,5,4);
        dungeon_fill_depth(-27,-3,27,3,5);
        let x= -25;
        while x<=25 {
            if game_abs(x)>3 && (game_abs(x)<15 || game_abs(x)>20) {
                let z= -2;
                while z<=2 {put_cell(x,0,z,WATER);z=z+1;}
            }
            x=x+1;
        }
        dungeon_stair_z(-11,-8,9,5,1,4);
        dungeon_stair_z(8,11,-9,-5,1,4);
    }
    // Three elevated stone causeways spanning the sunken chasm.
    dungeon_fill_depth(-2,-9,2,9,0);
    dungeon_fill_depth(-19,-9,-16,9,0);
    dungeon_fill_depth(16,-9,19,9,0);
    dungeon_arch(0,0,2,4,0,accent);
    let side= -1;
    while side<=1 {
        dungeon_pillar(side*3,8,3,ROCK);dungeon_pillar(side*3,-8,3,ROCK);
        put_cell(side*2,0,-4,accent);put_cell(side*2,0,4,accent);
        dungeon_pillar(side*12,15,4,accent);dungeon_pillar(side*12,-15,4,accent);
        put_cell(side*13,0,15,ROCK);put_cell(side*13,0,-15,ROCK);
        put_cell(side*18,0,-3,accent);put_cell(side*18,0,3,accent);
        side=side+2;
    }
}
fn dungeon_build_spiral(biome) {
    let accent=WOOD;if biome==1 {accent=ICE;}
    dungeon_ring_depth(15,19,1);
    dungeon_ring_depth(10,14,2);
    dungeon_ring_depth(6,9,3);
    dungeon_ring_depth(0,5,4);
    dungeon_fill_depth(-3,-3,3,3,5);
    // Raised central altar reachable from north & south pit stairs.
    dungeon_fill_depth(-1,-1,1,1,3);
    dungeon_fill_depth(-1,-2,1,-2,4);
    dungeon_fill_depth(-1,2,1,2,4);
    // Emphasize spiral asymmetry along the four corners.
    dungeon_fill_depth(-19,6,-15,19,2);
    dungeon_fill_depth(6,15,19,19,2);
    dungeon_fill_depth(-14,6,-6,14,3);
    dungeon_fill_depth(6,6,14,14,4);
    // Spiral quarter-walls with breaches & arch frames.
    let i=5;
    while i<=18 {
        if i<10 || i>13 {
            put_cell(-9,0,-i,ROCK);put_cell(-9,1,-i,accent);
            put_cell(i,0,-9,ROCK);put_cell(i,1,-9,accent);
            put_cell(9,0,i,ROCK);put_cell(9,1,i,accent);
            put_cell(-i,0,9,ROCK);put_cell(-i,1,9,accent);
        }
        i=i+1;
    }
    put_cell(0,0,0,accent);put_cell(0,1,0,WOOD);
    if biome==2 {
        let s= -1;
        while s<=1 {
            let t= -1;
            while t<=1 {
                dungeon_fill_depth(s*15-1,t*15-1,s*15+1,t*15+1,7);
                t=t+2;
            }
            s=s+2;
        }
    }else {
        dungeon_pillar(-4,-4,3,accent);dungeon_pillar(4,4,3,accent);
    }
}
fn dungeon_build_catacombs(biome) {
    let accent=WOOD;let pool=WATER;
    if biome==1 {accent=ICE;pool=ICE;}
    // Split asymmetric heights: high SW crypt, -225 NW ossuary, -900 E bone pit.
    dungeon_fill_depth(-26,-5,-11,26,2);
    dungeon_stair_x(-11,-9,6,22,2,0);
    dungeon_stair_z(-24,-15,10,13,2,0);
    dungeon_fill_depth(-26,-26,-5,2,1);
    dungeon_fill_depth(-22,-20,-16,-14,3);
    dungeon_fill_depth(-22,-8,-16,-2,3);
    dungeon_stair_x(-16,-14,-20,-14,3,1);
    dungeon_stair_x(-16,-14,-8,-2,3,1);
    dungeon_fill_depth(6,-8,25,20,4);
    dungeon_fill_depth(-5,-11,5,10,3);
    dungeon_stair_z(-4,4,-14,-11,0,3);
    dungeon_stair_z(-4,4,13,10,0,3);
    dungeon_stair_x(4,7,-4,4,3,4);
    dungeon_stair_x(5,7,11,15,0,4);
    dungeon_stair_z(11,16,-12,-8,1,4);
    dungeon_stair_z(11,16,23,20,0,4);
    if biome==2 {
        dungeon_fill_depth(15,4,21,10,7);
    }else {
        dungeon_fill_depth(13,2,19,8,5);
        let x=14;
        while x<=18 {
            let z=3;
            while z<=7 {put_cell(x,0,z,pool);z=z+1;}
            x=x+1;
        }
    }
    // Ruined tomb alcoves & asymmetric sarcophagi.
    dungeon_arch(-18,12,2,4,1,accent);
    dungeon_arch(14,-14,2,4,0,accent);
    let i= -22;
    while i<= -7 {
        if i!= -13 && i!= -12 {put_cell(i,0,4,ROCK);put_cell(i,1,4,accent);}
        i=i+1;
    }
    let z= -16;
    while z<=12 {
        if game_abs(z)>3 {put_cell(-5,0,z,ROCK);put_cell(-5,1,z,accent);}
        z=z+4;
    }
    put_cell(10,0,-2,ROCK);put_cell(11,0,-2,ROCK);put_cell(10,1,-2,accent);
    put_cell(10,0,14,ROCK);put_cell(11,0,14,ROCK);put_cell(10,1,14,accent);
    dungeon_pillar(-21,-22,4,accent);dungeon_pillar(21,16,4,accent);
}
fn dungeon_build_aqueducts(biome) {
    let accent=WOOD;if biome==1 {accent=ICE;}
    // Central sunken forum spine flanked by twin N-S aqueducts & bridges.
    dungeon_fill_depth(-6,-11,6,11,2);
    dungeon_stair_z(-5,5,-15,-11,0,2);
    dungeon_stair_z(-5,5,15,11,0,2);
    let side= -1;
    while side<=1 {
        let bx=side*12;
        dungeon_fill_depth(bx-5,-23,bx+5,19,2);
        if biome==2 {
            dungeon_fill_depth(bx-3,-21,bx+3,17,7);
        }else {
            dungeon_fill_depth(bx-3,-22,bx+3,18,4);
            let x=bx-2;
            while x<=bx+2 {
                let z= -20;
                while z<=16 {
                    if game_abs(z-12)>2 && game_abs(z+12)>2 && game_abs(z)>2 {
                        put_cell(x,0,z,WATER);
                    }
                    z=z+1;
                }
                x=x+1;
            }
            dungeon_stair_z(bx-2,bx+2,-25,-22,0,4);
            dungeon_stair_z(bx-2,bx+2,21,18,0,4);
        }
        // High stone/wood aqueduct cross-bridges spanning each canal.
        dungeon_fill_depth(bx-6,-13,bx+6,-11,0);
        dungeon_fill_depth(bx-6,11,bx+6,13,0);
        dungeon_fill_depth(bx-6,-2,bx+6,2,0);
        dungeon_arch(bx,0,2,4,1,accent);
        dungeon_pillar(bx-4,-13,3,ROCK);dungeon_pillar(bx+4,-13,3,ROCK);
        dungeon_pillar(bx-4,13,3,ROCK);dungeon_pillar(bx+4,13,3,ROCK);
        dungeon_pillar(side*21,-12,4,accent);dungeon_pillar(side*21,12,4,accent);
        put_cell(side*22,0,0,accent);put_cell(side*22,1,0,ROCK);
        side=side+2;
    }
    put_cell(-3,0,-3,accent);put_cell(3,0,-3,accent);
    put_cell(-3,0,3,accent);put_cell(3,0,3,accent);
}
fn dungeon_build_keep(biome) {
    let accent=WOOD;let pool=WATER;
    if biome==1 {accent=ICE;pool=ICE;}
    // Four staggered rampart quarters torn by a deep fault rupture.
    dungeon_fill_depth(-26,-26,-6,-6,0);
    dungeon_fill_depth(6,-26,26,-6,1);
    dungeon_fill_depth(-26,6,-6,26,2);
    dungeon_fill_depth(6,6,26,26,0);
    // Keep central fault chasm + staggered crossings.
    dungeon_fill_depth(-19,-5,19,5,4);
    if biome==2 {
        dungeon_fill_depth(-17,-2,-7,2,7);
        dungeon_fill_depth(7,-2,17,2,7);
    }else {
        dungeon_fill_depth(-16,-2,-8,2,5);
        dungeon_fill_depth(8,-2,16,2,5);
        let x= -15;
        while x<=15 {
            if game_abs(x)>=9 {put_cell(x,0,0,pool);}
            x=x+1;
        }
    }
    // Three crossing ramparts & stairs connecting both fault basins.
    dungeon_fill_depth(-3,-7,3,7,0);
    dungeon_fill_depth(-26,-6,-20,6,1);
    dungeon_stair_z(-24,-20,-8,-6,0,1);
    dungeon_stair_z(-24,-20,6,8,1,2);
    dungeon_fill_depth(20,-6,26,6,1);
    dungeon_stair_z(20,24,8,6,0,1);
    dungeon_stair_x(-12,-6,17,23,2,0);
    dungeon_stair_x(5,8,-16,-10,1,0);
    dungeon_stair_z(-13,-8,-9,-5,0,4);
    dungeon_stair_z(8,13,5,9,4,0);
    // Shattered keep towers & rampart battlements.
    dungeon_arch(-16,-14,2,5,0,accent);
    dungeon_arch(16,14,2,5,0,accent);
    let s= -1;
    while s<=1 {
        dungeon_pillar(s*4,-5,4,ROCK);dungeon_pillar(s*4,5,4,ROCK);
        put_cell(s*14,0,-18,ROCK);put_cell(s*14,1,-18,accent);
        put_cell(s*14,0,18,ROCK);put_cell(s*14,1,18,accent);
        s=s+2;
    }
    put_cell(-2,0,0,accent);put_cell(2,0,0,accent);
}
fn dungeon_weather_floor(floor,biome) {
    if dungeon_layout>=6 {return 0;}
    let accent=WOOD;if biome==1 {accent=ICE;}
    let count=6+(seed+floor)%5;let i=0;
    while i<count {
        let h=fracture_hash(seed*499+floor*1213+i*89);
        let rx=(h%41)-20;let rz=((h/41)%37)-18;
        let d=load8(terrain+world_cell(rx*1000,rz*1000));
        if !dungeon_safe_zone(rx,rz) && !(biome==2 && d>=7) && !site(rx,0,rz) {
            if !site(rx-1,0,rz) && !site(rx+1,0,rz) && !site(rx,0,rz-1) && !site(rx,0,rz+1) {
                if h%3==0 {put_cell(rx,0,rz,ROCK);if h%2 {put_cell(rx,1,rz,accent);}}
                else {put_cell(rx,0,rz,accent);}
            }
        }
        i=i+1;
    }
}
fn dungeon_build_regent_arena(biome) {
    let accent=WOOD;let pool=WATER;
    if biome==1 {accent=ICE;pool=ICE;}
    // Elevated North High Altar & flanking balconies overlooking a -675 mm central nave.
    dungeon_fill_depth(-14,-8,14,12,3);
    dungeon_stair_x(-16,-13,-4,2,0,3);
    dungeon_stair_x(16,13,-4,2,0,3);
    dungeon_stair_z(-8,-4,-11,-8,0,3);
    dungeon_stair_z(4,8,-11,-8,0,3);
    dungeon_stair_z(-4,4,15,12,0,3);
    let side= -1;
    while side<=1 {
        let z= -12;
        while z<=12 {
            dungeon_pillar(side*14,z,5,accent);
            z=z+6;
        }
        if biome==2 {
            dungeon_fill_depth(side*21-1,14,side*21+1,16,7);
            dungeon_fill_depth(side*21-1,-16,side*21+1,-14,7);
        }else {
            let pz= -6;
            while pz<=6 {
                let x= -1;
                while x<=1 {
                    let z2= -1;
                    while z2<=1 {put_cell(side*20+x,0,pz+z2,pool);z2=z2+1;}
                    x=x+1;
                }
                pz=pz+12;
            }
        }
        put_cell(side*4,0,6,ROCK);put_cell(side*4,0,-6,ROCK);
        put_cell(side*5,0,6,accent);put_cell(side*5,0,-6,accent);
        side=side+2;
    }
}
fn dungeon_build_throne_arena(biome) {
    let z= -16;
    while z<=16 {
        let x= -16;
        while x<=16 {
            let r2=x*x+z*z;
            if r2>49 && r2<=225 {
                let on_causeway=game_abs(x)<=2 || game_abs(z)<=2;
                let d=3;
                if r2<=110 || on_causeway {d=2;}
                if on_causeway && (r2<=80 || r2>=180) {d=1;}
                dungeon_set_depth(x,z,d);
            }
            x=x+1;
        }
        z=z+1;
    }
    if biome==2 {
        let s= -1;
        while s<=1 {
            let t= -1;
            while t<=1 {
                dungeon_fill_depth(s*22-1,t*22-1,s*22+1,t*22+1,7);
                t=t+2;
            }
            s=s+2;
        }
    }
    let i=0;
    while i<12 {
        let a=i*30000+15000;
        let x=render__sin(a)*22/1000000;let z=render__cos(a)*22/1000000;
        let j=0;
        while j<6 {
            let k=ROCK;if j==2 || j==3 {k=WOOD;}
            put_cell(x,j,z,k);j=j+1;
        }
        i=i+1;
    }
}
fn dungeon_build_floor(floor) {
    random_state=fracture_hash(seed*7919+floor*104729);
    terrain_reset();
    fracture_reset(shapes);
    bytes_fill(grid+32,0,10201*7*8);piece_count=0;
    bytes_fill(rubble,0,128*chunk_size);rubble_next=0;
    bytes_fill(sparks,0,32*spark_bytes);next_spark=0;
    gore_reset();
    dungeon_biome=dungeon_biome_for(floor);
    dungeon_boss=dungeon_boss_for(floor);
    dungeon_layout=dungeon_layout_for(floor);
    dungeon_bound=27500;
    dungeon_gate_z= -21000;
    if dungeon_boss==2 {dungeon_gate_z= -19000;}
    if dungeon_layout==7 {dungeon_build_throne_arena(dungeon_biome);}
    else if dungeon_layout==6 {dungeon_build_regent_arena(dungeon_biome);}
    else if dungeon_layout==0 {dungeon_build_nave(dungeon_biome);}
    else if dungeon_layout==1 {dungeon_build_gorge(dungeon_biome);}
    else if dungeon_layout==2 {dungeon_build_spiral(dungeon_biome);}
    else if dungeon_layout==3 {dungeon_build_catacombs(dungeon_biome);}
    else if dungeon_layout==4 {dungeon_build_aqueducts(dungeon_biome);}
    else {dungeon_build_keep(dungeon_biome);}
    dungeon_weather_floor(floor,dungeon_biome);
    dungeon_finalize_terrain();
    mod_arena();rebuild();
}
fn dungeon_try_loot(x,z,k) {
    let tries=0;
    while tries<9 {
        let ox=0;let oz=0;
        if tries==1 {ox=3000;}
        else if tries==2 {ox= -3000;}
        else if tries==3 {oz=3000;}
        else if tries==4 {oz= -3000;}
        else if tries==5 {ox=3000;oz=3000;}
        else if tries==6 {ox= -3000;oz=3000;}
        else if tries==7 {ox=3000;oz= -3000;}
        else if tries==8 {ox= -3000;oz= -3000;}
        let px=as_clamp(x+ox,-25000,25000);let pz=as_clamp(z+oz,-25000,25000);
        let y=ground_y(px,pz);
        if !(dungeon_biome==2 && y<= -7*ledge) && !load8(occupied+world_cell(px,pz)) && clearance(px,y,pz,180,900) {
            return place_loot(px,pz,k);
        }
        tries=tries+1;
    }
    return 0;
}
fn dungeon_gear_for(floor,idx) {
    if floor>=3 && idx%4==0 {
        let r=random(4);
        if r==0 {return ARC;}
        if r==1 {return PULSE;}
        if r==2 {return REPLAY;}
        return METHUSELAH;
    }
    let r=random(7);
    if r==0 {return HELM;}
    if r==1 {return PLATE;}
    if r==2 {return CLOAK;}
    if r==3 {return BOMB;}
    if r==4 {return BOW;}
    if r==5 {return SPEAR;}
    return CROSSBOW;
}
fn dungeon_place_loot(floor) {
    bytes_fill(loot,0,loot_max*80);bytes_fill(loot_bodies,0,loot_max*chunk_size);
    if dungeon_boss==2 {
        let i=0;
        while i<12 {
            let a=i*30000+15000;
            let x=render__sin(a)*19500/1000000;let z=render__cos(a)*19500/1000000;
            let item=TONIC;
            if i%4==0 {item=POTION;}
            dungeon_try_loot(x,z,item);
            i=i+1;
        }
        return 1;
    }
    dungeon_try_loot(-5000,17000,POTION);
    if humans>=3 {dungeon_try_loot(5000,17000,POTION);}
    let spots=6+as_min(4,floor/2);let i=0;
    while i<spots {
        let rx=(i*5+floor)%3;let rz=(i*7+1)%3;
        if rx==1 && (rz==0 || rz==2) {rx=0;}
        let cx=(rx-1)*18000;let cz=(rz-1)*18000;
        let k=POTION;
        if i%3==1 {k=TONIC;}
        else if i%3==2 {k=dungeon_gear_for(floor,i);}
        dungeon_try_loot(cx+((i%2)*2-1)*5000,cz+((i/2%2)*2-1)*5000,k);
        i=i+1;
    }
    return 1;
}
fn dungeon_pick_spot(r,h,min_d2,avoid_entry,out) {
    let tries=0;
    while tries<80 {
        let x=(random(51)-25)*1000;let z=(random(51)-25)*1000;
        let y=ground_y(x,z);
        let ok=(!avoid_entry || game_abs(x)>9000 || z<9000) && !(dungeon_biome==2 && y<= -7*ledge);
        if ok && !load8(occupied+world_cell(x,z)) && clearance(x,y,z,r,h) && !inside_fighter(x,y,z) {
            let j=0;
            while j<humans {
                let q=actor(j);
                if living(q) && dist2(x-game_x(q),z-game_z(q))<min_d2 {ok=0;}
                j=j+1;
            }
            if ok {store64(out,x);store64(out+8,z);return 1;}
        }
        tries=tries+1;
    }
    let z= -24000;
    while z<=24000 {
        let x= -24000;
        while x<=24000 {
            let y=ground_y(x,z);
            let ok=(!avoid_entry || game_abs(x)>9000 || z<9000) && !(dungeon_biome==2 && y<= -7*ledge);
            if ok && !load8(occupied+world_cell(x,z)) && clearance(x,y,z,r,h) && !inside_fighter(x,y,z) {
                store64(out,x);store64(out+8,z);return 1;
            }
            x=x+4000;
        }
        z=z+4000;
    }
    return 0;
}
fn dungeon_spawn_unit(slot,kind,x,z,is_boss) {
    let d=dungeon_floor;
    let class=(slot+d)%3;
    if is_boss && kind==WIZARD {class=2;}
    let p=init_fighter(slot,kind,2,class,x,ground_y(x,z),z,0);
    let hp=100;
    if kind==SPIDER {hp=45+(d-1)*8;}
    else if kind==ZOMBIE {hp=65+(d-1)*12;}
    else if kind==TROLL {hp=100+(d-1)*20;}
    else if kind==WIZARD && !is_boss {
        hp=85+(d-1)*18;
        actor_prepare_bot(slot,as_max(26,68-d*4)+random(18),4+4*random(2));
    }else if kind==WIZARD && is_boss {
        hp=160+humans*120+d*45;
        store64(p+BOSS,1);
        actor_prepare_bot(slot,as_max(24,58-d*3),4);
    }else if kind==TOWER {
        hp=180+(d-1)*35;
        store64(p+24,900);store64(p+32,3200);
    }else if kind==KING {
        hp=1000+humans*2200+(d-6)*(400+humans*250);
        store64(p+24,1750);store64(p+32,9150);
        set_angles(p,180000,0);
    }
    set_health(p,hp);store64(p+MAX_HP,hp);
    store64(p+WALK,slot*17000%360000);
    walk_world(p,0,0,0,6);bounds(p);
    return p;
}
fn dungeon_next_slot(start) {
    let i=start;
    while i<max_fighters && living(actor(i)) {i=i+1;}
    if i>=max_fighters {return -1;}
    return i;
}
fn dungeon_enemy_kind(index,d) {
    if d>=2 && index%5==4 {return WIZARD;}
    let r=random(10);
    if d==1 {
        if r<4 {return SPIDER;}
        if r<7 {return ZOMBIE;}
        return TROLL;
    }
    if r<3 {return SPIDER;}
    if r<5 {return ZOMBIE;}
    if r<8 {return TROLL;}
    return WIZARD;
}
fn dungeon_populate() {
    let d=dungeon_floor;
    let pt=endpoint_tmp;
    dungeon_enraged_adds=0;
    if dungeon_boss==2 {
        if !king_marks {king_marks=alloc(8*24);}
        bytes_fill(king_marks,0,8*24);king_fall=0;king_hits=0;dungeon_reserve=0;
        dungeon_spawn_unit(humans,KING,0,0,1);
        return 1;
    }
    if dungeon_boss==1 {
        let regents=1;
        if d>=9 {regents=as_min(3,1+d/6);}
        let i=0;
        while i<regents {
            let rx=(2*i-regents+1)*3500;
            dungeon_spawn_unit(humans+i,WIZARD,rx,-14000,1);
            i=i+1;
        }
        let escorts=4+humans*2;
        i=0;
        while i<escorts {
            let slot=dungeon_next_slot(humans+regents);
            if slot>=0 && dungeon_pick_spot(390,2100,10000*10000,1,pt) {
                let kind=TROLL;
                if i%3==0 {kind=SPIDER;}
                else if i%3==1 {kind=ZOMBIE;}
                dungeon_spawn_unit(slot,kind,load64(pt),load64(pt+8),0);
            }
            i=i+1;
        }
        dungeon_reserve=0;
        return 1;
    }
    let total=as_min(60,6+d*3+(humans-1)*(2+d/3));
    let initial=as_min(total,9+humans*2);
    dungeon_reserve=total-initial;
    let spawned_now=0;
    if d>=4 {
        let towers=1;if d>=5 {towers=2;}
        let t=0;
        while t<towers && spawned_now<initial {
            let slot=dungeon_next_slot(humans);
            if slot>=0 && dungeon_pick_spot(950,3300,12000*12000,1,pt) {
                dungeon_spawn_unit(slot,TOWER,load64(pt),load64(pt+8),0);
                spawned_now=spawned_now+1;
            }
            t=t+1;
        }
    }
    if d>=2 {
        let mages=as_min(4,1+(d-2)/2);
        let m=0;
        while m<mages && spawned_now<initial {
            let slot=dungeon_next_slot(humans);
            if slot>=0 && dungeon_pick_spot(390,2100,12000*12000,1,pt) {
                dungeon_spawn_unit(slot,WIZARD,load64(pt),load64(pt+8),0);
                spawned_now=spawned_now+1;
            }
            m=m+1;
        }
    }
    while spawned_now<initial {
        let slot=dungeon_next_slot(humans);
        if slot<0 {spawned_now=initial;}
        else {
            if dungeon_pick_spot(390,2100,12000*12000,1,pt) {
                dungeon_spawn_unit(slot,dungeon_enemy_kind(spawned_now,d),load64(pt),load64(pt+8),0);
            }
            spawned_now=spawned_now+1;
        }
    }
    return 1;
}
fn dungeon_spawn_pos(i,out) {
    if dungeon_boss==2 {
        let a=(2*i-humans+1)*62000/as_max(1,humans-1);
        let r=15800+(i%2)*1800;
        store64(out,render__sin(a)*r/1000000);
        store64(out+8,render__cos(a)*r/1000000);
        store64(out+16,-a);
        store64(out+24,angle_toward(4180,r));
        return 1;
    }
    let cols=as_min(4,humans-i/4*4);
    store64(out,(2*(i%4)-cols+1)*1200);
    store64(out+8,19000+i/4*2400);
    store64(out+16,0);
    store64(out+24,0);
    return 1;
}
fn dungeon_start() {
    if !dungeon_scratch {
        dungeon_scratch=alloc(8*fighter_bytes);
        dungeon_saved_hp=alloc(8*8);
    }
    dungeon_floor=1;wave=1;dungeon_total_kills=0;
    dungeon_cleared=0;dungeon_gate_ticks=0;dungeon_banner=180;spawn_in=60;
    king_fall=0;king_hits=0;dungeon_enraged_adds=0;
    dungeon_build_floor(1);
    dungeon_place_loot(1);
    let i=0;
    while i<humans {
        let pos=endpoint_tmp;
        dungeon_spawn_pos(i,pos);
        let sx=load64(pos);let sz=load64(pos+8);
        let p=init_fighter(i,WIZARD,1,player_build(i),sx,ground_y(sx,sz),sz,load64(pos+16));
        store64(p+LEVEL,1);store64(p+GOLD,25);store64(p+BOTTLES,2);
        equip_start(p);
        walk_world(p,0,0,0,6);bounds(p);
        i=i+1;
    }
    dungeon_populate();
    alive=enemies_left();
}
fn dungeon_restore_player(i,saved,x,z,yaw,pitch,hp_val,was_alive,is_descent) {
    let p=init_fighter(i,WIZARD,1,player_build(i),x,ground_y(x,z),z,yaw);
    if pitch {set_angles(p,yaw,pitch);}
    bytes_copy(p+BAG,saved+BAG,item_bytes*max_slots);
    bytes_copy(p+MAX_HP,saved+MAX_HP,88);
    store64(p+ROBE,load64(saved+ROBE));store64(p+HELMET,load64(saved+HELMET));
    store64(p+KILLS,load64(saved+KILLS));store64(p+BOTTLES,load64(saved+BOTTLES));
    let active=load64(saved+ACTIVE);
    if active>=1 && active<=max_slots && load64(bag(p,active)) {equip(p,active);}
    else {equip_start(p);}
    let n=1;
    while n<=max_slots {
        let slot=bag(p,n);store64(slot+LOADING,0);store64(slot+WAIT,0);
        if is_descent {
            store64(slot+POWER_CD,0);
            let k=load64(slot);
            if capacity(k) && k!=BOMB {store64(slot+AMMO,capacity(k));}
        }
        n=n+1;
    }
    if !player_present(i) {
        set_health(p,0);
    }else if was_alive {
        set_health(p,as_min(load64(p+MAX_HP),hp_val+35));
        set_mana(p,10000);
        if is_descent {store64(p+BOTTLES,load64(p+BOTTLES)+1);}
        actor_protect(i,90);
    }else {
        let pct=50;if is_descent {pct=60;}
        set_health(p,as_max(1,load64(p+MAX_HP)*pct/100));
        set_mana(p,10000);
        actor_protect(i,90);
    }
    walk_world(p,0,0,0,6);bounds(p);
    return p;
}
fn dungeon_revive_on_clear() {
    let q=living_ally();
    if !q {return 0;}
    let i=0;
    while i<humans {
        let p=actor(i);
        if player_present(i) && !living(p) {
            let saved=dungeon_scratch+i*fighter_bytes;
            bytes_copy(saved,p,fighter_bytes);
            let rx=(i%3-1)*1400;let rz=dungeon_gate_z+3200;
            if !clearance(rx,ground_y(rx,rz),rz,320,1800) {rx=game_x(q);rz=game_z(q);}
            dungeon_restore_player(i,saved,rx,rz,0,0,0,0,0);
        }
        i=i+1;
    }
    return 1;
}
fn dungeon_descend() {
    let i=0;
    while i<humans {
        let p=actor(i);
        store64(dungeon_saved_hp+i*8,health(p));
        bytes_copy(dungeon_scratch+i*fighter_bytes,p,fighter_bytes);
        i=i+1;
    }
    dungeon_floor=dungeon_floor+1;wave=dungeon_floor;
    dungeon_cleared=0;dungeon_gate_ticks=0;dungeon_banner=180;spawn_in=60;market_open=0;
    king_fall=0;king_hits=0;dungeon_enraged_adds=0;
    clear_impacts();actors_reset(0,0,0,1,0);
    bytes_fill(fighters,0,max_fighters*fighter_bytes);
    bytes_fill(tethers,0,max_fighters*cord_bytes);
    bytes_fill(shots,0,shot_max*shot_bytes);
    bytes_fill(explosions,0,explosion_max*explosion_bytes);explosion_next=0;
    dungeon_build_floor(dungeon_floor);
    dungeon_place_loot(dungeon_floor);
    i=0;
    while i<humans {
        let pos=endpoint_tmp;
        dungeon_spawn_pos(i,pos);
        let hp_val=load64(dungeon_saved_hp+i*8);
        let p=dungeon_restore_player(i,dungeon_scratch+i*fighter_bytes,
            load64(pos),load64(pos+8),load64(pos+16),load64(pos+24),hp_val,hp_val>0,1);
        if dungeon_boss==2 && player_present(i) {store64(p+MANA_BOOST,1800);}
        i=i+1;
    }
    dungeon_populate();
    alive=enemies_left();
    sounds=sounds|16|512;
}
fn dungeon_drop_boss_loot() {
    dungeon_try_loot(0,-10000,PLATE);
    dungeon_try_loot(-2400,-10000,HELM);
    dungeon_try_loot(2400,-10000,POTION);
    dungeon_try_loot(0,-7500,METHUSELAH);
}
fn dungeon_death(victim,source) {
    if team(victim)!=2 {return 0;}
    dungeon_total_kills=dungeon_total_kills+1;
    let kind=species(victim);
    let boss=kind==KING || load64(victim+BOSS);
    let xp=24;let coins=14;let fx=10;let fc=10;
    if kind==SPIDER {xp=18;coins=10;fx=8;fc=8;}
    else if kind==TROLL {xp=36;coins=22;fx=14;fc=14;}
    else if kind==TOWER {xp=50;coins=32;fx=16;fc=18;}
    else if kind==WIZARD {xp=48;coins=30;fx=18;fc=20;}
    if boss {xp=100;coins=85;fx=40;fc=40;}
    coins=coins+(dungeon_floor-1)*2;
    let i=0;
    while i<humans {
        let p=actor(i);
        if living(p) {
            let gx=xp;let gc=coins;
            if p==source {gx=gx+fx;gc=gc+fc;}
            gain_xp(p,gx,gc);
        }
        i=i+1;
    }
    let lx=as_clamp(game_x(victim),-25000,25000);
    let lz=as_clamp(game_z(victim),-25000,25000);
    if boss && kind!=KING {
        dungeon_try_loot(lx,lz,dungeon_gear_for(dungeon_floor,dungeon_total_kills));
        dungeon_try_loot(lx+1800,lz,POTION);
        dungeon_try_loot(lx-1800,lz,TONIC);
    }else if kind==WIZARD || kind==TOWER {
        if random(2)==0 {
            let item=POTION;if random(3)==0 {item=TONIC;}
            dungeon_try_loot(lx,lz,item);
        }
    }else if kind==TROLL {
        if random(4)==0 {
            let item=POTION;if random(3)==0 {item=HELM;}
            dungeon_try_loot(lx,lz,item);
        }
    }else if kind==SPIDER || kind==ZOMBIE {
        if random(10)==0 {dungeon_try_loot(lx,lz,POTION);}
    }
    return 1;
}
fn dungeon_rules() {
    if !living_ally() {result= -1;return 0;}
    if dungeon_banner {dungeon_banner=dungeon_banner-1;}
    if dungeon_boss==2 {
        if !living(sovereign()) {
            king_fall=king_fall+1;
            if king_fall==1 {bytes_fill(shots,0,shot_max*shot_bytes);sounds=sounds|262144;}
            if king_fall==48 {sounds=sounds|131072|64;}
            if king_fall==87 {sounds=sounds|131072|8192|4194304;burst(0,3200,0,0xffcd6c);}
            if king_fall<162 {return 0;}
            dungeon_drop_boss_loot();dungeon_boss=0;sounds=sounds|16;
        }else if dungeon_floor>=12 && !dungeon_enraged_adds && enraged() {
            dungeon_enraged_adds=1;
            let count=as_min(4,2+(dungeon_floor-12)/6);let j=0;
            while j<count {
                let slot=dungeon_next_slot(humans+1);
                if slot>=0 {
                    let sx=(j%2*2-1)*12000;let sz= -12000+(j/2)*4000;
                    let kind=TROLL;if j%2 {kind=SPIDER;}
                    dungeon_spawn_unit(slot,kind,sx,sz,0);
                    burst(sx,ground_y(sx,sz)+900,sz,0xff7433);
                }
                j=j+1;
            }
        }
    }
    if dungeon_biome==2 {
        let i=0;
        while i<max_fighters {
            let p=actor(i);
            if living(p) && !load64(p+HIDDEN) && species(p)!=KING {
                let px=game_x(p);let pz=game_z(p);let py=game_y(p);
                if ground_y(px,pz)<= -7*ledge && py<= -7*ledge+180 {
                    if frozen(p) {shatter_ice(p);}
                    if i<humans {
                        if !actor_immunity(i) {
                            hurt_player(p,0,8);actor_protect(i,12);
                            burst(px,py+300,pz,0xff6220);
                        }
                    }else if tick%12==0 {
                        hurt_player(p,0,8);
                    }
                }
            }
            i=i+1;
        }
    }
    if dungeon_reserve>0 {
        spawn_in=as_max(0,spawn_in-1);
        if !spawn_in && alive<as_min(mob_limit,12+humans*2) {
            let slot=dungeon_next_slot(humans);
            if slot>=0 && dungeon_pick_spot(390,2100,10000*10000,0,endpoint_tmp) {
                let rx=load64(endpoint_tmp);let rz=load64(endpoint_tmp+8);
                dungeon_spawn_unit(slot,dungeon_enemy_kind(dungeon_reserve,dungeon_floor),rx,rz,0);
                burst(rx,ground_y(rx,rz)+900,rz,0xff8b3d);
                dungeon_reserve=dungeon_reserve-1;
                alive=alive+1;
                spawn_in=as_max(35,95-dungeon_floor*6);
            }else {spawn_in=15;}
        }
    }
    if !alive && !dungeon_reserve {
        if !dungeon_cleared {
            dungeon_cleared=1;sounds=sounds|16;
            burst(0,ground_y(0,dungeon_gate_z)+1800,dungeon_gate_z,0x6efbff);
            dungeon_revive_on_clear();
            let i=0;
            while i<humans {
                let p=actor(i);
                if living(p) {notice(p,"Gate unsealed - descend!");}
                i=i+1;
            }
        }
        let living_count=0;let in_gate=0;let i=0;
        let gy=ground_y(0,dungeon_gate_z);
        while i<humans {
            let p=actor(i);
            if living(p) {
                living_count=living_count+1;
                if game_y(p)>=gy-600 && game_y(p)<gy+2500 && dist2(game_x(p),game_z(p)-dungeon_gate_z)<3500*3500 {
                    in_gate=in_gate+1;
                }
            }
            i=i+1;
        }
        if in_gate && in_gate==living_count {dungeon_gate_ticks=dungeon_gate_ticks+3;}
        else if in_gate {dungeon_gate_ticks=dungeon_gate_ticks+1;}
        else {dungeon_gate_ticks=as_max(0,dungeon_gate_ticks-2);}
        if dungeon_gate_ticks>=dungeon_gate_goal {dungeon_descend();}
    }
    return 1;
}
