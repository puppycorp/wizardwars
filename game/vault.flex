import "state.flex";
import "stairs.flex";

// Two mirrored screens divide the spawn courts from the central hall.
// The piers carry the archways even if the brick infill is blown away.
fn vault_bay(x,z,pier,door) {
    let k=BRICK;
    if pier {k=ROCK;}
    let y=0;
    if door {y=4;}
    let height=6;
    if vault_upstairs {
        height=4;
        if door {return 0;}
        let a=game_abs(x);let b=game_abs(z);
        if (b==5 && (a==2 || a==14)) || (a==8 && (b==2 || b==9 || b==13 || b==17)) {height=7;}
    }
    while y<height {
        put_cell(x,y,z,k);
        y=y+1;
    }
}
fn vault_generate() {
    let side= -1;
    while side<=1 {
        let x= -14;
        while x<=14 {
            let a=game_abs(x);
            if a!=8 {
                vault_bay(x,side*5,a==2 || a==6 || a==14,a>=3 && a<=5);
            }
            x=x+1;
        }
        // The galleries meet the hall and both spawn courts. Stay on
        // the outer edge to slip past the screens without firing a shot.
        let z= -17;
        while z<=17 {
            let a=game_abs(z);
            let gate=11;if vault_upstairs {gate=15;}
            vault_bay(side*8,z,a==2 || a==5 || a==9 || a==13 || a==17,
                a<2 || game_abs(a-gate)<=1);
            z=z+1;
        }
        // Freestanding cover in the outer galleries.
        vault_bay(13,side*11,1,0);vault_bay(-13,side*11,1,0);
        side=side+2;
    }
    if vault_upstairs {vault_gallery();}
}
// The two half-galleries sit on the old walls. The exposed bridge crosses
// the open well on two independent piers. Each span transfers its weight
// through the fracture lattice, including the masonry above each opening.
fn vault_gallery() {
    let x= -14;
    while x<=14 {
        let z= -13;
        while z<=13 {
            let a=game_abs(x);let b=game_abs(z);
            let gallery=(b>=4 && b<=6) || (a>=5 && a<=10 && b<4) || (a>=9 && b>=7);
            if gallery && !load8(site(x,3,z)) {
                let tile=put_cell(x,3,z,DECK);
                // Expansion joints can be walked on but do not cantilever
                // the bridge or the four corner galleries off the walls.
                if vault_supports && ((a==5 && b<=1) || (a==9 && b>=7) || (b==7 && a>=10)) {
                    store8(tile+2,255);
                }
            }
            if a<5 && b<=1 {put_cell(x,3,z,BRIDGE);}
            if a>=11 && b==9 {
                put_cell(x,4,z,BRICK);put_cell(x,5,z,BRICK);put_cell(x,6,z,BRICK);
            }
            if (a==5 && b==3) || (a==10 && b<=1) || (a==12 && b==6) || (a<=1 && b==6) {
                put_cell(x,4,z,BRICK);
            }
            z=z+1;
        }
        x=x+1;
    }
    let y=0;
    while y<3 {
        put_cell(3,y,1,PIER);put_cell(-3,y,-1,PIER);
        y=y+1;
    }
    if vault_supports {vault_bind_pillars();}
}
fn vault_stair_bottom() {return vault_stair_top+vault_steps*vault_stair_run;}
fn vault_stair_bottom2() {return vault_stair_top2+vault_steps*vault_stair_run;}
// Return the highest tread overlapped by the full width of a body.
fn vault_stair_mask(x,z,r) {
    let a=game_abs(x);let b=game_abs(z);
    let in1=a+r>vault_stair_x-1500 && a-r<vault_stair_x+1500 && b+r>vault_stair_top && b-r<vault_stair_bottom();
    let in2=stair_flights>4 && a+r>vault_stair_x2-1500 && a-r<vault_stair_x2+1500 && b+r>vault_stair_top2 && b-r<vault_stair_bottom2();
    return in1|(in2<<1);
}
fn vault_tread(x,z,r) {
    let mask=vault_stair_mask(x,z,r);if !mask {return 0;}
    if torn_steps {return stair_surface(x,z,r);}
    let best=0;let b=game_abs(z);
    if mask&1 {
        let step=(vault_stair_bottom()-(b-r)+vault_stair_run-1)/vault_stair_run;
        best=as_min(step,vault_steps)*vault_deck_y/vault_steps;
    }
    if mask&2 {
        let step=(vault_stair_bottom2()-(b-r)+vault_stair_run-1)/vault_stair_run;
        best=as_max(best,as_min(step,vault_steps)*vault_deck_y/vault_steps);
    }
    return best;
}
fn vault_step_edge(i) {return vault_stair_bottom()-i*vault_stair_run;}
fn vault_step_edge2(i) {return vault_stair_bottom2()-i*vault_stair_run;}
fn vault_step_y(i) {return (i+1)*vault_deck_y/vault_steps;}
// Use the walk animation's heel strikes. Cues are local to the listener
// and never feed back into the authoritative movement or random stream.
fn vault_footstep(p) {
    if game_y(p)<=0 || load64(p+STANCE) || load64(p+HIDDEN) {return 0;}
    let listener=self();
    if p==listener {return 1<<27;}
    if game_y(p)-game_y(listener)<1750 || range2(p,listener)>9000*9000 {return 0;}
    let yaw=load64(listener+YAW);
    let side=((game_x(p)-game_x(listener))*render__cos(yaw)+(game_z(p)-game_z(listener))*render__sin(yaw))/1000000;
    if side< -850 {return 1<<28;}
    if side>850 {return 1<<30;}
    return 1<<29;
}
fn vault_staircases() {
    if torn_steps {fracture_solve_shapes(stair_shapes);}
    stair_start=load64(solids);
    let i=0;
    while i<vault_steps {
        let x= -vault_stair_x;
        while x<=vault_stair_x {
            stair_contacts(i,x,1);stair_contacts(i,x,-1);
            x=x+vault_stair_x*2;
        }
        if stair_flights>4 {
            x= -vault_stair_x2;
            while x<=vault_stair_x2 {
                stair_contacts_id(stair_id_at(1,i,x,1),x);
                stair_contacts_id(stair_id_at(1,i,x,-1),x);
                x=x+vault_stair_x2*2;
            }
        }
        i=i+1;
    }
    stair_end=load64(solids);
    bytes_fill(solid_cells+stair_start*8,0,(stair_end-stair_start)*8);
}
// Use the ordinary collision sweeps and gravity. Only a tread within one
// step of the grounded feet can lift a body. Side walls still block it.
fn vault_walk(p,dx,dz,gravity) {
    let r=load64(p+24);let y=game_y(p);
    let at=vault_tread(game_x(p),game_z(p),r);
    let next=vault_tread(game_x(p)+dx,game_z(p)+dz,r);
    let rise=next-y;let step=vault_deck_y/vault_steps;
    if rise>0 && rise<=step {game_sweep(p,solids,8,rise);}
    game_walk(p,travel_region(p,dx,dz),dx,dz,0,gravity);
    if at==y && at>0 && !game_grounded(p) && (game_abs(game_z(p))>=vault_stair_top || (stair_flights>4 && game_abs(game_z(p))>=vault_stair_top2)) {
        let foot=vault_tread(game_x(p),game_z(p),r);
        if at-foot==step {
            game_sweep(p,solids,8,foot-game_y(p)-1);
            if game_grounded(p) {store64(p+40,0);}
        }
    }
    return 1;
}
// A cell on a balcony and the space underneath have distinct neighbours.
// The stair footprints belong to the lower graph, with one half-metre
// rise per grid square. Only their top row connects to the upper graph.
fn vault_paths() {
    bytes_fill(occupied+10201,1,10201);
    bytes_fill(stair_levels,0,10201);
    let bx=vault_bound/1000;let edge=vault_depth/1000;
    let sx=vault_stair_x/1000;
    let z_top=(vault_stair_top+500)/1000;
    let z_bot=(vault_stair_bottom()-500)/1000;
    let sx2=vault_stair_x2/1000;
    let z_top2=(vault_stair_top2+500)/1000;
    let z_bot2=(vault_stair_bottom2()-500)/1000;
    let z= -edge;
    while z<=edge {
        let x= -bx;
        while x<=bx {
            let i=cell(x,z);
            let h=vault_tread(x*1000,z*1000,499)/500;
            if h {store8(stair_levels+i,h);}
            if torn_steps && game_abs(game_abs(x)-sx)<=1 && game_abs(z)>=z_top && game_abs(z)<=z_bot {
                let expected=(z_bot+1-game_abs(z))*500;
                if vault_tread(x*1000,z*1000,320)<expected {store8(occupied+i,1);}
            }
            if torn_steps && stair_flights>4 && game_abs(game_abs(x)-sx2)<=1 && game_abs(z)>=z_top2 && game_abs(z)<=z_bot2 {
                let expected=(z_bot2+1-game_abs(z))*500;
                if vault_tread(x*1000,z*1000,320)<expected {store8(occupied+i,1);}
            }
            if piece_floor(site(x,3,z)) && !piece_blocks(site(x,4,z)) && !piece_blocks(site(x,5,z)) {
                store8(occupied+10201+i,0);
            }
            x=x+1;
        }
        z=z+1;
    }
}
fn vault_link(a,b) {
    if a>=10201 && b>=10201 {return 1;}
    if a>=10201 {return load8(stair_levels+b)==8;}
    if b>=10201 {return load8(stair_levels+a)==8;}
    let delta=game_abs(load8(stair_levels+a)-load8(stair_levels+b));
    return !delta || (delta==1 && game_abs(a-b)==101);
}
fn path_cell(p) {
    let i=world_cell(game_x(p),game_z(p));
    if vault_upstairs && game_y(p)>=vault_deck_y-500 && !load8(stair_levels+i) {return 10201+i;}
    return i;
}
