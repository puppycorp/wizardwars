import "orc.flex";

global mob_limit=64;
global DESCENDING=1104;
global extra_routes=0;
global route_goals=0;
fn living_ally() {
    let i=0;
    while i<humans {
        if living(actor(i)) {return actor(i);}
        i=i+1;
    }
    return 0;
}
fn enemies_left() {
    let count=0;let i=humans;
    while i<max_fighters {
        if living(actor(i)) {count=count+1;}
        i=i+1;
    }
    return count;
}
fn add_mob(x,y,z,kind) {
    let i=humans;
    while i<humans+mob_limit && living(actor(i)) {i=i+1;}
    if i>=humans+mob_limit {return 0;}
    let p=init_fighter(i,kind,2,0,x,y,z,0);
    store64(p+WALK,i*17000%360000);
    store64(p+DESCENDING,y>0);
    spawned=spawned+1;alive=alive+1;
    return p;
}
fn spawn_enemy() {
    let tries=0;
    while tries<60 {
        let edge=25;let height=8500;let drop=7000;
        let x=(random(edge*2+1)-edge)*1000;let z=(random(edge*2+1)-edge)*1000;
        if arena_id==VAULT {
            edge=16;height=2400;drop=0;
            x=(random(edge*2+1)-edge)*1000;z=(random(edge*2+1)-edge)*1000;
        }else if arena_id==MINISTRY {
            height=2400;drop=0;
            x=(random(89)-44)*1000;z=(random(89)-44)*1000;
        }
        if rules==ESCAPE {
            let focus=living_ally();
            if !focus {return 0;}
            let angle=random(360000);let reach=8400+random(7100);
            x=as_clamp(game_x(focus)+render__cos(angle)*reach/1000000,-47000,47000);
            z=as_clamp(game_z(focus)+render__sin(angle)*reach/1000000,-47000,47000);
        }
        // A walkable courtyard can have a roof. Only drop enemies from
        // above when the entire approach is clear.
        let clear=!load8(occupied+world_cell(x,z)) && clearance(x,0,z,390,height);
        let j=0;
        while j<humans {
            let p=actor(j);
            if living(p) && dist2(x-game_x(p),z-game_z(p))<64000000 {clear=0;}
            j=j+1;
        }
        if clear {
            if rules==ESCAPE {return add_mob(x,0,z,ZOMBIE);}
            let kind=TROLL;
            if spawned%3==1 {kind=SPIDER;}
            return add_mob(x,drop,z,kind);
        }
        tries=tries+1;
    }
    return 0;
}
fn see(p,q) {
    return scenery_hit(game_x(p),eye(p),game_z(p),game_x(q)-game_x(p),
        eye(q)-eye(p),game_z(q)-game_z(p))>1000000;
}
fn nearest_enemy(p,n) {
    let i=0;let best=99999999999;let goal=0;
    while i<n {
        let q=actor(i);
        if living(q) && hostile(p,q) && !load64(q+HIDDEN) {
            let d=range2(p,q);
            if d<best {best=d;goal=q;}
        }
        i=i+1;
    }
    return goal;
}
// Trace both edges of the traveller's footprint. A centre-only trace
// can leave one shoulder caught on a wall when cutting a corner.
fn direct_path_y(x,y,z,dx,dz) {
    let edge=389;
    if (dx<0)==(dz<0) {edge= -389;}
    if scenery_hit(x+389,y,z+edge,dx,0,dz)<=1000000 ||
       scenery_hit(x-389,y,z-edge,dx,0,dz)<=1000000 {return 0;}
    if rules==DUNGEON && crater_cells {
        let dist=render_root(dist2(dx,dz));
        let steps=dist/900+1;
        let prev_d=load8(terrain+world_cell(as_clamp(x,-50000,50000),as_clamp(z,-50000,50000)));
        let k=1;
        while k<=steps {
            let sx=x+dx*k/steps;let sz=z+dz*k/steps;
            let d=load8(terrain+world_cell(as_clamp(sx,-50000,50000),as_clamp(sz,-50000,50000)));
            if d<prev_d-2 || d>prev_d+3 {return 0;}
            prev_d=d;
            k=k+1;
        }
    }
    return 1;
}
fn direct_path(x,z,dx,dz) {
    return direct_path_y(x,500,z,dx,dz);
}
fn route_to(i) {
    if !i {navigate_to(path_cell(actor(0)));return route;}
    let first=route;let goal=destination;
    let cache=route_goals+(i-1)*16;
    let path=extra_routes+(i-1)*route_cells*8;
    route=path;destination=load64(cache);
    if load64(cache+8)!=revision {destination=0;store64(cache+8,revision);}
    navigate_to(path_cell(actor(i)));
    store64(cache,destination);
    route=first;destination=goal;
    return path;
}
fn wave_routes() {
    route_to(0);
    let i=1;
    while i<humans {
        if living(actor(i)) {route_to(i);}
        i=i+1;
    }
}
fn chase(p,index) {
    if load64(p+LEVITATING) {
        let sp=species(p);let m=45;
        if sp==TROLL {m=110;}
        else if sp==ZOMBIE {m=68;}
        else if sp==SPIDER {m=36;}
        let cid=actor_resolve(load64(p+LEV_OWNER));let caster=0;
        if cid>=0 {caster=actor(cid);}
        let cvx=load64(p+VX);let cvz=load64(p+VZ);
        let des_vx=0;let des_vz=0;let des_vy=0;let pdist=0;
        if caster {
            let ax=load64(caster+AIM_X);let ay=load64(caster+AIM_Y);let az=load64(caster+AIM_Z);
            if vr_blade_direct(caster) {
                let b=tracked_blade(caster);
                ax=game_x(b+B_AXIS);ay=game_y(b+B_AXIS);az=game_z(b+B_AXIS);
            }
            let ldist=load64(p+LEV_DIST);if ldist<2400 {ldist=4400;}
            let tx=as_clamp(game_x(caster)+ax*ldist/1000000,-49000,49000);
            let tz=as_clamp(game_z(caster)+az*ldist/1000000,-49000,49000);
            let bob=render__sin((tick*6000+index*47000)%360000)/8000;
            let ty=as_clamp(eye(caster)+ay*ldist/1000000+800+bob,ground_y(tx,tz)+400,10500);
            let pdx=tx-game_x(p);let pdy=ty-game_y(p);let pdz=tz-game_z(p);
            pdist=render_root(dist2(pdx,pdz)+pdy*pdy);
            let tvx=as_clamp(pdx/8,-320,320);let tvz=as_clamp(pdz/8,-320,320);
            let tvy=as_clamp(pdy/10,-160,160);
            des_vx=cvx+as_clamp(tvx-cvx,-60,60);
            des_vz=cvz+as_clamp(tvz-cvz,-60,60);
            des_vy=load64(p+40)+as_clamp(tvy-load64(p+40),-50,50);
        }
        let upkeep=levitate_cost_for(m,cvx,load64(p+40),cvz,des_vx,des_vy,des_vz,24);
        if !caster || !living(caster) || stunned(caster) || tumbling(caster) || guarding(caster) || pdist>16500 || !spend(caster,upkeep) {
            store64(p+LEVITATING,0);store64(p+LEV_OWNER,0);store64(p+LEV_DIST,0);store64(p+FLUNG,90);
            if caster && load64(caster+LEV_TARGET)==actor_address(seat(p)) {
                store64(caster+LEV_TARGET,0);
                if living(caster) && !stunned(caster) && !tumbling(caster) && !guarding(caster) && pdist<=16500 {
                    notice(caster,"Out of mana");
                }
            }
        }else {
            store64(caster+CHANNEL,LEVITATE);
            let ox=game_x(p);let oz=game_z(p);
            store64(p+40,des_vy+6);
            walk_world(p,des_vx,des_vz,0,6);bounds(p);
            let sax=game_x(p)-ox;if game_abs(sax)<game_abs(des_vx)/2 {des_vx=sax;}
            let saz=game_z(p)-oz;if game_abs(saz)<game_abs(des_vz)/2 {des_vz=saz;}
            store64(p+VX,des_vx);store64(p+VZ,des_vz);
            actor_bite(index,0);return 0;
        }
    }
    if load64(p+FLUNG) {
        let fvx=as_clamp(load64(p+VX),-490,490);let fvz=as_clamp(load64(p+VZ),-490,490);
        let ox=game_x(p);let oz=game_z(p);
        walk_world(p,fvx,fvz,0,6);bounds(p);
        let sax=game_x(p)-ox;if game_abs(sax)<game_abs(fvx)/2 {fvx=sax;}
        let saz=game_z(p)-oz;if game_abs(saz)<game_abs(fvz)/2 {fvz=saz;}
        if game_grounded(p) && load64(p+40)<=0 {
            store64(p+FLUNG,0);store64(p+VX,0);store64(p+VZ,0);
        }else {
            store64(p+VX,fvx*98/100);store64(p+VZ,fvz*98/100);
        }
        actor_bite(index,0);return 0;
    }
    if load64(p+DESCENDING) {
        walk_world(p,0,0,0,6);bounds(p);
        if game_grounded(p) {store64(p+DESCENDING,0);}
        return 0;
    }
    let kind=species(p);
    if kind==TROLL && actor_windup(index) {return orc_turn(p,index);}
    let q=nearest_enemy(p,humans);
    if !q || stunned(p) {
        walk_world(p,0,0,0,6);bounds(p);actor_bite(index,0);return 0;
    }
    let x=game_x(p);let z=game_z(p);
    let dx=game_x(q)-x;let dz=game_z(q)-z;
    let dist=render_root(dist2(dx,dz));let dy=game_y(q)-game_y(p);
    if (tick+index)%8==0 || dist<1800 || load64(p+AI_TARGET)!=seat(q)+1 {
        let path_ok=direct_path(x,z,dx,dz);
        if rules==DUNGEON {
            path_ok=dy<=450 && direct_path_y(x,game_y(p)+460,z,dx,dz);
        }
        if vault_upstairs {
            path_ok=game_abs(dy)<450 && (!game_y(p) || dist<1800) &&
                direct_path_y(x,game_y(p)+460,z,dx,dz);
        }
        store64(p+DIRECT,path_ok);store64(p+AI_TARGET,seat(q)+1);
    }
    // When the target camps directly above a troll, break the separating
    // floor instead of repeatedly jumping into the underside of a deck.
    if kind==TROLL && dist<1980 && dy>1150 && (tick+index)%39==0 && !see(p,q) && last_cell {
        let c=last_cell;
        if cy(c)<eye(p)+2000 {
            affect_cell(c,64,0);burst(cx(c),cy(c),cz(c),0xffcc79);
        }
    }
    if kind==TROLL && dist<=1650 && game_abs(dy)<650 && see(p,q) {
        set_angles(p,angle_toward(dx,-dz),0);
        return orc_turn(p,index);
    }
    let damage=0;
    if kind!=TROLL {damage=actor_bite(index,dist<1450 && game_abs(dy)<1550 && see(p,q));}
    if damage && !actor_immunity(seat(q)) {
        let defense=defend(q,-dx,-dz,damage*100,1);
        if defense==2 {stun(p,55);}
        if !defense {hurt_player(q,p,damage);actor_protect(seat(q),28);}
    }
    if !load64(p+DIRECT) && (dist>=1000 || (rules==DUNGEON && dy>450) || vault_upstairs) {
        let here=path_cell(p);let path=route;
        if seat(q)>0 {path=extra_routes+(seat(q)-1)*route_cells*8;}
        let next=load64(path+here*8);
        if next && next!=here {
            // Centre the 780 mm body before the next 90-degree turn.
            next=next%10201;here=here%10201;
            dx=cell_x(next)-x;dz=cell_z(next)-z;
            if game_abs(next-here)==1 && game_abs(dz)>95 {dx=0;}
            if game_abs(next-here)==101 && game_abs(dx)>95 {dz=0;}
        }
    }
    if (tick+index)%4==0 {store64(p+YAW,angle_toward(dx,-dz));}
    // Standing under an opponent is still a long walk from a melee hit.
    let remaining=dist;
    if vault_upstairs && game_abs(dy)>600 {remaining=as_max(3000,remaining);}
    let speed=actor_speed(index,wave,mission,remaining);
    if ice_physics {speed=speed*chill_pace(p)/1000;}
    let length=as_max(1,render_root(dist2(dx,dz)));
    let vx=dx*speed/length;let vz=dz*speed/length;
    let j=humans;
    while j<humans+mob_limit {
        let other=actor(j);
        if other!=p && living(other) {
            let ox=x-game_x(other);let oz=z-game_z(other);
            if game_abs(ox)<980 && game_abs(oz)<980 {
                let r=as_max(1,render_root(dist2(ox,oz)));
                let force=as_max(0,980-r)/6;
                vx=vx+ox*force/r;vz=vz+oz*force/r;
            }
        }
        j=j+1;
    }
    let jump=0;
    if dy>850 && dist<2400 && !vault_upstairs {jump=170;}
    walk_world(p,as_clamp(vx,-105,105),as_clamp(vz,-105,105),jump,6);
    if speed {store64(p+WALK,(load64(p+WALK)+speed*105)%360000);}
    bounds(p);
}
fn revive_team() {
    let q=living_ally();
    if !q {return 0;}
    let i=0;
    while i<humans {
        let p=actor(i);
        if player_present(i) {
            if !living(p) {
                let kills=load64(p+KILLS);
                init_fighter(i,WIZARD,1,load64(p+CLASS),game_x(q),game_y(q),game_z(q),load64(q+YAW));
                store64(p+KILLS,kills);set_health(p,50);
            }else {set_health(p,as_min(100,health(p)+25));}
            set_mana(p,10000);
        }
        i=i+1;
    }
}
fn wave_rules() {
    if spawned==quota && !alive {
        if !intermission {intermission=180;sounds=sounds|16;}
        intermission=intermission-1;
        if !intermission {
            wave=wave+1;quota=wave_size(wave);spawned=0;spawn_in=120;
            revive_team();
        }
    }else if spawned<quota {
        spawn_in=as_max(0,spawn_in-1);
        if !spawn_in && alive<mob_limit && spawn_enemy() {spawn_in=120;}
    }
}
// Follow the beacons north. The last one is the extraction gate.
fn rune_x(n) {
    if n==0 {return -11000;}
    if n==1 {return 13000;}
    if n==2 {return -4000;}
    return 0;
}
fn rune_z(n) {return 20000-n*20000;}
fn escape_sites() {
    let sign= -1;
    while sign<=1 {
        let x=13+sign*2;
        put_cell(x,0,-1,ROCK);put_cell(x,1,-1,ICE);
        let y=0;
        while y<5 {
            put_cell(3*sign,y,-42,ROCK);y=y+1;
        }
        sign=sign+2;
    }
    let i= -3;
    while i<=3 {put_cell(i,5,-42,WOOD);i=i+1;}
}
fn remaining_seals() {
    return (load8(site(11,1,-1))==ICE)+(load8(site(15,1,-1))==ICE);
}
fn goal_ticks() {
    if mission==3 {return 360;}
    return 240;
}
fn escape_rules() {
    let i=0;let present=0;
    while i<humans {
        let p=actor(i);
        if living(p) && game_y(p)<2300 &&
            dist2(game_x(p)-rune_x(mission),game_z(p)-rune_z(mission))<2750*2750 {present=1;}
        i=i+1;
    }
    if mission==1 {capture_ticks=(2-remaining_seals())*goal_ticks()/2;}
    else if mission==2 {capture_ticks=banished*goal_ticks()/5;}
    else if present {capture_ticks=capture_ticks+1;}
    else {capture_ticks=as_max(0,capture_ticks-2);}
    if present && capture_ticks>=goal_ticks() {
        burst(rune_x(mission),1800,rune_z(mission),0xa2feff);
        capture_ticks=0;sounds=sounds|16;
        if mission==3 {result=1;return 1;}
        mission=mission+1;revive_team();
    }
    spawn_in=as_max(0,spawn_in-1);
    if !spawn_in && alive<mob_limit && spawn_enemy() {spawn_in=58-mission*8;}
    if tick>=10800 {result= -1;}
}
