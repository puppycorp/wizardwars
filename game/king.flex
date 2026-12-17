import "survival.flex";

// Boss Hunt. The King stays chained to the middle of the court. His
// attacks use horizontal distance to the throne, even over broken paving.
global king_marks=0;
global king_fall=0;
global king_hits=0;
global king_wave_speed=400;
global king_reach=9400;
global king_pit=3270;
fn sovereign() {return actor(humans);}
fn king_mark(i) {return king_marks+i*24;}
fn enraged() {return 2*health(sovereign())<=load64(sovereign()+MAX_HP);}
fn king_court() {
    // Leave the intact flanks and watch houses around an open duelling
    // circle. Clear cells before solving supports to avoid loose rubble.
    let i=0;
    while i<piece_count {
        let c=piece(i);
        if dist2(cx(c),cz(c))<26000*26000 {store64(c,0);}
        i=i+1;
    }
    rebuild();
    i=0;
    while i<12 {
        let a=i*30000+15000;
        let x=render__sin(a)*24/1000000;let z=render__cos(a)*24/1000000;
        let j=0;
        while j<6 {
            let k=ROCK;if j==2 || j==3 {k=WOOD;}
            put_cell(x,j,z,k);j=j+1;
        }
        place_loot(x*900,z*900,TONIC);
        i=i+1;
    }
}
fn king_start() {
    if !king_marks {king_marks=alloc(8*24);}
    bytes_fill(king_marks,0,8*24);king_fall=0;king_hits=0;
    let i=0;
    while i<humans {
        // A wide arc puts each player in sight of the face and the core.
        let a=(2*i-humans+1)*71000/as_max(1,humans-1);
        let d=16300+(i%2)*2100;
        let p=init_fighter(i,WIZARD,1,player_build(i),render__sin(a)*d/1000000,0,
            render__cos(a)*d/1000000,-a);
        set_angles(p,-a,angle_toward(4180,d));equip(p,start_slot);
        store64(p+MANA_BOOST,1800);store64(p+BOTTLES,3);
        walk_world(p,0,0,0,6);bounds(p);i=i+1;
    }
    let boss=init_fighter(humans,KING,2,0,0,0,0,180000);
    set_health(boss,1000+2600*humans);
    store64(boss+MAX_HP,health(boss));store64(boss+24,1750);store64(boss+32,9150);
    bounds(boss);alive=1;
}
fn king_mark_targets() {
    let i=0;
    while i<humans {
        let q=actor(i);let v=king_mark(i);
        store64(v+8,0);
        if living(q) && !load64(q+HIDDEN) {
            game_vector(v,game_x(q),1,game_z(q));
        }
        i=i+1;
    }
}
fn king_target(p) {
    // Follow the centre of the group, or the nearest threat if surrounded.
    let dx=0;let dz=0;let i=0;
    while i<humans {
        let q=actor(i);
        if living(q) && !load64(q+HIDDEN) {
            dx=dx+game_x(q);dz=dz+game_z(q);
        }
        i=i+1;
    }
    if dist2(dx,dz)<4000*4000 {
        let q=nearest_enemy(p,humans);
        if !q {return 0;}
        dx=game_x(q);dz=game_z(q);
    }
    turn_to(p,angle_toward(dx,-dz),0,1000);
}
fn king_impact_at(i,amount,knockback) {
    let q=actor(i);let p=sovereign();
    if !living(q) || actor_immunity(i) || (king_hits&(1<<i)) {return 0;}
    king_hits=king_hits|(1<<i);
    let dx=game_x(q);let dz=game_z(q);
    if defend(q,-dx,-dz,amount*100,0) {return 0;}
    if !hurt_player(q,p,amount) {return 0;}
    if knockback && living(q) {wand_impact(q,dx,300,dz);}
    actor_protect(i,24);return 1;
}
fn king_wave(elapsed) {
    if elapsed<0 {return 0;}
    let r=king_wave_speed*elapsed;
    if !elapsed {
        sounds=sounds|64|8192;
        let s= -1;
        while s<=1 {
            let p=sovereign();let a=load64(p+YAW)+s*18000;
            let x=render__sin(a)*4650/1000000;let z= -render__cos(a)*4650/1000000;
            carve_ground(x,0,z,70);burst(x,80,z,0xff842d);s=s+2;
        }
    }
    // Pass through each foundation exactly once as the front advances.
    // The thin timber joints shear and the upper stones scatter outward.
    if r>0 && r<=32000 {
        let j=0;
        while j<piece_count {
            let c=piece(j);
            if cy(c)==2000 {
                let d=render_root(dist2(cx(c),cz(c)));
                if d>r-king_wave_speed && d<=r {
                    strike_cell(c,61+55*(index_of(c)%2),0,cx(c),cz(c));
                }
            }
            j=j+1;
        }
    }
    let i=0;
    while i<humans {
        let q=actor(i);
        if living(q) && game_abs(render_root(range2(q,sovereign()))-r)<460 &&
            game_y(q)-ground_y(game_x(q),game_z(q))<=610 {
            king_impact_at(i,22,1);
        }
        i=i+1;
    }
}
fn king_spires() {
    let i=0;
    while i<humans {
        let mark=king_mark(i);
        if game_y(mark) {
            let j=0;
            while j<humans {
                let q=actor(j);
                if range2(q,mark)<king_pit*king_pit && game_y(q)<4700 {king_impact_at(j,25,1);}
                j=j+1;
            }
            burst(game_x(mark),450,game_z(mark),0xff9926);
            carve_ground(game_x(mark),0,game_z(mark),64);
        }
        i=i+1;
    }
    sounds=sounds|64|8192;
}
fn king_cast(p,q,kind) {
    let y=6200;let speed=270;let damage=19;
    if kind==STAFF {speed=332;damage=12;y=4750;}
    let dx=game_x(q);let dz=game_z(q);let dy=eye(q)-430-y;
    let d=as_max(1,render_root(dist2(dx,dz)+dy*dy));
    let b=launch(p,kind,speed,damage,4,270,dx*1000000/d,dy*1000000/d,dz*1000000/d);
    if b {
        store64(b+16,y);
        if kind==CAST_FLAME {store64(b+FIRE_POWER,31);}
    }
}
fn king_volley(p,elapsed,kind) {
    let i=0;
    while i<humans {
        let q=actor(i);
        if elapsed==i*3 && living(q) && !load64(q+HIDDEN) {king_cast(p,q,kind);}
        i=i+1;
    }
}
// The scheduler calls this after all human input and weapon contacts.
fn host_king(id,attack,age) {
    let p=actor(id);let elapsed=age-king_impact(attack);
    if age==1 {king_hits=0;sounds=sounds|262144;}
    if elapsed== -38 {sounds=sounds|524288;}
    if !elapsed {sounds=sounds|131072;}
    if elapsed< -30 || elapsed>48 {king_target(p);}
    if attack==1 {king_wave(elapsed);}
    if attack==2 {
        king_volley(p,elapsed,CAST_FLAME);
        if enraged() {king_volley(p,elapsed-45,CAST_FLAME);}
    }
    if attack==3 {
        if age==1 {king_mark_targets();}
        if elapsed==0 {king_spires();}
    }
    if attack==4 {
        if !elapsed {
            sounds=sounds|2|64;
            let i=0;
            while i<humans {
                let q=actor(i);
                if range2(p,q)<king_reach*king_reach && in_sweep(p,q) {king_impact_at(i,28,1);}
                i=i+1;
            }
        }
        king_volley(p,elapsed,STAFF);
    }
    return 1;
}
fn king_rules() {
    if living(sovereign()) {
        if !living_ally() {result= -1;}
        return 0;
    }
    // Cancel outstanding bolts on defeat. Leave the room live through
    // the collapse, so every observer sees the same final pose and burst.
    king_fall=king_fall+1;
    if king_fall==1 {
        bytes_fill(shots,0,shot_max*shot_bytes);sounds=sounds|262144;
    }
    if king_fall==48 {sounds=sounds|131072|64;}
    if king_fall==87 {sounds=sounds|131072|8192|4194304;burst(0,3200,0,0xffcd6c);}
    if king_fall>=162 {sounds=sounds|16;result=1;}
    return 1;
}
