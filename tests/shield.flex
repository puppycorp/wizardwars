// Fire parallel to the centre line from 18 m. Move the defender across
// the lane, leaving the incoming shot's speed and direction unchanged.
fn shield_trial(keys,offset,yaw,pitch,wall) {
    versus(0);let q=actor(1);move_to(q,offset,0,-9000,180000,0);
    if wall {put_cell(0,0,-10,ROCK);put_cell(0,1,-10,ROCK);rebuild();}
    run_action(FIRE,1,90);run_action(0,0,32);
    write_command(command(1),keys,keys,yaw,pitch,2);steps(1);
    write_command(command(1),keys,0,0,0,0);
    while tick<134 && !load64(q+SHIELD_FLASH) {step_world();}
    check(health(q)==100 && game_x(q)==offset && game_z(q)== -9000 && load64(q+SHIELD_FLASH)==shield_ticks,
        "guard takes the hit before movement integrates the impulse");
    return q;
}
fn balanced(kick,mass,delta) {
    return game_abs(kick*wizard_mass-mass*delta)<=wizard_mass/2;
}
fn shield_pose_checks() {
    let q=shield_trial(BLOCK,0,0,0,0);
    steps(3);camera_update();let state=checksum();effects();transfer(q);
    check(ward_flex(q)>700 && chest_lean< -10000 && knee_bend>150,
        "a heavy return folds the arm and rocks the defender onto the back foot");
    pose_phase=400;effects();transfer(q);
    check(checksum()==state && chest_lean<0 && game_scene_ok(scene),
        "sampling the shield between ticks leaves the impulse untouched");
    pose_phase=1000;steps(shield_ticks);transfer(q);
    check(!ward_flex(q) && chest_lean>0,"guard recovers its forward stance");
}
// Set the remaining budget after the parry opens. Only contact fees
// should change it, without regeneration or another tick of upkeep.
fn parry_bolt(held,budget,speed,mass,damage) {
    versus(0);let q=actor(1);
    equip(q,2);guard_input(q,held,BLOCK);set_mana(q,budget);
    let b=launch(self(),PULSE,speed,damage,mass,80,0,0,-1000000);
    store64(b+24,game_z(q)+900);
    return b;
}
fn shield_mana_checks() {
    let b=parry_bolt(BLOCK,10000,435,4,35);let q=actor(1);
    fly(b);check(reflected==1 && mana(q)==8840,"tap return costs 11.6 mana on impact");
    b=parry_bolt(BLOCK,10000,870,4,35);
    fly(b);check(reflected==1 && mana(q)==7680,"double speed doubles the return fee");
    b=parry_bolt(BLOCK,2900,435,10,1);
    fly(b);check(reflected==1 && !mana(q) && load64(q+VZ)== -138 && bolt_owner(b)==q,
        "exact budget returns the heavy shot regardless of its damage");
    b=parry_bolt(BLOCK,2899,435,10,85);
    fly(b);check(!load64(b) && mana(q)==1239 && !reflected && !parrying(q) &&
        health(q)==100 && load64(q+VZ)== -69 && bolt_owner(b)==self(),
        "a held guard can pay for absorption alone when the return is too expensive");
    b=parry_bolt(BLOCK,1659,435,10,85);
    fly(b);check(load64(b) && health(q)==100,"broken shield lets a bolt keep flying to the body");
    fly(b);check(!mana(q) && !guarding(q) && !parrying(q) &&
        health(q)==15 && !load64(q+VZ) && !reflected,"unaffordable guard breaks without deflecting");
    b=parry_bolt(0,2000,435,10,85);
    fly(b);fly(b);check(!parrying(q) && !reflected && health(q)==15,
        "a released parry has no sustained guard to fall back on");
    b=parry_bolt(BLOCK,5000,435,10,85);store64(b+BOUNCES,5);
    fly(b);check(!load64(b) && mana(q)==3340 && !reflected && parrying(q),
        "a spent projectile cannot charge a reflection fee");
    setup(MOBA,0);equip(self(),2);store64(self()+RANK+8,2);
    set_angles(self(),0,0);guard_input(self(),BLOCK,BLOCK);let before=mana(self());
    b=launch(actor(5),PULSE,435,85,10,80,0,0,1000000);
    store64(b+8,game_x(self()));store64(b+24,game_z(self())-900);fly(b);
    check(reflected==1 && before-mana(self())==2204 && load64(self()+VZ)==138,
        "two Shield upgrades discount the return without reducing recoil");
}
fn wing_checks() {
    let q=shield_trial(BLOCK,120,0,0,0);let b=bolt(0);
    check(load64(q+WARD_U)==120 && !load64(b+32) && load64(b+48)==435 &&
        load64(q+VZ)== -138 && load64(q+SHIELD_PAID)==2900,"flat strip returns along the crosshair");
    q=shield_trial(BLOCK,800,0,0,0);
    let side=load64(b+32);let cost=load64(q+SHIELD_PAID);let push=dist2(load64(q+VX),load64(q+VZ));
    check(side<0 && side> -435 && load64(b+48)>0 && cost<2900 && push<138*138,
        "the wing redirects a parallel shot with a smaller fee and recoil");
    q=shield_trial(BLOCK,1200,0,0,0);
    let u=load64(q+WARD_U);let x=load64(b+32);let z=load64(b+48);
    let vx=load64(q+VX);let vz=load64(q+VZ);let paid=load64(q+SHIELD_PAID);
    check(u>800 && u<ward_radius && x<side && z>0 && z<200 && paid<cost && dist2(vx,vz)<push &&
        balanced(vx,10,-x) && balanced(vz,10,-435-z),"a wider deflection spends less and balances both axes");
    check(reflected==1 && bolt_owner(b)==q && load64(b+FIRE_POWER)==90 && game_abs(render_root(dist2(x,z))-435)<=1,
        "glancing returns preserve the charged projectile and speed");
    let s=spark((next_spark+31)%32);
    check(load64(s+8)==game_x(q)-u && load64(s+24)==game_z(q)+ward_depth(u),
        "a hit sparks on the curved surface");
    let victim=init_fighter(71,TROLL,team(self()),0,-4000,0,-6500,0);let hp=health(victim);
    stun(victim,90);steps(1);
    check(game_x(q)==1200+vx && game_z(q)== -9000+vz,"the defender slides away from the departing shot");
    steps(12);
    check(health(victim)<hp && health(self())==100,"the deflected bolt can strike a third target");
    q=shield_trial(BLOCK,-1200,0,0,0);
    check(load64(q+WARD_U)== -u && load64(b+32)== -x && load64(b+48)==z &&
        load64(q+VX)== -vx && load64(q+VZ)==vz && load64(q+SHIELD_PAID)==paid,
        "opposite wings mirror both velocities and charge the same amount");

    // Narrow, fast bolts can miss the body entirely. Budget for an edge
    // deflection, but not the 11.6 mana a straight return would cost.
    b=parry_bolt(BLOCK,1000,435,4,35);store64(b+8,-800);fly(b);
    check(reflected==1 && mana(q)==44 && health(q)==100 && load64(b+32)< -400,
        "a cheap edge return succeeds without falling back to absorption");
    b=parry_bolt(BLOCK,1,435,4,35);store64(b+8,-800);fly(b);fly(b);fly(b);
    check(!guarding(q) && !mana(q) && !reflected && health(q)==100 && load64(b),
        "a glancing miss after a shield breaks does not become a body hit");
    b=parry_bolt(BLOCK,5000,1800,4,35);store64(b+8,-900);fly(b);
    check(!reflected && mana(q)==5000 && load64(b) && health(q)==100,
        "a shot above the curved rim passes by");
    // At 504 mm above the rim a 630 mm core touches it 378 mm in
    // front of the shield (a 3-4-5 triangle), not a whole radius early.
    let top=ward_height(q)+ward_radius;let start=game_z(q)+ward_reach+755;
    let at=ward_contact(q,0,top+504,start,0,0,-600,630);
    check(game_abs(755-600*at/1000000-378)<=3,"round cores only clip the rim at the actual contact depth");
    check(ward_contact(q,0,top+631,start,0,0,-900,630)>1000000 &&
        ward_contact(q,0,top+700,start,0,-400,-900,630)<1000000,
        "a high shot clears the ward and a descending shot catches its top");
    b=parry_bolt(BLOCK,10000,2400,2,9);set_angles(q,90000,0);
    game_vector(b+8,1600,eye(q),-8200);game_vector(b+32,-2400,0,0);fly(b);
    check(reflected==1 && load64(b+48)>2100 && load64(b+32)>0 && load64(q+VX)<0 && load64(q+VZ)<0,
        "swept contact and lateral return rotate with the guard");
    b=parry_bolt(BLOCK,10000,2400,2,9);put_cell(0,0,-7,ROCK);put_cell(0,1,-7,ROCK);rebuild();
    store64(b+24,-6200);fly(b);
    check(!load64(b) && !reflected && mana(q)==10000 && health(q)==100,
        "cover in front of the ward intercepts a fast shot first");
}
fn shield_checks() {
    let q=shield_trial(FIRE,0,0,0,0);let b=bolt(0);
    let stopped=load64(q+VZ);
    check(!load64(b) && !reflected && stopped== -69 && !load64(q+VX) && !load64(q+40) &&
        load64(q+SHIELD_PAID)==1660,
        "stopping a full Firebolt transfers its momentum to the wizard");
    steps(35);
    check(game_z(q)== -9392 && !load64(q+VZ) && !load64(q+SHIELD_FLASH),
        "ground drag brings a held ward to rest without a second kick");

    q=shield_trial(BLOCK,0,0,0,0);
    let straight=load64(q+SHIELD_PAID);
    check(load64(q+VZ)==stopped*2 && bolt_owner(b)==q && load64(b+48)==435 &&
        load64(b+FIRE_POWER)==90,"straight return transfers twice the momentum");
    let contact=spark((next_spark+31)%32);
    check((sounds&65536) && load64(contact+24)==game_z(q)+ward_reach &&
        game_abs(load64(b+24)-load64(contact+24)-630)<=1,
        "sparks land on the ward with the charged core one radius away");
    write_command(command(1),0,0,0,0,0);steps(35);
    check(game_z(q)== -9848 && !load64(q+VZ),"releasing the shield does not cancel recoil");

    q=shield_trial(BLOCK,1043,45000,-30000,0);
    let vx=load64(q+VX);let vy=load64(q+40);let vz=load64(q+VZ);let m=load64(b+MASS);
    check(vx>0 && vy>0 && vz<stopped && vz>stopped*2 && balanced(vx,m,-load64(b+32)) &&
        balanced(vy,m,-load64(b+40)) && balanced(vz,m,-435-load64(b+48)),
        "aimed parry balances the actual return velocity on all three axes");
    check(straight==2900 && load64(q+SHIELD_PAID)==2601,"angled aim through the flat centre costs less");
    steps(1);
    check(game_x(q)==1043+vx && game_y(q)>0 && game_z(q)== -9000+vz,
        "downward return kicks the wizard up and sideways");

    q=shield_trial(BLOCK,0,0,0,1);steps(45);
    check(game_z(q)== -9180 && health(q)==100 && health(self())==15 && !load64(q+VZ) &&
        load8(site(0,1,-10))==ROCK,"wall arrests recoil without catching the returned Firebolt");

    // Isolate momentum from damage, existing motion and the side of impact.
    versus(0);equip(q,2);guard_input(q,ALT,0);store64(q+VZ,17);
    b=launch(self(),PULSE,630,1,3,80,0,0,-1000000);
    check(apply_hit(b,q,self())==1 && load64(q+VZ)== -13,"guard adds to existing momentum");
    b=launch(self(),PULSE,315,90,6,80,0,0,1000000);
    check(apply_hit(b,q,self())==1 && load64(q+VZ)==17 && !game_z(q+SHIELD_PUSH) &&
        load64(q+SHIELD_PAID)==3360 && health(q)==100,"opposite hits cancel the push but both cost mana");
    guard_input(q,FIRE,0);
    b=launch(self(),PULSE,630,9,3,80,0,0,1000000);
    store64(b+24,game_z(q)-900);fly(b);
    check(!load64(b) && health(q)==91 && load64(q+VZ)==17,
        "a rear hit bypasses a frontal shield without guard recoil");
    set_mana(q,1);
    b=launch(self(),PULSE,630,9,3,80,0,0,-1000000);
    store64(b+24,game_z(q)+900);fly(b);
    check(!load64(b) && !guarding(q) && health(q)==82 && load64(q+VZ)==17,
        "a broken shield transfers no guard impulse");

    setup(SANDBOX,0);
    spawn_fragment(0,750,8270,ROCK,199,0,6,297);run_action(BLOCK,0,1);
    check(load64(chunk(0)+80)== -97 && load64(self()+VZ)==44 && load64(self()+40)== -4,
        "stone transfers the change from 297 to -99 before drag, including upward bounce");
    check(mana(self())==10000-450-16-1138,"debris fee includes the rebound on every axis");
    shield_mana_checks();
    wing_checks();
}
