// One protected lane. Seats 0..9 alternate sides, 10..13 are objectives,
// and 14..71 are reused for the advancing creep waves.
global lane_scratch=0;
global lane_waves=0;
global first_creep=14;
global market_open=0;
fn nexus(side) {return actor(9+side);}
fn tower(side) {return actor(11+side);}
fn advance_sign(side) {return side*2-3;}
fn lane_x(i) {
    let n=i/2;
    if n%2 {return (n+1)*840;}
    return -n*840;
}
fn lane_hero(i,class) {
    let side=i%2+1;let s=advance_sign(side);
    let p=init_fighter(i,WIZARD,side,class,lane_x(i)*s,0,-s*31400,180000*(side-1));
    store64(p+LEVEL,1);actor_prepare_bot(i,i*4+10,0);
    store64(p+STRAFE,lane_x(i)*s);store64(p+GOLD,25);
    if i<humans && start_slot==9 {equip_start(p);}
    walk_world(p,0,0,0,6);bounds(p);return p;
}
fn objective(i,side,kind,z,hp) {
    let p=init_fighter(i,kind,side,0,0,0,z,0);
    store64(p+24,1100);store64(p+32,3400);
    set_health(p,hp);store64(p+MAX_HP,hp);bounds(p);
}
fn lane_start() {
    if !lane_scratch {lane_scratch=alloc(fighter_bytes);}
    lane_waves=0;spawn_in=60;
    let i=0;
    while i<10 {
        let class=i/2%3;
        if i<humans {class=player_build(i);}
        lane_hero(i,class);i=i+1;
    }
    objective(10,1,CORE,37600,825);objective(11,2,CORE,-37600,825);
    objective(12,1,TOWER,17400,620);objective(13,2,TOWER,-17400,620);
}
fn price(n) {
    if n==6 {return 25;}
    if n==7 {return 70;}
    if n==8 {return 135;}
    if n==9 {if rules==DUNGEON {return 40;} return 110;}
    if n==10 {if rules==DUNGEON {return 220;} return 240;}
    return 0;
}
fn wares(n) {
    if n==6 {return POTION;}
    if n==7 {return HELM;}
    if n==8 {return PLATE;}
    if n==9 {return ARC;}
    return METHUSELAH;
}
fn market(p,n) {
    if n<=0 || n>10 || (rules!=MOBA && rules!=DUNGEON) || !living(p) {return 0;}
    if n<=5 {
        let skill=p+RANK+(n-1)*8;
        if !load64(p+POINTS) {notice(p,"Level up for a point");return 0;}
        if load64(skill)>=3 {notice(p,"Max rank");return 0;}
        store64(skill,load64(skill)+1);countdown(p+POINTS);notice(p,"Spell upgraded");
        if p==self() {sounds=sounds|512;}
        return 1;
    }
    if load64(p+GOLD)<price(n) {notice(p,"Need more gold");return 0;}
    if rules==DUNGEON && n==9 {
        let cap=load64(p+MAX_HP);
        if health(p)>=cap {notice(p,"Full health");return 0;}
        set_health(p,as_min(cap,health(p)+40));
        store64(p+GOLD,load64(p+GOLD)-price(n));
        notice(p,"+40 health");
        if p==self() {sounds=sounds|512;}
        return 1;
    }
    let k=wares(n);
    if (k==PLATE && load64(p+ROBE)==k) || (k==HELM && load64(p+HELMET)) {
        notice(p,"Already equipped");return 0;
    }
    let item=place_loot(game_x(p),game_z(p),k);
    if !item {notice(p,"Ground is full");return 0;}
    if !take(p,item) {make_item(item,0);return 0;}
    store64(p+GOLD,load64(p+GOLD)-price(n));return 1;
}
fn gain_xp(p,xp,gold) {
    store64(p+GOLD,load64(p+GOLD)+gold);
    let cap=8;if rules==DUNGEON {cap=10;}
    if load64(p+LEVEL)>=cap {return 0;}
    let value=load64(p+XP)+xp;
    while value>=100 && load64(p+LEVEL)<cap {
        value=value-100;store64(p+LEVEL,load64(p+LEVEL)+1);
        store64(p+POINTS,load64(p+POINTS)+1);
        store64(p+MAX_HP,load64(p+MAX_HP)+12);set_health(p,health(p)+12);
        if rules==DUNGEON {notice(p,"Level up   /   B for shrine");}
        else {notice(p,"Level up   /   B to upgrade");}
        if p==self() {sounds=sounds|16;}
    }
    if load64(p+LEVEL)>=cap {value=0;}
    store64(p+XP,value);
}
fn lane_death(victim,source) {
    let kind=species(victim);
    let i=0;
    while i<10 {
        let p=actor(i);
        if living(p) && hostile(p,victim) && (p==source || range2(p,victim)<=18500*18500) {
            let xp=24;let coins=12;
            if kind==WIZARD {xp=40;coins=22;}
            if kind==TOWER {xp=72;coins=65;}
            if p==source {coins=coins+18;xp=xp+16;}
            gain_xp(p,xp,coins);
        }
        i=i+1;
    }
}
fn lane_return(p) {
    bytes_copy(lane_scratch,p,fighter_bytes);
    lane_hero(seat(p),load64(p+CLASS));
    bytes_copy(p+BAG,lane_scratch+BAG,item_bytes*max_slots);
    bytes_copy(p+MAX_HP,lane_scratch+MAX_HP,88);
    store64(p+ROBE,load64(lane_scratch+ROBE));store64(p+HELMET,load64(lane_scratch+HELMET));
    store64(p+KILLS,load64(lane_scratch+KILLS));store64(p+BOTTLES,load64(lane_scratch+BOTTLES));
    set_health(p,load64(p+MAX_HP));actor_protect(seat(p),90);
    let n=1;
    while n<=max_slots {
        let slot=bag(p,n);store64(slot+LOADING,0);store64(slot+WAIT,0);
        if capacity(load64(slot)) && load64(slot)!=BOMB {store64(slot+AMMO,capacity(load64(slot)));}
        n=n+1;
    }
}
fn lane_wave() {
    let i=first_creep;let free=0;
    while i<max_fighters {
        if !living(actor(i)) {free=free+1;}
        i=i+1;
    }
    if free<8 {return 0;}
    let n=0;i=first_creep;
    while n<8 {
        if !living(actor(i)) {
            let side=n%2+1;let s=advance_sign(side);
            let p=init_fighter(i,CREEP,side,0,(n/2*2-3)*720*s,0,-s*29000,180000*(side-1));
            store64(p+24,280);store64(p+32,980);
            set_health(p,60+as_min(125,lane_waves*9));store64(p+MAX_HP,health(p));bounds(p);
            n=n+1;
        }
        i=i+1;
    }
    lane_waves=lane_waves+1;return 1;
}
fn lane_target(p) {
    let side=3-team(p);let focus=tower(side);
    if !living(focus) {focus=nexus(side);}
    let best=range2(p,focus);let i=0;
    while i<max_fighters {
        let q=actor(i);
        if living(q) && hostile(p,q) && !load64(q+HIDDEN) && species(q)!=CORE {
            let distance=range2(p,q);
            if distance<best {focus=q;best=distance;}
        }
        i=i+1;
    }
    return focus;
}
fn host_fort(id) {
    let p=actor(id);
    let q=lane_target(p);
    if rules==DUNGEON {q=nearest_enemy(p,humans);}
    if !q || range2(p,q)>14300*14300 || !see(p,q) {return 0;}
    let x=game_x(q)-game_x(p);let z=game_z(q)-game_z(p);
    let y=game_y(q)+load64(q+32)/2-eye(p);
    let d=as_max(1,render_root(dist2(x,z)+y*y));
    launch(p,27,720,32,3,45,x*1000000/d,y*1000000/d,z*1000000/d);
    return 1;
}
fn host_creep(id) {
    let p=actor(id);let attacked=0;
    let q=lane_target(p);
    let x=game_x(q)-game_x(p);let z=game_z(q)-game_z(p);
    let d=as_max(1,render_root(dist2(x,z)));
    let vx=0;let vz=0;
    if !stunned(p) {
        if d<1250+load64(q+24) && game_abs(game_y(q)-game_y(p))<1800 && see(p,q) {
            if !actor_windup(id) {
                if !defend(q,-x,-z,390,0) {hurt_player(q,p,12+lane_waves);}
                attacked=1;
            }
        }else {
            if d>6500 {
                x=as_clamp(-game_x(p)/3,-2000,2000);
                z=advance_sign(team(p))*8800;
                d=as_max(1,render_root(dist2(x,z)));
            }
            vx=x*76/d;vz=z*76/d;
            store64(p+WALK,(load64(p+WALK)+8600)%360000);
        }
    }
    store64(p+YAW,angle_toward(x,-z));
    let jump=0;
    if (tick+seat(p))%110==0 && (vx || vz) {jump=135;}
    walk_world(p,vx,vz,jump,6);bounds(p);return attacked;
}
fn host_shop(id) {
    let p=actor(id);
    if load64(p+POINTS) {
        let n=1;while n<5 && skill_rank(p,n)>=3 {n=n+1;}
        market(p,n);
    }
    if !load64(p+HELMET) && load64(p+GOLD)>=price(7) {market(p,7);}
    if !load64(p+ROBE) && load64(p+GOLD)>=price(8) {market(p,8);}
}
fn host_face_lane(id) {
    let p=actor(id);
    let x=as_clamp(load64(p+STRAFE)-game_x(p),-6200,6200);
    let z=advance_sign(team(p))*7600;
    turn_to(p,angle_toward(x,-z),0,6900);
}
fn host_lane_spawn() {
    spawn_in=as_max(0,spawn_in-1);
    if !spawn_in && lane_wave() {spawn_in=as_max(275,535-lane_waves*17);}
}
fn host_respawn(id) {
    if rules==CTF {return ctf_respawn(id);}
    return lane_return(actor(id));
}
fn lane_rules() {
    if !living(nexus(1)) {result=2;}
    if !living(nexus(2)) {result=1;}
    if !living(nexus(1)) && !living(nexus(2)) {result= -1;}
    if !result && tick>=10800 {
        let a=health(nexus(1))+health(tower(1));
        let b=health(nexus(2))+health(tower(2));
        result= -1;
        if a>b {result=1;}
        if b>a {result=2;}
    }
}
