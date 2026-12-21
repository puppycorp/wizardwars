fn frost_checks() {
    versus(0);let p=self();let q=actor(1);let b=bolt(0);
    tap(FIRE,4);
    check(ability(p)==FROST && mana(p)==8600 && load64(hand(p)+POWER_CD)==frost_cooldown &&
        load64(b+KIND)==FROST && load64(b+24)==8400 && !frozen(q),"Frost launches from the caster for 14 mana");
    write_command(command(1),FIRE,FIRE,0,0,1);steps(28);
    check(!frozen(q) && actor_fire_ticks(1) && load64(b),"target can act before contact");
    steps(1);
    check(!load64(b) && frozen(q)==frost_duration() && health(q)==100 && !actor_fire_ticks(1) &&
        !tumbling(q) && !actor_stun(1),"Frost interrupts charging and encases without damage or knockdown");
    let blocked=1|FIRE|DASH|BLOCK|JUMP|DROP;
    write_command(command(1),blocked,blocked,0,0,7);steps(25);
    tap(FIRE,4);
    check(!load64(b) && !guarding(q) && !parrying(q) && !actor_fire_ticks(1) && !load64(q+DASH_CD) &&
        ability(q)==CAST_FLAME && game_z(q)== -9000 && game_y(q)==0,"ice stops movement, casting, switching and blocking");
    let remaining=frozen(q);
    check(!freeze_fighter(q,p) && frozen(q)==remaining,"a second hit cannot extend the freeze");
    write_command(command(1),1,0,0,0,0);steps(remaining-1);
    check(frozen(q)==1 && game_z(q)== -9000,"ice lasts until the final tick");
    steps(1);
    check(!stunned(q) && game_z(q)> -9000 && load64(hand(p)+POWER_CD),"control returns before the next cast");
    steps(load64(hand(p)+POWER_CD));tap(FIRE,4);
    check(load64(b) && load64(b+KIND)==FROST,"Frost recharges");

    versus(0);tap(FIRE,4);steps(29);tap(FIRE,1);steps(39);
    check(frozen(q) && health(q)==100,"fire has to reach the ice");
    steps(2);
    check(!frozen(q) && health(q)==65,"Firebolt breaks ice and applies normal direct damage");
    wand_duel();tap(FIRE,4);steps(5);stun(q,31);tap(ALT,1);steps(7);
    check(!frozen(q) && health(q)==92 && actor_stun(1)==23,"flame jet thaws without erasing a stagger");
    wand_duel();tap(FIRE,4);steps(5);tap(FIRE,7);steps(4);
    check(frozen(q) && health(q)<100,"ordinary projectile damage leaves the ice intact");
    area(p,1200,eye(q),game_z(q),2000,22,0,0);
    check(frozen(q),"a cold explosion cannot thaw");
    area(p,1200,eye(q),game_z(q),2000,22,1,0);
    check(!frozen(q),"fire splash breaks ice");
    wand_duel();tap(FIRE,4);steps(5);
    put_cell(1,0,5,ROCK);put_cell(1,1,5,ROCK);rebuild();
    area(p,1800,eye(q),game_z(q),2500,22,1,0);
    check(frozen(q) && health(q)==100,"cover stops heat from a blast");
    let timber=put_cell(-1,0,5,WOOD);fire_hazard(timber);
    check(!frozen(q) && health(q)==94,"burning timber melts ice");

    versus(0);tap(FIRE,4);write_command(command(1),8,0,0,0,0);steps(frost_life);
    check(!frozen(q) && !load64(b) && !load8(site(0,0,-34)),"sidestep dodges the shot and expiry creates no ice");
    wand_duel();put_cell(0,0,7,ROCK);put_cell(0,1,7,ROCK);rebuild();
    tap(FIRE,4);set_angles(p,90000,0);steps(6);
    check(!frozen(q) && load8(site(0,2,7))==ICE,"Frost stops on cover along its original line");
    wand_duel();actor_protect(1,20);tap(FIRE,4);steps(6);
    check(!frozen(q) && !load64(b),"spawn immunity rejects Frost");
    wand_duel();write_command(command(1),BLOCK,0,0,0,0);tap(FIRE,4);steps(7);
    check(!frozen(q) && !load64(b) && mana(q)<9900,"held guard absorbs Frost");
    wand_duel();write_command(command(1),BLOCK,BLOCK,0,0,0);tap(FIRE,4);steps(12);
    check(reflected==1 && !frozen(q) && frozen(p),"parry returns Frost to its caster");
    set_health(p,0);check(!frozen(p),"knockout clears ice");
    wand_duel();set_mana(p,1200);tap(FIRE,4);
    check(!load64(b) && !load64(hand(p)+POWER_CD),"no cast without mana");
    wand_duel();init_fighter(1,WIZARD,1,1,0,0,5300,180000);
    actor_ice(actor_address(1),1);tap(ALT,1);steps(6);
    check(!frozen(q) && health(q)==100,"friendly fire rescues an ally without damage");
    let m=training_orc();tap(FIRE,4);steps(5);
    check(frozen(m) && !actor_windup(seat(m)),"Frost interrupts an orc attack");
}
