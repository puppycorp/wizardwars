// Check what both cameras actually submit around every strike, including
// the harmless anticipation and the first tick of recovery.
fn pose_checks() {
    let style=0;
    while style<4 {
        versus(0);let p=self();let keys=FIRE;
        if style==1 {keys=THIRD;}
        if style==2 {make_item(bag(p,8),METHUSELAH);}
        if style==3 {make_item(bag(p,8),SPEAR);}
        set_angles(p,0,-4100);
        let last=alloc(24);
        let n=1;
        while n<=43 {
            run_action(keys,8,1);camera_update();effects();
            let f=actor_frame(0);let form=actor_form(0);
            let b=drawn_blade(p);let i=0;
            while i<24 {
                check(game_abs(load64(grips+i)*2-load64(b+i))<=12,"hand stays on the hilt");
                i=i+8;
            }
            if (form<=2 && f>=3 && f<=9) || (form>=3 && f>=16 && f<=24) || actor_recoil(0) {
                check(b==blade_at(0,0),"visible weapon follows the damaging sweep and recoil");
            }
            if !style && (n==19 || n==24) {
                check(range2(last,b)<110*110 && game_abs(game_y(last)-game_y(b))<110,
                    "the rising cut picks up from the low guard");
            }
            if n==7 && !style {
                check(trail_start<game_count(scene),"trail on a sweeping blade");
                let count=game_count(scene);let state=checksum();effects();
                check(count==game_count(scene) && state==checksum(),"a second camera cannot advance the swing");
                pose_phase=375;effects();
                let edge=drawn_blade(p);let before=blade_at(0,1);let now=blade_at(0,0);
                let tip=game_vertices(scene)+(game_count(scene)-10)*16;
                i=0;
                while i<24 {
                    let at=B_TIP+i;
                    let expected=blend_thousand(load64(before+at),load64(now+at),pose_phase);
                    check(load64(edge+at)==expected && signed_short(tip+i/4)==expected/2,
                        "subframe blade and trail follow the same collision sample");
                    check(game_abs(load64(grips+i)*2-load64(edge+i))<=12,"subframe grip");
                    i=i+8;
                }
                check(checksum()==state,"interpolation is display only");
                pose_phase=1000;
            }
            if !form || style==3 || actor_recoil(0)>1 {
                check(game_count(scene)==trail_start,"stale blade trail");
            }
            check(game_scene_ok(scene),"attack fits in scene");
            bytes_copy(last,b,24);n=n+1;
        }
        style=style+1;
    }
    versus(0);tap(FIRE,8);steps(40);camera_update();effects();transfer(self());
    check(actor_combo(0)>1 && !follow,"late combo starts after returning to rest");
    tap(FIRE,8);camera_update();effects();transfer(self());
    check(actor_form(0)==2 && follow<400,"late return cut blends from rest");
    versus(0);put_cell(0,0,7,ROCK);put_cell(0,1,7,ROCK);rebuild();
    tap(FIRE,8);steps(6);camera_update();pose_phase=275;effects();
    check(actor_recoil(0) && drawn_blade(self())==blade_at(0,0),"blocked edge stops at the wall");
    pose_phase=1000;
}

// Fixed-tick combat exercised through the same command path as a LAN match.
fn blade_checks() {
    versus(0);let p=self();let q=actor(1);
    move_to(q,0,0,6850,180000,0);
    let other=init_fighter(71,TROLL,2,0,-1750,0,8450,0);
    run_action(FIRE,8,3);
    check(actor_form(0)==1 && actor_frame(0)==3 && health(q)==100 && health(other)==100,"harmless backswing");
    run_action(FIRE,0,7);
    check(health(q)==57 && health(other)==57 && actor_hits_a(0) && actor_hits_b(0),
        "one hit per target including the far end of the swing and seat 71");
    run_action(FIRE,0,14);
    check(actor_form(0)==2 && actor_frame(0)==1,"held primary chains into the rising cut");
    run_action(0,0,11);
    check(health(q)==14 && health(other)==14,"return swing has fresh hit credits");
    steps(50);tap(FIRE,8);
    check(actor_form(0)==1,"idle resets the combo");

    // A very narrow hitbox between two sampled poses. Neither endpoint
    // touches, so this catches accidental regression to discrete tests.
    restart(235);store64(q+24,1);move_to(q,590,0,7120,180000,0);
    tap(FIRE,8);steps(5);
    check(blade_contact(blade_at(0,1),q+BOX)>2000000 && blade_contact(blade_at(0,0),q+BOX)>2000000 &&
        health(q)==57,"sweep hits between two frames");
    restart(235);move_to(q,0,0,6850,180000,0);
    write_command(command(1),PRONE,PRONE,0,0,0);tap(FIRE,8);
    write_command(command(1),0,0,0,0,0);steps(11);
    check(load64(q+STANCE)==2 && health(q)==100,"a level slash goes above a prone target");
    set_angles(p,0,-14000);steps(40);tap(FIRE,8);steps(9);
    check(health(q)==57,"aim down to hit the prone target");

    restart(235);move_to(q,1160,0,7440,180000,0);
    tap(THIRD,8);steps(24);
    check(health(q)==100,"overhead cut misses off-axis target inside old reach");
    restart(235);move_to(q,0,0,6850,180000,0);
    tap(THIRD,8);steps(11);stun(p,30);steps(15);
    check(!actor_frame(0) && health(q)==100,"stun interrupts the windup");
    restart(235);move_to(q,0,0,6850,180000,0);
    tap(FIRE,8);run_action(ALT,0,8);
    check(guarding(p) && !actor_frame(0) && health(q)==100,"guard cancels the cut");
    restart(235);move_to(q,0,0,6100,180000,0);
    put_cell(0,0,7,ROCK);put_cell(0,1,7,ROCK);rebuild();
    tap(FIRE,8);steps(6);
    check(health(q)==100 && actor_recoil(0) &&
        (load8(site(0,1,7)+1)<100 || load8(site(0,0,7)+1)<100),"the first solid stops the blade and takes damage");
    restart(235);move_to(q,0,0,6850,180000,0);
    tap(FIRE,8);steps(4);
    write_command(command(1),ALT,ALT,0,0,8);step_pair();
    check(health(q)==100 && stunned(p) && actor_recoil(0) && !parrying(q),"timed katana parry staggers the attacker");
    restart(235);move_to(q,0,0,6850,180000,0);
    write_command(command(1),ALT,ALT,0,0,8);step_pair();
    write_command(command(1),ALT,0,0,0,0);steps(13);tap(FIRE,8);steps(7);
    check(health(q)==100 && !stunned(p) && actor_recoil(0) && mana(q)<9500,"held block absorbs without a parry");
    versus(2);move_to(q,0,0,6750,180000,0);tap(FIRE,8);steps(24);
    check(health(q)==36,"Methuselah uses the wider sweep");
    versus(0);make_item(bag(p,8),SPEAR);move_to(q,0,0,5610,180000,0);
    tap(FIRE,8);steps(24);check(health(q)==48,"the extended thrust reaches past a katana");
}
fn training_orc() {
    setup(SURVIVAL,0);spawn_in=5000;
    return add_mob(0,0,-1600,TROLL);
}
fn orc_checks() {
    let m=training_orc();let p=self();let index=seat(m);
    let slam=orc_impact_tick(1);let sweep=orc_impact_tick(2);
    steps(slam-1);
    check(actor_heavy(index)==1 && actor_windup(index)==slam-1 && health(p)==100,"slam telegraph cannot deal damage");
    steps(1);check(health(p)==62,"slam lands on its impact frame");
    steps(orc_duration(1)-slam);
    check(!actor_windup(index) && health(p)==62 && game_z(m)== -1600,"orc recovers in place after one impact");
    steps(sweep-1);check(actor_heavy(index)==2 && health(p)==62,"sweep has a distinct warning");
    steps(1);check(health(p)==32,"sweeping hook connects once");
    m=training_orc();steps(orc_duration(1)+sweep-8);tap(PRONE,0);steps(7);
    check(health(p)==62 && load64(p+STANCE)==2,"going prone ducks the sweep");
    m=training_orc();steps(15);
    let heading=load64(m+YAW);let x=orc_center_x(m,1);let z=orc_center_z(m,1);
    run_action(8,0,16);run_action(0,0,slam-31);
    check(health(p)==100 && !in_orc_attack(m,p,1) && load64(m+YAW)==heading &&
          orc_center_x(m,1)==x && orc_center_z(m,1)==z,"walking sideways dodges the locked slam");
    run_action(4,0,16);
    check(health(p)==100 && in_orc_attack(m,p,1),"step back into the recovery window safely");
    run_action(0,0,orc_duration(1)-slam-16+sweep-6);
    run_action(2|DASH,0,6);
    check(health(p)==100 && !in_orc_attack(m,p,2),"back dash escapes the wide sweep");
    m=training_orc();steps(slam-10);tap(JUMP,0);steps(9);
    check(health(p)==100 && game_y(p)>630,"jump clears the ground impact");
    m=training_orc();steps(slam-9);stun(m,20);steps(10);
    check(health(p)==100 && !actor_windup(index),"stun interrupts an orc attack");
    m=training_orc();steps(slam-2);run_action(BLOCK,0,2);
    check(health(p)==100 && stunned(m) && !parrying(p),"timed guard turns the slam into a counter window");
    m=training_orc();steps(slam-3);put_cell(0,0,-1,ROCK);put_cell(0,1,-1,ROCK);rebuild();steps(3);
    check(health(p)==100,"solid cover protects inside a marked zone");
    rules=SURVIVAL;humans=2;restart(235);spawn_in=5000;
    move_to(p,0,0,0,0,0);move_to(actor(1),400,0,0,0,0);
    m=add_mob(0,0,-1600,TROLL);steps(slam);
    check(health(p)==62 && health(actor(1))==62,"both players in the slam take the same hit");
}
