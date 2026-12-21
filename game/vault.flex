import "state.flex";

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
            if gallery && !load8(site(x,3,z)) {put_cell(x,3,z,DECK);}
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
}
fn vault_stair_bottom() {return vault_stair_top+vault_steps*vault_stair_run;}
// Return the highest tread overlapped by the full width of a body.
fn vault_tread(x,z,r) {
    let a=game_abs(x);let b=game_abs(z);
    if a+r<=4500 || a-r>=7500 || b+r<=vault_stair_top || b-r>=vault_stair_bottom() {return 0;}
    let step=(vault_stair_bottom()-(b-r)+vault_stair_run-1)/vault_stair_run;
    return as_min(step,vault_steps)*vault_deck_y/vault_steps;
}
fn vault_step_edge(i) {return vault_stair_bottom()-i*vault_stair_run;}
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
    let i=0;
    while i<vault_steps {
        let high=vault_step_edge(i);let low=vault_step_edge(i+1);let y=vault_step_y(i);
        let x= -6000;
        while x<=6000 {
            game_solid(solids,x-1500,0,low,x+1500,y,high);
            game_solid(solids,x-1500,0,-high,x+1500,y,-low);
            x=x+12000;
        }
        i=i+1;
    }
}
// Use the ordinary collision sweeps and gravity. Only a tread within one
// step of the grounded feet can lift a body. Side walls still block it.
fn vault_walk(p,dx,dz,gravity) {
    let r=load64(p+24);let y=game_y(p);
    let at=vault_tread(game_x(p),game_z(p),r);
    let next=vault_tread(game_x(p)+dx,game_z(p)+dz,r);
    let rise=next-y;let step=vault_deck_y/vault_steps;
    if rise>0 && rise<=step {game_sweep(p,solids,8,rise);}
    game_walk(p,solids,dx,dz,0,gravity);
    if at==y && at>0 && !game_grounded(p) && game_abs(game_z(p))>=vault_stair_top {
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
    let edge=vault_depth/1000;let z= -edge;
    while z<=edge {
        let x= -17;
        while x<=17 {
            let i=cell(x,z);
            let h=vault_tread(x*1000,z*1000,499)/500;
            if h {store8(stair_levels+i,h);}
            let floor=load8(site(x,3,z));
            let low=load8(site(x,4,z));let high=load8(site(x,5,z));
            if floor && floor!=WATER && (!low || low==WATER) && (!high || high==WATER) {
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
