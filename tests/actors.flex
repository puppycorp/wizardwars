// Exercise the linked SetaScript handlers directly as well as through a match.
fn actor_checks() {
    versus(0);
    let p=actor(0);let q=actor(1);
    let a=actor_address(0);let b=actor_address(1);
    check(a && b && a!=b && actor_resolve(a)==0 && actor_resolve(b)==1,"actor addresses");
    check(!actor_address(-1) && !actor_address(max_fighters) && !actor_address(2),"missing actors");
    check(!actor_accepts(0) && !actor_accepts(-1) && !actor_accepts(1),"invalid mail addresses");
    check(!actor_spawn(-1,WIZARD,1,1) && !actor_spawn(72,WIZARD,2,1) &&
        !actor_spawn(0,77,1,1) && actor_address(0)==a,"bad spawn preserves actor");
    let before=checksum();
    check(!actor_on_damage(b,0,0,0) && !actor_spend(0,-1) && !actor_spend(0,10001) &&
        checksum()==before,"rejected damage and costs have no effect");
    check(actor_spend(1,50) && checksum()!=before,"mana changes LAN checksum");
    set_mana(q,10000);check(checksum()==before,"restoring actor state restores checksum");
    store64(q+HELMET,1);store64(q+ROBE,PLATE);
    check(actor_on_damage(b,a,50,tick) && health(q)==66 && health(p)==100 &&
        load64(p+HIT)==9 && load64(q+HURT)==16,"addressed damage, armor and hit feedback");
    actor_protect(1,1);
    check(!actor_on_damage(b,a,20,tick) && health(q)==66,"actor immunity");
    actor_begin(1,0);
    check(actor_on_damage(b,a,1,tick) && health(q)==65,"immunity expires on the next turn");
    check(actor_valid_input(1048575,1048575,-360000,180000,13) &&
        !actor_valid_input(1048576,0,0,0,1) && !actor_valid_input(0,-1,0,0,0) &&
        !actor_valid_input(0,0,360001,0,0) && !actor_valid_input(0,0,0,-180001,0),
        "command bounds");
    check(!actor_send_input(a,0,0,0,0,21) && !actor_send_input(a,0,0,0,0,14),"no invalid slots");
    check(actor_send_input(a,0,0,11700,-6300,2) && !actor_send_input(a,FIRE,FIRE,0,0,1),
        "one command in each mailbox");
    check(ability(p)==CAST_FLAME && !load64(p+YAW) && !load64(bolt(0)),"mail delivery is deferred");
    check(actor_take_input(0,1) && !actor_take_input(0,1) && ability(p)==WARD &&
        load64(p+YAW)==11700 && load64(p+PITCH)== -6300 && !load64(bolt(0)),"deliver input once");
    check(actor_send_input(a,FIRE,FIRE,0,0,1) && actor_send_strike(a,1) &&
        !actor_send_strike(a,2) && !actor_send_strike(b,3),"bounded strike mailbox");
    let pitch=load64(q+PITCH);
    check(actor_send_input(b,0,0,0,2500,2) && actor_send_strike(b,2) &&
        !actor_send_strike(b,1) && actor_strike(0)==1 && actor_strike(1)==2,
        "each seat owns independent input and strike inboxes");
    actor_prepare_bot(1,17,4);
    actor_prepare_bot(0,34,8);actor_on_guard(0,1,1,0,0);actor_on_stun(a,50);
    init_fighter(0,WIZARD,2,1,0,0,9000,0);
    let replacement=actor_address(0);
    check(replacement!=a && actor_resolve(a)== -1 && actor_accepts(replacement),"reused seat has fresh identity");
    check(!actor_accepts(a) && !actor_on_damage(a,b,50,tick) && !actor_on_damage(b,a,50,tick) && !actor_on_stun(a,30) &&
        !actor_send_input(a,FIRE,FIRE,0,0,1) && !actor_send_strike(a,2),"reject stale messages");
    check(!actor_take_input(0,1) && !actor_strike(0) && !stunned(p) && !guarding(p) &&
        !parrying(p) && !parry_cooldown(p) && !actor_trigger(0) && !actor_sidestep(0) &&
        mana(p)==10000 && health(p)==100 && team(p)==2,"spawn resets mail, defenses and timers");
    check(actor_address(1)==b && actor_trigger(1)==17 && actor_sidestep(1)==4 &&
        actor_take_input(1,1) && load64(q+PITCH)==pitch+2500 && !actor_take_input(1,1),
        "replacing one fighter preserves the other brain and queued command");
    check(actor_strike(1)==2 && actors_resolve()==1 && !actor_strike(1) && !actors_resolve(),
        "only the surviving seat's queued strike resolves and it runs once");

    versus(0);a=actor_address(0);
    let shot=cast(p,CAST_FLAME,540,35,1,100);
    hurt_player(p,q,9999);
    check(!actor_accepts(a) && !actor_send_input(a,0,0,0,0,0) && !actor_on_damage(a,b,10,tick),
        "a fallen actor no longer receives input or damage");
    fly(shot);check(load64(shot)==99 && bolt_owner(shot)==p,"committed projectile outlives caster");
    init_fighter(0,WIZARD,1,0,0,0,9000,0);
    check(!bolt_owner(shot),"replacement does not inherit projectile");
    fly(shot);check(!load64(shot) && health(q)==100,"retire stale projectile");
    a=actor_address(0);check(actor_send_input(a,FIRE,FIRE,0,0,1),"queue before restart");
    restart(235);
    check(!actor_accepts(a) && !actor_take_input(0,1) && !actor_strike(0),"round clears previous mail");

    setup(SURVIVAL,0);
    let m=add_mob(0,0,-5000,SPIDER);let id=seat(m);
    check(health(m)==45 && !actor_send_input(actor_address(id),FIRE,0,0,0,1) &&
        !actor_send_strike(actor_address(id),1),"non-wizard role rejects wizard mail");
    check(!actor_bite(id,1) && actor_windup(id)==1 && !actor_bite(id,0) &&
        !actor_windup(id),"losing contact resets windup");
    let i=0;
    while i<17 {check(!actor_bite(id,1),"spider windup");i=i+1;}
    check(actor_bite(id,1)==8 && !actor_windup(id),"spider resolves exactly once");
    setup(SURVIVAL,0);
    put_cell(0,0,-6,WOOD);put_cell(0,1,-6,WOOD);rebuild();
    run_action(FIRE,5,1);
    let grabbed=load64(p+GRAB);
    check(grabbed>0 && load64(grab_owner(grabbed)),"prepare held object");
    init_fighter(0,WIZARD,1,0,0,0,0,0);
    check(!load64(grab_owner(grabbed)),"replacement releases old grab");
    let body=object_body(grabbed);a=actor_address(0);
    store64(body+THROWN_BY,a);store64(body+IMPACT_TIME,40);
    let transfer=mix_bodies(2166136261,body,1);
    store64(body+THROWN_BY,1);
    check(transfer==mix_record(2166136261,body,chunk_size),"thrown body uses seat in LAN checksum");
    store64(body+THROWN_BY,a);
    init_fighter(0,WIZARD,1,0,0,0,0,0);
    check(!source_actor(load64(body+THROWN_BY)) &&
        !impact(body,game_x(body),game_y(body),game_z(body)+200,0,38,66),
        "recycled seat cannot deal an old throw's damage");

    setup(MOBA,0);
    let fort=tower(1);let fort_hp=health(fort);
    init_fighter(17,CREEP,2,0,0,0,0,0);
    let creep=actor_address(17);let wall=actor_address(seat(fort));
    check(!actor_on_damage(actor_address(seat(nexus(1))),creep,10,0),"tower protects core from actor messages");
    check(actor_on_damage(wall,creep,10,5400) && health(fort)==fort_hp-30,"creep siege multiplier");
    check(actor_on_damage(wall,creep,10,5401) && health(fort)==fort_hp-90,"late-game siege multiplier");
    check(actor_valid_input(0,0,0,0,21) && actor_valid_input(0,0,0,0,30) &&
        !actor_valid_input(0,0,0,0,31),"Nexus shop input range");
}
