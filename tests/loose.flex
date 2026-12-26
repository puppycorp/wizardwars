// Drive the real slot controls and swept hits. Place one piece at the
// hover point so the same throw can be compared against shields and dodges.
fn prop_duel(part) {
    impact_duel();move_to(actor(1),0,0,800,180000,0);
    equip(self(),5);
    return make_impact_piece(actor(1),part,1460,0,1450,5300,150,0,0,0,0,0,150);
}
fn loose_gravity() {
    let s=prop_duel(1);let p=self();let q=actor(1);
    let id=sighted_object(p,12000);
    check(loose_handle(id) && object_body(id)==s && grab_mass(id)==4,"Gravity targets a detached head");
    store64(s+120,2);
    run_action(FIRE,5,4);
    check(load64(p+GRAB)==id && load64(grab_owner(id))==1 && !load64(s+IMPACT_TIME) &&
        load64(s+120)>=120,"hold the same body past its expiry");
    check(sighted_object(q,12000)!=id && free_prop(128+loot_max+id-loose_first)!=id,
        "another caster cannot steal a held part");
    let h=checksum();store64(s+72,1);check(h!=checksum(),"motion is part of the shared state");
    store64(s+72,0);
    run_action(FIRE|ALT,0,1);
    check(!load64(p+GRAB) && !load64(s+96) && load64(s+IMPACT_TIME) &&
        source_actor(load64(s+THROWN_BY))==p && load64(s+S_SPIN),"a deliberate throw releases with spin and credit");
    run_action(0,0,17);
    check(health(q)>0 && health(q)<100 && health(p)==100 && !load64(s+IMPACT_TIME) &&
        load64(s+80)>0 && load64(p+HIT),"a head scores one normal hit and rebounds");
    let hp=health(q);steps(18);check(health(q)==hp,"rebound is no longer armed");
    // Both casters use their own input stream. A catch must cancel the
    // incoming hit and only the return throw should earn damage credit.
    s=prop_duel(1);make_item(bag(q,5),GRAVITY);
    run_action(FIRE,5,2);id=load64(p+GRAB);
    run_action(FIRE|ALT,0,1);run_action(0,0,4);
    write_command(command(1),FIRE,FIRE,0,0,5);steps(1);
    check(load64(q+GRAB)==id && load64(s+96)==2 && !load64(s+IMPACT_TIME) && health(q)==100,
        "the other player can intercept an incoming head before it hits");
    write_command(command(1),FIRE|ALT,ALT,0,0,0);steps(1);
    check(source_actor(load64(s+THROWN_BY))==q && load64(s+80)>0,"a return throw changes direction and owner");
    write_command(command(1),0,0,0,0,0);steps(25);
    check(health(p)<100 && health(q)==100 && !load64(s+IMPACT_TIME),
        "only the original thrower takes damage after an interception");
    s=prop_duel(4);run_action(FIRE,5,2);
    write_command(command(1),BLOCK,BLOCK,0,0,0);
    run_action(FIRE|ALT,0,1);
    write_command(command(1),BLOCK,0,0,0,0);run_action(0,0,21);
    check(health(q)==100 && mana(q)<10000 && !load64(s+IMPACT_TIME) && load64(s+80)>0,
        "a shield catches thrown ice");
    s=prop_duel(5);store64(s+80,-320);steps(20);
    check(health(q)==100,"ice from a shatter cannot cause an unearned hit");
    s=prop_duel(4);run_action(FIRE,5,1);let y=game_y(s);
    run_action(FIRE|THIRD,0,1);run_action(0,0,9);
    check(!load64(p+GRAB) && !load64(s+IMPACT_TIME) && game_y(s)>y+70,"inverse gravity raises ice without arming it");
    s=prop_duel(2);run_action(FIRE,5,2);run_action(0,1,1);
    check(!load64(s+96) && !load64(p+GRAB) && !load64(s+IMPACT_TIME),"switching spells simply drops an arm");
}
fn loose_contacts_test() {
    let a=prop_duel(6);
    let b=make_impact_piece(actor(1),7,8,0,1450,4900,150,0,0,0,375,0,150);
    store64(a+80,-375);steps(1);
    check(load64(a+80)>0 && load64(b+80)<0 && health(actor(1))==100,
        "opposing pieces collide even when both cross the contact point in one tick");
    steps(3);
    check(game_z(a)>game_z(b)+290 && load64(a+80)>0 && load64(b+80)<0,
        "parts stay on the original sides and cannot hit twice while separating");
    a=prop_duel(6);let p=self();let q=actor(1);
    run_action(FIRE,5,1);let id=load64(p+GRAB);
    let old=actor_address(1);init_fighter(1,WIZARD,2,1,0,0,800,180000);
    check(actor_address(1)!=old && load64(p+GRAB)==id && load64(a+96)==1,
        "a respawn cannot erase another player's held shard");
    let i=0;
    while i<loose_max {
        make_impact_piece(q,8,0,1600,430,700,110,0,0,0,0,0,100);i=i+1;
    }
    check(object_body(id)==a && load64(a+64)==6 && load64(a+96)==1,"the ring never recycles a held slot");
    freeze_fighter(p,q);
    check(!load64(p+GRAB) && !load64(a+96),"freezing the caster cancels the hold");
    reset_round();
    check(!load64(a+120) && !sighted_object(self(),12000),"round reset retires the old handle");
    a=prop_duel(4);
    game_solid(solids,-1200,0,6300,1200,3500,6800);game_spatial_build(regions);
    check(!loose_handle(sighted_object(p,12000)) && !loose_visible(a,game_x(p),eye(p),game_z(p)),
        "unbroken cover stops both direct capture and the wand");
}

fn loose_wand() {
    let s=prop_duel(1);let p=self();let q=actor(1);
    equip(p,6);tap(0,13);steps(9);
    check(loose_handle(load64(p+GRAB)) && load64(s+96)==1 && load64(p+LEV_DIST)>0,
        "wand levitation catches a falling piece with the real projectile");
    let y=game_y(s);steps(9);
    check(game_y(s)>y && load64(p+CHANNEL)==LEVITATE && !load64(s+IMPACT_TIME),
        "the wand lifts its catch above the aim line");
    set_angles(p,56000,0);steps(1);tap(0,13);
    check(!load64(s+96) && !load64(p+GRAB) && load64(s+IMPACT_TIME) && load64(s+72)>90,
        "a fast wand release slings the part in the direction of the swing");
    s=prop_duel(1);equip(p,6);tap(0,13);steps(24);
    check(load64(s+96)==1,"the wand steadies its catch");
    y=game_y(s);tap(0,13);steps(10);
    check(!load64(s+96) && !load64(s+IMPACT_TIME) && game_y(s)<y-100,
        "a gentle wand release drops the piece without reversing gravity");
    s=prop_duel(5);run_action(FIRE,5,1);
    set_angles(p,-50000,0);steps(1);run_action(0,0,1);
    check(!load64(s+96) && load64(s+IMPACT_TIME) && load64(s+72)< -90,
        "a fast Gravity release arms a shard");
    s=prop_duel(1);run_action(FIRE,5,1);
    hurt_from(p,q,200,ARC,0,0,140);
    check(!load64(s+96) && !load64(p+GRAB),"a fallen caster releases a held head");
    s=prop_duel(1);run_action(FIRE,5,2);run_action(FIRE|ALT,0,1);
    set_health(p,0);init_fighter(0,WIZARD,1,0,0,0,9000,0);run_action(0,0,20);
    check(health(q)==100,"a new occupant never inherits a throw from a previous life");
    s=prop_duel(4);equip(p,3);make_item(bag(p,3),LASSO);
    let id=sighted_object(p,26000);let a=end_a(p);
    check(aim_end(p,a) && load64(a+32)==id && refresh_end(a),"lasso can attach to a loose shard");
    store64(p+ROPE,1);store64(s+120,1);step_wizard_pieces();
    check(!refresh_end(a) && !load64(p+ROPE),"a melting piece releases its tether");
}
