// Capture the Flag simulation, flag physics, deterministic touch/capture rules,
// and cached two-storey BFS bot routing. Headless-safe: no rendering imports.
global FLAG_HOME=0;
global FLAG_CARRIED=1;
global FLAG_DROPPED=2;

global FLAG_STATE=0;
global FLAG_CARRIER=8;
global FLAG_RETURN=16;
global FLAG_GRACE_SEAT=24;
global FLAG_GRACE=32;
global FLAG_X=40;
global FLAG_Y=48;
global FLAG_Z=56;
global flag_bytes=64;

global ctf_goal=3;
global ctf_limit=18000;
global ctf_ot_limit=21600;
global ctf_return_ticks=900;

global ctf_flags=0;
global ctf_bodies=0;
global ctf_banner_kind=0;
global ctf_banner_team=0;
global ctf_banner_ticks=0;

fn ctf_init() {
    ctf_flags=alloc(2*flag_bytes);
    ctf_bodies=alloc(2*chunk_size);
}
fn flag_at(f) {return ctf_flags+f*flag_bytes;}
fn flag_body(f) {return ctf_bodies+f*chunk_size;}
fn ctf_roster() {
    let n=as_max(6,humans+(humans%2));
    if n>max_players {n=max_players;}
    return n;
}
fn ctf_base_z(side) {
    let z=26000;
    if arena_id==VAULT {z=17000;}
    if arena_id==MINISTRY {z=42000;}
    if side==2 {return -z;}
    return z;
}
fn ctf_spawn_z(side) {
    let z=23500;
    if arena_id==VAULT {z=15200;}
    if arena_id==MINISTRY {z=38500;}
    if side==2 {return -z;}
    return z;
}
fn ctf_spawn_offset(rank) {
    if rank==1 {return -1800;}
    if rank==2 {return 1800;}
    if rank==3 {return -3400;}
    if rank==4 {return 3400;}
    return 0;
}
fn ctf_spawn_x(i) {
    let x=ctf_spawn_offset(i/2);
    if i%2 {return -x;}
    return x;
}
fn ctf_announce(kind,team_id) {
    ctf_banner_kind=kind;
    ctf_banner_team=team_id;
    ctf_banner_ticks=120;
}
fn ctf_reset_flag(f) {
    let fl=flag_at(f);let b=flag_body(f);
    let side=f+1;let z=ctf_base_z(side);let y=ground_y(0,z);
    bytes_fill(fl,0,flag_bytes);
    store64(fl+FLAG_STATE,FLAG_HOME);
    store64(fl+FLAG_CARRIER,-1);
    store64(fl+FLAG_GRACE_SEAT,-1);
    store64(fl+FLAG_X,0);
    store64(fl+FLAG_Y,y);
    store64(fl+FLAG_Z,z);
    bytes_fill(b,0,chunk_size);
    game_place(b,0,y,z);
    store64(b+24,220);store64(b+32,1400);store64(b+88,6);
}
fn ctf_carrying(p) {
    if rules!=CTF || !p {return -1;}
    let id=seat(p);
    let f=0;
    while f<2 {
        let fl=flag_at(f);
        if load64(fl+FLAG_STATE)==FLAG_CARRIED && load64(fl+FLAG_CARRIER)==id {return f;}
        f=f+1;
    }
    return -1;
}
fn ctf_spawn_wizard(i,class) {
    let side=i%2+1;
    let z=ctf_spawn_z(side);
    let x=ctf_spawn_x(i);
    let y=ground_y(x,z);
    let yaw=180000*(side-1);
    if !clearance(x,y,z,320,1800) {
        let found=0;let r=0;
        while r<5 && !found {
            let cx_try=ctf_spawn_offset(r);
            if side==2 {cx_try= -cx_try;}
            let cy_try=ground_y(cx_try,z);
            if clearance(cx_try,cy_try,z,320,1800) {x=cx_try;y=cy_try;found=1;}
            r=r+1;
        }
        if !found {
            let bz=ctf_base_z(side);let by=ground_y(0,bz);
            if clearance(0,by,bz,320,1800) {x=0;y=by;z=bz;}
        }
    }
    let p=init_fighter(i,WIZARD,side,class,x,y,z,yaw);
    if i<humans {equip_start(p);}
    else {actor_prepare_bot(i,42+i*9,4+4*(i%2));}
    walk_world(p,0,0,0,6);bounds(p);
    return p;
}
fn ctf_start() {
    ctf_banner_kind=0;ctf_banner_team=0;ctf_banner_ticks=0;
    bytes_fill(route_goals,0,7*16);
    ctf_reset_flag(0);
    ctf_reset_flag(1);
    let total=ctf_roster();let i=0;
    while i<total {
        let class=i/2%3;
        if i<humans {class=player_build(i);}
        ctf_spawn_wizard(i,class);
        i=i+1;
    }
    alive=0;
}
fn ctf_respawn(id) {
    let old=actor(id);
    let kills=load64(old+KILLS);
    let class=load64(old+CLASS);
    let p=ctf_spawn_wizard(id,class);
    store64(p+KILLS,kills);
    actor_protect(id,90);
    return p;
}
fn ctf_drop_flag(p,toss) {
    if rules!=CTF {return 0;}
    let f=ctf_carrying(p);
    if f<0 {return 0;}
    let fl=flag_at(f);let b=flag_body(f);
    let x=game_x(p);let y=game_y(p)+220;let z=game_z(p);
    let grace=18;
    if toss {grace=24;}
    store64(fl+FLAG_STATE,FLAG_DROPPED);
    store64(fl+FLAG_CARRIER,-1);
    store64(fl+FLAG_RETURN,ctf_return_ticks);
    store64(fl+FLAG_GRACE_SEAT,seat(p));
    store64(fl+FLAG_GRACE,grace);
    bytes_fill(b,0,chunk_size);
    game_place(b,x,y,z);
    store64(b+24,220);store64(b+32,1400);store64(b+88,6);
    if toss {
        let vx=load64(p+AIM_X)*235/1000000;
        let vy=as_clamp(load64(p+AIM_Y)*190/1000000+95,55,195);
        let vz=load64(p+AIM_Z)*235/1000000;
        store64(b+72,vx);store64(b+40,vy);store64(b+80,vz);
        notice(p,"Flag tossed");
    }else {
        store64(b+72,load64(p+VX)/2);
        store64(b+40,85);
        store64(b+80,load64(p+VZ)/2);
    }
    store64(fl+FLAG_X,x);store64(fl+FLAG_Y,y);store64(fl+FLAG_Z,z);
    ctf_announce(2,f+1);
    sounds=sounds|64;
    return 1;
}
fn ctf_clamp_flag(b) {
    let bx=48500;let bz=48500;
    if indoor_arena() {bx=vault_bound-400;bz=vault_depth-400;}
    let x=as_clamp(game_x(b),-bx,bx);
    let z=as_clamp(game_z(b),-bz,bz);
    let gy=ground_y(x,z);
    let y=as_max(game_y(b),gy);
    if indoor_arena() && y>vault_height-1450 {
        y=vault_height-1450;
        if load64(b+40)>0 {store64(b+40,0);}
    }
    if x!=game_x(b) {store64(b+72,0);}
    if z!=game_z(b) {store64(b+80,0);}
    if y!=game_y(b) && y==gy && load64(b+40)<0 {store64(b+40,0);}
    store64(b,x);store64(b+8,y);store64(b+16,z);
}
fn ctf_step_flag(f) {
    let fl=flag_at(f);let b=flag_body(f);
    if load64(fl+FLAG_GRACE)>0 {
        countdown(fl+FLAG_GRACE);
        if !load64(fl+FLAG_GRACE) {store64(fl+FLAG_GRACE_SEAT,-1);}
    }
    let vx=load64(b+72);let vz=load64(b+80);
    let vy=as_clamp(load64(b+40)-6,-190,210);
    let nearby=travel_region(b,vx,vz);
    if game_sweep(b,nearby,0,vx)!=vx {vx= -vx/3;}
    if game_sweep(b,nearby,16,vz)!=vz {vz= -vz/3;}
    let floor_hit=0;
    if game_sweep(b,nearby,8,vy)!=vy {
        if vy<=0 {floor_hit=1;}
        vy=0;
    }
    if vault_upstairs {
        let tread=vault_tread(game_x(b),game_z(b),220);
        if tread>game_y(b) && tread<=game_y(b)+vault_deck_y/vault_steps {
            game_sweep(b,nearby,8,tread-game_y(b));
            if vy<0 {vy=0;}
            floor_hit=1;
        }
    }
    if floor_hit || game_grounded(b) {
        vx=vx*72/100;vz=vz*72/100;
        if game_abs(vx)<3 {vx=0;}
        if game_abs(vz)<3 {vz=0;}
    }else {
        vx=vx*98/100;vz=vz*98/100;
    }
    store64(b+72,vx);store64(b+40,vy);store64(b+80,vz);
    ctf_clamp_flag(b);
    store64(fl+FLAG_X,game_x(b));
    store64(fl+FLAG_Y,game_y(b));
    store64(fl+FLAG_Z,game_z(b));
    countdown(fl+FLAG_RETURN);
    if !load64(fl+FLAG_RETURN) {
        ctf_reset_flag(f);
        ctf_announce(3,f+1);
        sounds=sounds|512;
    }
}
fn ctf_flag_reachable(p,fl) {
    let fx=load64(fl+FLAG_X);let fy=load64(fl+FLAG_Y);let fz=load64(fl+FLAG_Z);
    if dist2(game_x(p)-fx,game_z(p)-fz)>1350*1350 {return 0;}
    if game_abs(game_y(p)-fy)>1500 {return 0;}
    return scenery_hit(game_x(p),eye(p),game_z(p),fx-game_x(p),fy+600-eye(p),fz-game_z(p))>1000000;
}
fn ctf_rules() {
    if ctf_banner_ticks>0 {ctf_banner_ticks=ctf_banner_ticks-1;}
    let f=0;
    while f<2 {
        let fl=flag_at(f);let st=load64(fl+FLAG_STATE);
        if st==FLAG_HOME {
            let z=ctf_base_z(f+1);
            let y=ground_y(0,z);
            store64(fl+FLAG_X,0);store64(fl+FLAG_Y,y);store64(fl+FLAG_Z,z);
        }else if st==FLAG_CARRIED {
            let cid=load64(fl+FLAG_CARRIER);let c=0;
            if cid>=0 && cid<ctf_roster() {c=actor(cid);}
            if !c || !living(c) || team(c)==f+1 {
                store64(fl+FLAG_STATE,FLAG_DROPPED);
                store64(fl+FLAG_CARRIER,-1);
                store64(fl+FLAG_RETURN,ctf_return_ticks);
                store64(fl+FLAG_GRACE_SEAT,-1);
                store64(fl+FLAG_GRACE,0);
                let b=flag_body(f);bytes_fill(b,0,chunk_size);
                game_place(b,load64(fl+FLAG_X),load64(fl+FLAG_Y),load64(fl+FLAG_Z));
                store64(b+24,220);store64(b+32,1400);store64(b+88,6);
                ctf_announce(2,f+1);
            }else {
                let x=game_x(c);let y=game_y(c);let z=game_z(c);
                store64(fl+FLAG_X,x);store64(fl+FLAG_Y,y);store64(fl+FLAG_Z,z);
                store64(c+HIDDEN,0);
                let cteam=team(c);let bz=ctf_base_z(cteam);let by=ground_y(0,bz);
                if load64(flag_at(cteam-1)+FLAG_STATE)==FLAG_HOME &&
                    dist2(x,z-bz)<=1650*1650 && game_abs(y-by)<=1600 {
                    if cteam==1 {score_a=score_a+1;}else {score_b=score_b+1;}
                    ctf_reset_flag(f);
                    ctf_announce(4,cteam);
                    sounds=sounds|16|512;
                    burst(0,by+1200,bz,0xffdf6d);
                    if cteam==1 {burst(0,by+1600,bz,0x4ee8ff);}
                    else {burst(0,by+1600,bz,0xff5442);}
                    notice(c,"Captured the flag!");
                }
            }
        }else {
            ctf_step_flag(f);
        }
        f=f+1;
    }
    let total=ctf_roster();let i=0;
    while i<total {
        let p=actor(i);
        if living(p) && !stunned(p) && !frozen(p) && !tumbling(p) {
            let my_side=team(p);
            let ef=2-my_side;let efl=flag_at(ef);
            let est=load64(efl+FLAG_STATE);
            if (est==FLAG_HOME || est==FLAG_DROPPED) &&
                !(load64(efl+FLAG_GRACE)>0 && load64(efl+FLAG_GRACE_SEAT)==i) &&
                ctf_flag_reachable(p,efl) {
                store64(efl+FLAG_STATE,FLAG_CARRIED);
                store64(efl+FLAG_CARRIER,i);
                store64(efl+FLAG_RETURN,0);
                store64(efl+FLAG_GRACE,0);
                store64(efl+FLAG_GRACE_SEAT,-1);
                store64(efl+FLAG_X,game_x(p));
                store64(efl+FLAG_Y,game_y(p));
                store64(efl+FLAG_Z,game_z(p));
                store64(p+HIDDEN,0);
                ctf_announce(1,ef+1);
                sounds=sounds|32;
                notice(p,"Got the flag!");
            }
            let of=my_side-1;let ofl=flag_at(of);
            if load64(ofl+FLAG_STATE)==FLAG_DROPPED && ctf_flag_reachable(p,ofl) {
                ctf_reset_flag(of);
                ctf_announce(3,of+1);
                sounds=sounds|512;
                notice(p,"Flag returned");
            }
        }
        i=i+1;
    }
    if score_a>=ctf_goal {result=1;return 1;}
    if score_b>=ctf_goal {result=2;return 1;}
    if tick==ctf_limit {
        if score_a>score_b {result=1;}
        else if score_b>score_a {result=2;}
        else {ctf_announce(5,0);sounds=sounds|64;}
    }else if tick>ctf_limit {
        if score_a>score_b {result=1;}
        else if score_b>score_a {result=2;}
        else if tick>=ctf_ot_limit {result= -1;}
    }
    return 0;
}
fn ctf_point_cell(x,y,z) {
    let i=world_cell(as_clamp(x,-49000,49000),as_clamp(z,-49000,49000));
    if vault_upstairs && y>=vault_deck_y-500 && !load8(stair_levels+i) {return 10201+i;}
    return i;
}
fn ctf_route_cell(slot,goal_cell) {
    let first=route;let old_goal=destination;
    let cache=route_goals+slot*16;
    let path=extra_routes+slot*route_cells*8;
    route=path;destination=load64(cache);
    if load64(cache+8)!=revision {destination=0;store64(cache+8,revision);}
    navigate_to(goal_cell);
    store64(cache,destination);
    route=first;destination=old_goal;
    return path;
}
fn host_ctf_carrying(id) {
    return ctf_carrying(actor(id))>=0;
}
fn host_ctf_target(id) {
    let p=actor(id);let my_side=team(p);
    let ofl=flag_at(my_side-1);
    if load64(ofl+FLAG_STATE)==FLAG_CARRIED {
        let cid=load64(ofl+FLAG_CARRIER);
        if cid>=0 && cid<ctf_roster() {
            let carrier=actor(cid);
            if living(carrier) && hostile(p,carrier) && !load64(carrier+HIDDEN) &&
                range2(p,carrier)<=26000*26000 && see(p,carrier) {return cid;}
        }
    }
    let best= -1;let best_d=99999999999;let total=ctf_roster();let i=0;
    while i<total {
        let q=actor(i);
        if living(q) && hostile(p,q) && !load64(q+HIDDEN) {
            let d=range2(p,q);
            if d<best_d && see(p,q) {best_d=d;best=i;}
        }
        i=i+1;
    }
    return best;
}
fn host_ctf_move(id,clock) {
    let p=actor(id);let my_side=team(p);let of=my_side-1;let ef=2-my_side;
    let ofl=flag_at(of);let efl=flag_at(ef);
    let ost=load64(ofl+FLAG_STATE);let est=load64(efl+FLAG_STATE);
    let rank=id/2;
    let gx=0;let gy=0;let gz=ctf_base_z(my_side);let slot=of;
    if ctf_carrying(p)>=0 {
        if ost==FLAG_DROPPED &&
            dist2(game_x(p)-load64(ofl+FLAG_X),game_z(p)-load64(ofl+FLAG_Z))<12000*12000 {
            gx=load64(ofl+FLAG_X);gy=load64(ofl+FLAG_Y);gz=load64(ofl+FLAG_Z);slot=2+of;
        }else {
            gx=0;gz=ctf_base_z(my_side);gy=ground_y(0,gz);slot=of;
        }
    }else if ost==FLAG_DROPPED && (rank%3==2 ||
        dist2(game_x(p)-load64(ofl+FLAG_X),game_z(p)-load64(ofl+FLAG_Z))<22000*22000) {
        gx=load64(ofl+FLAG_X);gy=load64(ofl+FLAG_Y);gz=load64(ofl+FLAG_Z);slot=2+of;
    }else if ost==FLAG_CARRIED && (rank%3==2 ||
        dist2(game_x(p)-load64(ofl+FLAG_X),game_z(p)-load64(ofl+FLAG_Z))<24000*24000) {
        gx=load64(ofl+FLAG_X);gy=load64(ofl+FLAG_Y);gz=load64(ofl+FLAG_Z);slot=2+of;
    }else if est==FLAG_CARRIED && rank%3==1 {
        gx=load64(efl+FLAG_X);gy=load64(efl+FLAG_Y);gz=load64(efl+FLAG_Z);slot=2+ef;
    }else if rank%3==2 {
        gx=0;gz=ctf_base_z(my_side)/2;gy=ground_y(0,gz);slot=4+of;
    }else {
        gx=load64(efl+FLAG_X);gy=load64(efl+FLAG_Y);gz=load64(efl+FLAG_Z);slot=2+ef;
    }
    let dx=gx-game_x(p);let dz=gz-game_z(p);let dy=gy-game_y(p);
    if dist2(dx,dz)<=1600*1600 && game_abs(dy)<=1400 &&
        scenery_hit(game_x(p),eye(p),game_z(p),dx,dy,dz)>1000000 {
        turn_to(p,angle_toward(dx,-dz),0,14000);
        return SPRINT|1;
    }
    let goal_cell=ctf_point_cell(gx,gy,gz);
    let path=ctf_route_cell(slot,goal_cell);
    let here=path_cell(p);
    let next=load64(path+here*8);
    if next && next!=here {
        next=next%10201;here=here%10201;
        dx=cell_x(next)-game_x(p);dz=cell_z(next)-game_z(p);
        if game_abs(next-here)==1 && game_abs(dz)>95 {dx=0;}
        if game_abs(next-here)==101 && game_abs(dx)>95 {dz=0;}
    }
    if !dx && !dz {return 0;}
    let heading=angle_toward(dx,-dz);
    turn_to(p,heading,0,14000);
    let move=SPRINT|1;
    if game_abs(angle_delta(heading,load64(p+YAW)))>45000 {move=1;}
    if (clock+id*17)%90==0 && scenery_hit(game_x(p),game_y(p)+500,game_z(p),load64(p+AIM_X)*900/1000000,0,load64(p+AIM_Z)*900/1000000)<=1000000 {
        move=move|JUMP;
    }
    return move;
}
fn mix_ctf(h) {
    h=mix_record(h,ctf_flags,2*flag_bytes);
    h=mix_record(h,ctf_bodies,2*chunk_size);
    h=mix_word(h,ctf_banner_kind);
    h=mix_word(h,ctf_banner_team);
    return mix_word(h,ctf_banner_ticks);
}
