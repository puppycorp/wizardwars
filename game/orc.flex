import "combat.flex";

// The ground marking and the damage test share this locked local frame.
// Slams land ahead of the feet. Hooks cover a wide forward sector.
global slam_offset=1330;
global slam_radius=1220;
global hook_radius=2260;
fn orc_center_x(p,style) {
    if style==1 {return game_x(p)+load64(p+AIM_X)*slam_offset/1000000;}
    return game_x(p);
}
fn orc_center_z(p,style) {
    if style==1 {return game_z(p)+load64(p+AIM_Z)*slam_offset/1000000;}
    return game_z(p);
}
fn orc_radius(style) {
    if style==1 {return slam_radius;}
    return hook_radius;
}
fn in_orc_attack(p,q,style) {
    let x=game_x(q)-orc_center_x(p,style);let z=game_z(q)-orc_center_z(p,style);
    let r=orc_radius(style);let d=dist2(x,z);
    if d>r*r {return 0;}
    let y=game_y(q)-game_y(p);
    if style==1 {return y>= -500 && y<=630;}
    return in_sweep(p,q);
}
fn in_sweep(p,q) {
    let x=game_x(q)-game_x(p);let z=game_z(q)-game_z(p);let y=game_y(q)-game_y(p);
    let forward=x*load64(p+AIM_X)+z*load64(p+AIM_Z);
    return forward>=render_root(dist2(x,z))*300000 && y<=1250 && y+load64(q+32)>=890;
}
fn orc_impact(p,style,damage) {
    let x=orc_center_x(p,style);let z=orc_center_z(p,style);
    let y=game_y(p)+90;
    if style==2 {y=y+965;x=x+load64(p+AIM_X)/710;z=z+load64(p+AIM_Z)/710;}
    burst(x,y,z,0xffac4d);
    if range2(p,self())<324000000 {sounds=sounds|64;}
    let i=0;
    while i<humans {
        let q=actor(i);
        if living(q) && hostile(p,q) && !actor_immunity(i) && in_orc_attack(p,q,style) && see(p,q) {
            let dx=game_x(p)-game_x(q);let dz=game_z(p)-game_z(q);
            if parrying(q) && facing(q,dx,dz) && actor_melee_parry(i) {
                stun(p,55);notice(q,"Parry");sounds=sounds|1024;
                burst(game_x(q),eye(q),game_z(q),0xffec94);
            }else if !defend(q,dx,dz,damage*100,0) {
                hurt_player(q,p,damage);actor_protect(i,28);
            }
        }
        i=i+1;
    }
}
fn orc_turn(p,index) {
    walk_world(p,0,0,0,6);bounds(p);
    let sev=load64(p+SEVERED)&7;
    let helpless=stunned(p) || !game_grounded(p) || (sev&6)==6;
    let damage=actor_heavy_attack(index,helpless);
    if actor_windup(index)==1 && range2(p,self())<144000000 {sounds=sounds|4096;}
    if damage {
        if sev&6 {damage=as_max(1,damage*65/100);}
        orc_impact(p,actor_heavy(index),damage);
    }
    return 0;
}
