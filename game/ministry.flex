// The Ministry: sculpted 9-wing two-storey wizard palace (95m x 95m x 16m bounds).
// Headless-safe: no rendering imports. Coordinates are cell indices (1m each).

// Non-rectangular exterior half-width in cells for a given Z row (-47..47).
fn ministry_half_x(z) {
    let b=game_abs(z);
    if b>47 {return -1;}
    if b<=17 {return 47;}
    if b<=21 {return 64-b;}
    if b<=28 {return 37;}
    if b<=37 {return 65-b;}
    if b<=43 {return 23;}
    return 66-b;
}

fn ministry_inside(x,z) {
    let h=ministry_half_x(z);
    return h>=0 && game_abs(x)<=h;
}

fn ministry_border(x,z) {
    if ministry_inside(x,z) {return 0;}
    let dz= -1;
    while dz<=1 {
        let dx= -1;
        while dx<=1 {
            if (dx || dz) && ministry_inside(x+dx,z+dz) {return 1;}
            dx=dx+1;
        }
        dz=dz+1;
    }
    return 0;
}

// Emit merged outer boundary solids for all narrowed rows (half_x < 47).
fn ministry_outer_solids(floor_y) {
    let z= -47;
    while z<=47 {
        let h=ministry_half_x(z);
        let z_end=z;
        while z_end<47 && ministry_half_x(z_end+1)==h {z_end=z_end+1;}
        if h>=0 && h<47 {
            let edge=h*1000+500;
            let lz=z*1000-500;
            let rz=z_end*1000+500;
            game_solid(solids,-51000,floor_y,lz,-edge,30000,rz);
            game_solid(solids,edge,floor_y,lz,51000,30000,rz);
        }
        z=z_end+1;
    }
}

fn ministry_stair_hole(x,z) {
    let a=game_abs(x);let b=game_abs(z);
    if a>=12 && a<=14 && b>=25 && b<=32 {return 1;}
    if a>=26 && a<=28 && b>=9 && b<=16 {return 1;}
    return 0;
}

// Nine distinct architectural zones shared by layout, art and radar HUD.
fn ministry_zone(x,z) {
    if z<= -33 {return 7;}
    if z>=33 {return 8;}
    if game_abs(x)<=15 && game_abs(z)<=32 {return 0;}
    if x<= -16 && game_abs(z)<=16 {return 1;}
    if x>=16 && game_abs(z)<=16 {return 2;}
    if x<= -16 && z<= -17 {return 3;}
    if x<= -16 && z>=17 {return 4;}
    if x>=16 && z<= -17 {return 5;}
    return 6;
}

// Single source of truth for all 16 collapsible upper deck footprints.
fn ministry_collapsible(x,z) {
    let a=game_abs(x);let b=game_abs(z);
    // Sky-Viaducts (pillars 0..3).
    if a>=1 && a<=10 && ((b>=19 && b<=23) || (a<=3 && (b==18 || b==24))) {return 1;}
    if x==0 && b>=18 && b<=24 {return 1;}
    // West Courtroom Curved Galleries (4,5) & East Mysteries Curved Lofts (6,7).
    if a>=30 && a<=43 && b>=8 && b<=15 && ministry_inside(x,z) && (a-33)*(a-33)+b*b>=68 {return 1;}
    // Four Outer Chamfered Corner Suites (8,10,12,14).
    if a>=26 && a<=36 && b>=26 && b<=36 && ministry_inside(x,z) {return 1;}
    // Four Inner Mezzanine Lofts (9,11,13,15).
    if a>=17 && a<=22 && b>=17 && b<=22 {return 1;}
    return 0;
}

fn ministry_col(x,z,height) {
    let y=0;
    while y<height {
        put_cell(x,y,z,ROCK);
        y=y+1;
    }
}

// Guarded ground-floor wall builder. Never places y==2 beneath any
// collapsible upper deck or inside any staircase opening.
// mode: 0 = solid (y=0..2), 1 = firing window (y=0,2), 2 = open doorway,
//       3 = low cover (y=0), 4 = half wall (y=0..1).
fn ministry_wall(x,z,k,mode) {
    if mode==2 || !ministry_inside(x,z) || ministry_stair_hole(x,z) {return 0;}
    if mode==3 {put_cell(x,0,z,k);return 1;}
    if mode==4 {put_cell(x,0,z,k);put_cell(x,1,z,k);return 1;}
    if ministry_collapsible(x,z) {return 0;}
    if mode==1 {
        put_cell(x,0,z,k);
        put_cell(x,2,z,k);
        return 1;
    }
    put_cell(x,0,z,k);
    put_cell(x,1,z,k);
    put_cell(x,2,z,k);
    return 1;
}

fn ministry_desk(x,z,k) {
    put_cell(x,0,z,k);
    put_cell(x,1,z,k);
}

fn put_deck(x,z,k,joint) {
    if !ministry_inside(x,z) || ministry_stair_hole(x,z) {return 0;}
    let tile=put_cell(x,3,z,k);
    if tile {
        if vault_supports && joint {store8(tile+2,255);}
        else {store8(tile+2,4);}
    }
    return tile;
}

// Only place upper-storey masonry on non-joint deck tiles so nothing
// loses support on initial rebuild.
fn put_upper(x,y,z,k) {
    if y<4 || y>=7 || !ministry_inside(x,z) {return 0;}
    let d=site(x,3,z);
    if !load8(d) || load8(d+2)==255 {return 0;}
    return put_cell(x,y,z,k);
}

fn ministry_bind_pillars() {
    pillars=ministry_pillars;pillar_count=16;
    bytes_fill(pillar_index,0,10201*8);collapsing=0;slab_count=0;loose_count=0;landing_tick= -100;
    // Four timber Sky-Viaduct piers (100 hp, 27-tick warning grace).
    pillar_bind(0,5,21,3);pillar_bind(1,-5,21,3);
    pillar_bind(2,5,-21,3);pillar_bind(3,-5,-21,3);
    // West Courtroom Curved Galleries (4,5) & East Mysteries Curved Lofts (6,7).
    pillar_bind(4,-36,-11,4);pillar_bind(5,-36,11,4);
    pillar_bind(6,36,-11,4);pillar_bind(7,36,11,4);
    // Four Outer Chamfered Corner Suites (8,10,12,14) & Four Inner Mezzanines (9,11,13,15).
    pillar_bind(8,-30,-30,4);pillar_bind(9,-19,-19,4);
    pillar_bind(10,-30,30,4);pillar_bind(11,-19,19,4);
    pillar_bind(12,30,-30,4);pillar_bind(13,19,-19,4);
    pillar_bind(14,30,30,4);pillar_bind(15,19,19,4);
}

// Phase 1: Permanent structural columns (y=0..3 ROCK, select soaring y=0..6 piers).
fn ministry_columns() {
    let sx= -1;
    while sx<=1 {
        let sz= -1;
        while sz<=1 {
            // Eight monumental Octagonal Rotunda piers (y=0..6).
            ministry_col(sx*5,sz*12,7);
            ministry_col(sx*12,sz*5,7);
            // Inner N-S Spine columns (keep inner stair top landing |x| in [12..14], |z|=24 open).
            ministry_col(sx*12,sz*15,4);
            ministry_col(sx*15,sz*15,4);
            ministry_col(sx*12,sz*18,7);
            ministry_col(sx*15,sz*20,4);
            ministry_col(sx*15,sz*24,7);
            // E-W Central Connectors.
            ministry_col(sx*16,sz*5,4);
            ministry_col(sx*20,sz*5,4);
            ministry_col(sx*24,sz*5,7);
            ministry_col(sx*28,sz*5,4);
            // Quadrant N-S Spine (a==24).
            ministry_col(sx*24,sz*8,4);
            ministry_col(sx*24,sz*12,4);
            ministry_col(sx*24,sz*16,4);
            ministry_col(sx*24,sz*20,4);
            ministry_col(sx*24,sz*24,4);
            ministry_col(sx*24,sz*30,4);
            ministry_col(sx*24,sz*36,4);
            // Quadrant E-W Spine (b==24).
            ministry_col(sx*20,sz*24,4);
            ministry_col(sx*30,sz*24,4);
            ministry_col(sx*36,sz*24,7);
            // West Judge's & East Observatory balconies.
            ministry_col(sx*41,sz*5,4);
            ministry_col(sx*44,sz*5,4);
            // North & South Sanctum Gatehouse monumental piers.
            ministry_col(sx*7,sz*35,7);
            ministry_col(sx*16,sz*35,7);
            ministry_col(sx*7,sz*41,7);
            ministry_col(sx*16,sz*41,7);
            sz=sz+2;
        }
        ministry_col(sx*44,0,7);
        sx=sx+2;
    }
}

// Phase 2: Distinct ground-floor rooms, curved/diagonal walls, portals and corridors.
fn ministry_rooms() {
    let sx= -1;
    while sx<=1 {
        let sz= -1;
        while sz<=1 {
            // Zone 0: Central Octagonal Rotunda walls & diagonal faces (wide 5m cardinal portals).
            ministry_wall(sx*3,sz*12,BRICK,0);
            ministry_wall(sx*4,sz*12,BRICK,1);
            ministry_wall(sx*12,sz*3,BRICK,0);
            ministry_wall(sx*12,sz*4,BRICK,1);
            // Diagonal 45-degree faces along a+b==17 (2m diagonal doorways at a=8,9).
            ministry_wall(sx*6,sz*11,BRICK,0);
            ministry_wall(sx*7,sz*10,BRICK,1);
            ministry_wall(sx*10,sz*7,BRICK,1);
            ministry_wall(sx*11,sz*6,BRICK,0);
            sz=sz+2;
        }
        sx=sx+2;
    }

    // Zones 7 & 8: North & South Sanctum Gatehouses with enclosed flanking Guard Rooms.
    let side= -1;
    while side<=1 {
        let s= -1;
        while s<=1 {
            let x=8;
            while x<=15 {
                if x<=10 || x>=15 {
                    let m=0;if x==9 || x==10 {m=1;}
                    ministry_wall(s*x,side*35,BRICK,m);
                }
                if x<=10 || x>=13 {
                    let m=0;if x==9 {m=1;}
                    ministry_wall(s*x,side*41,BRICK,m);
                }
                x=x+1;
            }
            let z=36;
            while z<=40 {
                let mw=0;if z==38 || z==39 {mw=1;}
                ministry_wall(s*8,side*z,BRICK,mw);
                if z!=37 && z!=38 {ministry_wall(s*15,side*z,BRICK,0);}
                z=z+1;
            }
            // Ceremonial plinths framing the open Flag & Duel Court (|x|<=6).
            put_cell(s*5,0,side*41,ROCK);
            put_cell(s*5,1,side*41,ROCK);
            put_cell(s*8,0,side*27,BRICK);
            s=s+2;
        }
        let cx= -2;
        while cx<=2 {put_cell(cx,0,side*31,WOOD);cx=cx+1;}
        // Wing transition walls along |z|==16 separating Courtroom & Mysteries from corners.
        let wx=18;
        while wx<=42 {
            if !(wx>=25 && wx<=29) && !(wx>=20 && wx<=22) && !(wx>=34 && wx<=36) {
                let m=0;
                if wx==19 || wx==31 || wx==32 || wx==38 || wx==39 {m=1;}
                ministry_wall(-wx,side*16,BRICK,m);
                ministry_wall(wx,side*16,BRICK,m);
            }
            wx=wx+1;
        }
        side=side+2;
    }

    // Zone 1: West Wizengamot Courtroom — Accused's Duel Pit ring & Judge's Rostrum wall.
    let dx= -7;
    while dx<=7 {
        let dz= -7;
        while dz<=7 {
            let r2=dx*dx+dz*dz;
            if r2>=25 && r2<=38 && game_abs(dx)>1 && game_abs(dz)>1 {
                ministry_wall(-33+dx,dz,ROCK,3);
            }
            dz=dz+1;
        }
        dx=dx+1;
    }
    let jz= -5;
    while jz<=5 {
        if jz!= -1 && jz!=1 {ministry_wall(-45,jz,ROCK,0);}
        else {ministry_wall(-45,jz,ROCK,1);}
        jz=jz+1;
    }

    // Zone 2: East Department of Mysteries — Circular Time-Room Wall (6 wide arches)
    // and staggered Prophecy Rack Corridors (x in [18..22], |z| in [2..14]).
    dx= -7;
    while dx<=7 {
        let dz= -7;
        while dz<=7 {
            let r2=dx*dx+dz*dz;
            if r2>=32 && r2<=46 {
                let x=33+dx;let z=dz;
                let portal=(x<=27 && game_abs(z)<=1) || (x>=39 && game_abs(z)<=1) ||
                    (game_abs(dx)<=1 && z!=0) || (x<=29 && game_abs(z)>=4);
                if !portal {ministry_wall(x,z,BRICK,0);}
            }
            dz=dz+1;
        }
        dx=dx+1;
    }
    let ps= -1;
    while ps<=1 {
        ministry_wall(18,ps*3,BRICK,0);ministry_wall(18,ps*4,BRICK,0);
        ministry_wall(18,ps*8,BRICK,0);ministry_wall(18,ps*9,BRICK,0);
        ministry_wall(20,ps*5,BRICK,0);ministry_wall(20,ps*6,BRICK,0);
        ministry_wall(20,ps*11,BRICK,0);ministry_wall(20,ps*12,BRICK,0);
        ministry_wall(22,ps*3,BRICK,0);ministry_wall(22,ps*4,BRICK,0);
        ministry_wall(22,ps*9,BRICK,0);ministry_wall(22,ps*10,BRICK,0);
        ministry_wall(22,ps*13,BRICK,0);
        ps=ps+2;
    }

    // Zone 3: NW Ministerial Office Labyrinth (enclosed Audit Chamber + Filing Maze).
    let x= -24;
    while x<= -16 {
        if x!= -20 && x!= -19 {
            let m=0;if x== -22 {m=1;}
            ministry_wall(x,-34,BRICK,m);
            ministry_wall(x,-25,BRICK,m);
        }
        x=x+1;
    }
    let z= -33;
    while z<= -26 {
        if z!= -30 && z!= -29 {
            let m=0;if z== -32 || z== -27 {m=1;}
            ministry_wall(-16,z,BRICK,m);
        }
        if z!= -31 && z!= -30 {
            let m=0;if z== -28 {m=1;}
            ministry_wall(-24,z,BRICK,m);
        }
        z=z+1;
    }
    // Spine wall on z==-24 with doorways at -32..-31, -26..-25, -20..-19.
    x= -36;
    while x<= -16 {
        if !(x>= -32 && x<= -31) && !(x>= -26 && x<= -25) && !(x>= -20 && x<= -19) {
            let m=0;if x== -34 || x== -28 || x== -22 {m=1;}
            ministry_wall(x,-24,BRICK,m);
        }
        x=x+1;
    }
    // Records & Filing Corridor partitions in open bay x in [-36..-25], z in [-23..-17].
    ministry_wall(-28,-22,BRICK,0);ministry_wall(-28,-21,BRICK,0);ministry_wall(-28,-20,BRICK,1);
    ministry_wall(-33,-20,BRICK,0);ministry_wall(-33,-19,BRICK,1);ministry_wall(-33,-18,BRICK,0);
    // NW spine wall on x==-24 (z in [-23..-17]).
    z= -23;
    while z<= -17 {
        if z!= -20 && z!= -19 {
            let m=0;if z== -22 {m=1;}
            ministry_wall(-24,z,BRICK,m);
        }
        z=z+1;
    }

    // Zone 4: SW Auror Detention Vaults (fortified holding cellblock).
    x= -23;
    while x<= -17 {
        if x!= -20 && x!= -19 {ministry_wall(x,26,BRICK,1);ministry_wall(x,34,BRICK,0);}
        if x!= -21 && x!= -20 {ministry_wall(x,30,BRICK,1);}
        x=x+1;
    }
    z=26;
    while z<=34 {
        if z==26 || z==30 || z==34 {ministry_wall(-23,z,ROCK,0);ministry_wall(-17,z,ROCK,0);}
        else if z!=28 && z!=32 {
            ministry_wall(-23,z,BRICK,1);
            ministry_wall(-17,z,BRICK,1);
        }
        z=z+1;
    }
    // Outer detention cells along z==24 and x==-30.
    x= -36;
    while x<= -25 {
        if x!= -34 && x!= -33 && x!= -28 && x!= -27 {
            ministry_wall(x,24,BRICK,1);
        }
        x=x+1;
    }
    z=18;
    while z<=23 {
        if z!=20 && z!=21 {ministry_wall(-30,z,ROCK,0);}
        z=z+1;
    }

    // Zone 5: NE Grand Arcane Library — Herringbone wooden bookshelf maze & sandstone arcade.
    ministry_wall(18,-33,WOOD,0);ministry_wall(19,-32,WOOD,0);
    ministry_wall(20,-31,WOOD,0);ministry_wall(21,-30,WOOD,0);
    ministry_wall(17,-28,WOOD,0);ministry_wall(18,-27,WOOD,0);
    ministry_wall(19,-26,WOOD,0);ministry_wall(20,-25,WOOD,0);
    // Flanking sandstone piers framing the diagonal stacks.
    ministry_wall(17,-33,BRICK,0);ministry_wall(22,-30,BRICK,0);
    ministry_wall(21,-25,BRICK,0);
    // Staggered parallel oak stacks in open bay x in [26..35], z in [-22..-18].
    let bx=27;
    while bx<=35 {
        if bx!=30 && bx!=31 {
            ministry_wall(bx,-22,WOOD,0);
            ministry_wall(bx,-21,WOOD,0);
        }
        if bx!=29 && bx!=33 {
            ministry_wall(bx,-19,WOOD,0);
            ministry_wall(bx,-18,WOOD,0);
        }
        bx=bx+1;
    }
    // Sandstone arcade walls along z==-24 and x==24 with wide 3m arched portals.
    x=17;
    while x<=36 {
        if !(x>=19 && x<=21) && !(x>=27 && x<=29) && !(x>=33 && x<=35) {
            ministry_wall(x,-24,BRICK,0);
        }
        x=x+1;
    }
    z= -34;
    while z<= -18 {
        if !(z>= -31 && z<= -29) && !(z>= -21 && z<= -19) {
            ministry_wall(24,z,BRICK,0);
        }
        z=z+1;
    }

    // Zone 6: SE Crystal Conservatory — Open-arch botanical cloister & diagonal pergola.
    let cx=17;
    while cx<=35 {
        if cx%4==1 {ministry_wall(cx,24,ROCK,0);}
        else if cx%4==2 {ministry_wall(cx,24,BRICK,1);}
        cx=cx+1;
    }
    let cz=18;
    while cz<=34 {
        if cz%4==2 {ministry_wall(24,cz,ROCK,0);}
        else if cz%4==3 && cz!=27 && cz!=31 {ministry_wall(24,cz,BRICK,1);}
        cz=cz+1;
    }
    // Stepped diagonal garden pergola screen along x+z==48 with wide openings.
    let px=17;
    while px<=23 {
        let pz=48-px;
        if px==17 || px==20 || px==23 {ministry_wall(px,pz,BRICK,0);}
        px=px+1;
    }
    px=26;
    while px<=31 {
        let pz=48-px;
        if px==26 || px==29 {ministry_wall(px,pz,BRICK,0);}
        px=px+1;
    }
}

// Phase 3: Ground furniture (strictly y=0..1 under collapsible zones), Fountain, Canal & Ice.
fn ministry_furnish() {
    // Central 9x9 octagonal Fountain basin & 3x3 plinth.
    let x= -4;
    while x<=4 {
        let z= -4;
        while z<=4 {
            let a=game_abs(x);let b=game_abs(z);
            if !(a<=1 && b<=1) && (a+b<=6) {put_cell(x,0,z,WATER);}
            z=z+1;
        }
        x=x+1;
    }
    x= -1;
    while x<=1 {
        let z= -1;
        while z<=1 {put_cell(x,0,z,ROCK);z=z+1;}
        x=x+1;
    }
    put_cell(0,1,0,ROCK);put_cell(0,2,0,ROCK);
    // Four corner lamp plinths around the Fountain plaza.
    let s= -1;
    while s<=1 {
        let sz= -1;
        while sz<=1 {
            put_cell(s*6,0,sz*6,ROCK);put_cell(s*6,1,sz*6,ROCK);
            sz=sz+2;
        }
        s=s+2;
    }

    // West Wizengamot Courtroom witness dais, docks, judge bench & tiered benches (y=0..1).
    put_cell(-33,0,0,ROCK);
    put_cell(-33,0,-2,WOOD);put_cell(-33,0,2,WOOD);
    let bz= -3;
    while bz<=3 {put_cell(-42,0,bz,WOOD);bz=bz+1;}
    let side= -1;
    while side<=1 {
        let bx= -41;
        while bx<= -32 {
            if bx!= -36 {
                put_cell(bx,0,side*9,WOOD);
                if bx%2==0 {put_cell(bx,0,side*13,WOOD);put_cell(bx,1,side*13,WOOD);}
            }
            bx=bx+1;
        }
        side=side+2;
    }

    // East Department of Mysteries Astrolabe pedestal & prophecy tables (y=0..1).
    put_cell(33,0,0,ROCK);put_cell(33,1,0,ROCK);
    put_cell(32,0,0,ROCK);put_cell(34,0,0,ROCK);
    put_cell(33,0,-1,ROCK);put_cell(33,0,1,ROCK);
    side= -1;
    while side<=1 {
        ministry_desk(33,side*10,WOOD);
        ministry_desk(39,side*11,WOOD);
        ministry_desk(41,side*13,WOOD);
        side=side+2;
    }

    // NW Ministerial Office mahogany desks & cubicles (y=0..1).
    ministry_desk(-29,-28,WOOD);ministry_desk(-28,-28,BRICK);
    ministry_desk(-33,-31,WOOD);ministry_desk(-32,-31,WOOD);
    ministry_desk(-21,-29,WOOD);ministry_desk(-18,-31,WOOD);
    ministry_desk(-20,-20,WOOD);ministry_desk(-21,-20,BRICK);

    // SW Auror Detention Strongroom weapon benches & ironstone crates (y=0..1).
    ministry_desk(-28,28,ROCK);ministry_desk(-33,32,ROCK);
    put_cell(-27,0,32,WOOD);put_cell(-28,0,32,WOOD);
    put_cell(-34,0,28,WOOD);put_cell(-34,1,28,ROCK);
    put_cell(-20,0,20,ROCK);put_cell(-21,0,20,WOOD);

    // NE Grand Arcane Library octagonal reading tables (y=0..1).
    put_cell(28,0,-28,WOOD);put_cell(29,0,-28,WOOD);
    put_cell(33,0,-32,WOOD);put_cell(32,0,-32,WOOD);
    put_cell(20,0,-20,WOOD);put_cell(21,0,-20,WOOD);

    // SE Crystal Conservatory winding diagonal turquoise canal (stone bridges at (21,29) & (28,22)).
    let k=0;
    while k<=14 {
        let cx=17+k;let cz=32-k;
        if cx<=31 && cz>=18 {
            let bridge=(cx==21 && cz==28) || (cx==22 && cz==27) || (cx==27 && cz==22) || (cx==28 && cz==21);
            if !bridge && !(cx==24 && cz==24) && !load8(site(cx,0,cz)) {
                put_cell(cx,0,cz,WATER);
                if cx+1<=35 && !load8(site(cx+1,0,cz)) {put_cell(cx+1,0,cz,WATER);}
            }
        }
        k=k+1;
    }
    // Branch pool near the SE corner suite (avoiding pillar(14)=(30,30)).
    let px=29;
    while px<=33 {
        let pz=29;
        while pz<=32 {
            if !(px==30 && pz==30) && !(px==32 && pz==30) && !(px==30 && pz==32) &&
               (px+pz>=59 && px+pz<=64) && !load8(site(px,0,pz)) {
                put_cell(px,0,pz,WATER);
            }
            pz=pz+1;
        }
        px=px+1;
    }
    // Sparkling ice crystal sculptures & botanical planters.
    put_cell(19,0,32,ICE);put_cell(19,1,32,ICE);
    put_cell(33,0,20,ICE);put_cell(33,1,20,ICE);
    put_cell(27,0,27,ICE);
    put_cell(18,0,21,WOOD);put_cell(21,0,18,WOOD);
    put_cell(27,0,33,WOOD);put_cell(34,0,27,WOOD);

    // Floo promenade benches along flat outer apse walls (|x|==44, |z|=7,14).
    side= -1;
    while side<=1 {
        let sz= -1;
        while sz<=1 {
            put_cell(side*44,0,sz*14,WOOD);
            sz=sz+2;
        }
        side=side+2;
    }
}

// Phase 4: Upper floor decks (y=3, loss=4) & single-cell expansion joints (loss=255).
fn ministry_decks() {
    // 4a. Permanent Upper Spine.
    let z= -36;
    while z<=36 {
        let b=game_abs(z);
        let x= -45;
        while x<=45 {
            let a=game_abs(x);
            let m=as_max(a,b);
            let oct=m>=8 && m<=13 && a+b>=12 && a+b<=19;
            let inner_ns=a>=12 && a<=15 && b>=13 && b<=24;
            let ew_conn=(a>=14 && a<=28 && b>=4 && b<=7) || (a>=26 && a<=28 && b==8);
            let quad_ew=a>=16 && a<=36 && b==24;
            let quad_ns=a==24 && b>=8 && b<=36;
            let end_bal=a>=41 && a<=45 && b<=6;
            if oct || inner_ns || ew_conn || quad_ew || quad_ns || end_bal {
                put_deck(x,z,DECK,0);
            }
            x=x+1;
        }
        z=z+1;
    }

    // 4b. Collapsible Modules & Single-Cell Expansion Joints.
    let side= -1;
    while side<=1 {
        let sz= -1;
        while sz<=1 {
            // Sky-Viaducts (0..3) + mid-joints (x==0) + end-joints (a==11).
            let vz=18;
            while vz<=24 {
                let vx=0;
                while vx<=11 {
                    let in_br=vx<=10 && ((vz>=19 && vz<=23) || (vx<=3 && (vz==18 || vz==24)));
                    if in_br {
                        put_deck(side*vx,sz*vz,BRIDGE,vx==0);
                    }else if vx==11 && vz>=19 && vz<=23 {
                        put_deck(side*vx,sz*vz,DECK,1);
                    }
                    vx=vx+1;
                }
                vz=vz+1;
            }
            // West Courtroom Curved Galleries (4,5) & East Mysteries Curved Lofts (6,7).
            let gz=8;
            while gz<=15 {
                let gx=30;
                while gx<=43 {
                    if (gx-33)*(gx-33)+gz*gz>=68 {put_deck(side*gx,sz*gz,DECK,0);}
                    gx=gx+1;
                }
                gz=gz+1;
            }
            put_deck(side*29,sz*8,DECK,1);
            put_deck(side*41,sz*7,DECK,1);
            put_deck(side*42,sz*7,DECK,1);
            put_deck(side*43,sz*7,DECK,1);

            // Outer Chamfered Corner Suites (8,10,12,14).
            let cz=26;
            while cz<=36 {
                let cx=26;
                while cx<=36 {
                    put_deck(side*cx,sz*cz,DECK,0);
                    cx=cx+1;
                }
                put_deck(side*25,sz*cz,DECK,1);
                cz=cz+1;
            }
            let cx=25;
            while cx<=36 {
                put_deck(side*cx,sz*25,DECK,1);
                cx=cx+1;
            }

            // Inner Mezzanine Lofts (9,11,13,15).
            let mz=17;
            while mz<=22 {
                let mx=17;
                while mx<=22 {
                    put_deck(side*mx,sz*mz,DECK,0);
                    mx=mx+1;
                }
                put_deck(side*16,sz*mz,DECK,1);
                put_deck(side*23,sz*mz,DECK,1);
                mz=mz+1;
            }
            let mx=16;
            while mx<=23 {
                put_deck(side*mx,sz*23,DECK,1);
                mx=mx+1;
            }
            sz=sz+2;
        }
        side=side+2;
    }
}

// Phase 5: Upper-storey enclosed rooms, windowed viaduct corridors, arches & balustrades.
fn ministry_upper_rooms() {
    let side= -1;
    while side<=1 {
        let sz= -1;
        while sz<=1 {
            // Sky-Viaduct arched window corridors (fall with pillars 0..3).
            let vx=1;
            while vx<=10 {
                if vx==2 || vx==5 || vx==8 || vx==10 {
                    put_upper(side*vx,4,sz*19,BRICK);
                    put_upper(side*vx,4,sz*23,BRICK);
                }
                put_upper(side*vx,5,sz*19,BRICK);
                put_upper(side*vx,5,sz*23,BRICK);
                vx=vx+1;
            }
            // Central Octagonal Ring balustrades.
            put_upper(side*4,4,sz*8,BRICK);
            put_upper(side*8,4,sz*4,BRICK);
            put_upper(side*6,4,sz*6,BRICK);
            // West Courtroom Curved Galleries (4,5) & East Mysteries Lofts (6,7).
            put_upper(side*30,4,sz*9,BRICK);
            put_upper(side*30,4,sz*11,BRICK);
            put_upper(side*34,4,sz*9,BRICK);
            put_upper(side*38,4,sz*8,BRICK);
            if side<0 {
                put_upper(-34,4,sz*13,WOOD);
                put_upper(-38,4,sz*13,WOOD);
            }else {
                put_upper(34,4,sz*13,BRICK);put_upper(34,5,sz*13,BRICK);
                put_upper(39,4,sz*12,BRICK);put_upper(39,5,sz*12,BRICK);
            }
            sz=sz+2;
        }
        // West Judge's Balcony & East Observatory arched backdrops (y=4..6).
        let ez= -4;
        while ez<=4 {
            if game_abs(ez)==2 || game_abs(ez)==4 {
                put_upper(side*45,4,ez,ROCK);
                put_upper(side*45,5,ez,ROCK);
                put_upper(side*45,6,ez,ROCK);
            }else if ez==0 {
                put_upper(side*45,4,0,BRICK);
                put_upper(side*45,5,0,BRICK);
            }else {
                put_upper(side*45,6,ez,ROCK);
            }
            ez=ez+1;
        }
        side=side+2;
    }

    // NW Upper Executive Suite (pillar 8): enclosed upper room + desk.
    let i=26;
    while i<=34 {
        if i!=29 && i!=30 {
            put_upper(-26,4,-i,BRICK);
            if i!=27 && i!=32 {put_upper(-26,5,-i,BRICK);}
        }
        if i<=33 && i!=28 && i!=29 {
            put_upper(-i,4,-26,BRICK);
            if i!=31 {put_upper(-i,5,-26,BRICK);}
        }
        i=i+1;
    }
    put_upper(-31,4,-31,WOOD);

    // SW Upper Warden's Bastion (pillar 10): crenellated fortress walls.
    i=26;
    while i<=34 {
        if i!=29 && i!=30 {
            put_upper(-26,4,i,ROCK);
            if i%2==0 {put_upper(-26,5,i,BRICK);}
        }
        if i<=33 && i!=28 && i!=29 {
            put_upper(-i,4,26,ROCK);
            if i%2==1 {put_upper(-i,5,26,BRICK);}
        }
        i=i+1;
    }
    put_upper(-33,4,28,WOOD);

    // NE Upper Restricted Library Loft (pillar 12): tall walnut stacks & arches.
    i=26;
    while i<=33 {
        if i==26 || i==30 || i==33 {
            put_upper(26,4,-i,BRICK);
            put_upper(26,5,-i,BRICK);
        }
        if i==27 || i==28 || i==31 || i==32 {
            put_upper(i,4,-26,WOOD);
            put_upper(i,5,-26,WOOD);
        }
        i=i+1;
    }
    put_upper(29,4,-32,WOOD);put_upper(32,4,-28,WOOD);

    // SE Upper Hanging Garden Terrace (pillar 14): verdigris arches & crystal planters.
    i=26;
    while i<=33 {
        if i==26 || i==29 || i==33 {
            put_upper(26,4,i,ROCK);
            put_upper(26,5,i,BRICK);
            put_upper(i,4,26,ROCK);
            put_upper(i,5,26,BRICK);
        }
        i=i+1;
    }
    put_upper(28,4,29,WOOD);put_upper(32,4,28,ICE);

    // Four Inner Mezzanine Lofts (pillars 9,11,13,15): themed overlook furniture.
    put_upper(-17,4,-18,BRICK);put_upper(-17,4,-21,BRICK);put_upper(-20,4,-20,WOOD);
    put_upper(-17,4,18,ROCK);put_upper(-17,4,21,ROCK);put_upper(-20,4,20,WOOD);
    put_upper(17,4,-18,WOOD);put_upper(17,4,-21,WOOD);put_upper(20,4,-20,WOOD);
    put_upper(17,4,18,BRICK);put_upper(17,4,21,ICE);put_upper(20,4,20,WOOD);
}

// Phase 6: Place load-bearing pillars and bind all 16 structural members.
fn ministry_pillars_place() {
    let sx= -1;
    while sx<=1 {
        let sz= -1;
        while sz<=1 {
            let y=0;
            while y<3 {put_cell(sx*5,y,sz*21,PIER);y=y+1;}
            y=0;
            while y<4 {
                put_cell(sx*36,y,sz*11,ROCK);
                put_cell(sx*30,y,sz*30,ROCK);
                put_cell(sx*19,y,sz*19,ROCK);
                y=y+1;
            }
            sz=sz+2;
        }
        sx=sx+2;
    }
    if vault_supports {ministry_bind_pillars();}
}

fn ministry_generate() {
    ministry_columns();
    ministry_rooms();
    ministry_furnish();
    ministry_decks();
    ministry_upper_rooms();
    ministry_pillars_place();
}
