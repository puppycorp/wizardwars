// Preserve the one-hit freeze and terrain rules of protocol 24.
fn old_frost_checks() {
    versus(0);ice_physics=0;let p=self();let q=actor(1);let b=bolt(0);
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

    versus(0);ice_physics=0;tap(FIRE,4);steps(29);tap(FIRE,1);steps(39);
    check(frozen(q) && health(q)==100,"fire has to reach the ice");
    steps(2);
    check(!frozen(q) && health(q)==65,"Firebolt breaks ice and applies normal direct damage");
    wand_duel();ice_physics=0;tap(FIRE,4);steps(5);stun(q,31);tap(ALT,1);steps(7);
    check(!frozen(q) && health(q)==92 && actor_stun(1)==23,"flame jet thaws without erasing a stagger");
    wand_duel();ice_physics=0;tap(FIRE,4);steps(5);tap(FIRE,7);steps(4);
    check(frozen(q) && health(q)<100,"ordinary projectile damage leaves the ice intact");
    area(p,1200,eye(q),game_z(q),2000,22,0,0);
    check(frozen(q),"a cold explosion cannot thaw");
    area(p,1200,eye(q),game_z(q),2000,22,1,0);
    check(!frozen(q),"fire splash breaks ice");
    wand_duel();ice_physics=0;tap(FIRE,4);steps(5);
    put_cell(1,0,5,ROCK);put_cell(1,1,5,ROCK);rebuild();
    area(p,1800,eye(q),game_z(q),2500,22,1,0);
    check(frozen(q) && health(q)==100,"cover stops heat from a blast");
    let timber=put_cell(-1,0,5,WOOD);fire_hazard(timber);
    check(!frozen(q) && health(q)==94,"burning timber melts ice");

    versus(0);ice_physics=0;tap(FIRE,4);write_command(command(1),8,0,0,0,0);steps(frost_life);
    check(!frozen(q) && !load64(b) && !load8(site(0,0,-34)),"sidestep dodges the shot and expiry creates no ice");
    wand_duel();ice_physics=0;put_cell(0,0,7,ROCK);put_cell(0,1,7,ROCK);rebuild();
    tap(FIRE,4);set_angles(p,90000,0);steps(6);
    check(!frozen(q) && load8(site(0,2,7))==ICE,"Frost stops on cover along its original line");
    wand_duel();ice_physics=0;actor_protect(1,20);tap(FIRE,4);steps(6);
    check(!frozen(q) && !load64(b),"spawn immunity rejects Frost");
    wand_duel();ice_physics=0;write_command(command(1),BLOCK,0,0,0,0);tap(FIRE,4);steps(7);
    check(!frozen(q) && !load64(b) && mana(q)<9900,"held guard absorbs Frost");
    wand_duel();ice_physics=0;write_command(command(1),BLOCK,BLOCK,0,0,0);tap(FIRE,4);steps(12);
    check(reflected==1 && !frozen(q) && frozen(p),"parry returns Frost to its caster");
    set_health(p,0);check(!frozen(p),"knockout clears ice");
    wand_duel();ice_physics=0;set_mana(p,1200);tap(FIRE,4);
    check(!load64(b) && !load64(hand(p)+POWER_CD),"no cast without mana");
    wand_duel();ice_physics=0;init_fighter(1,WIZARD,1,1,0,0,5300,180000);
    actor_ice(actor_address(1),1);tap(ALT,1);steps(6);
    check(!frozen(q) && health(q)==100,"friendly fire rescues an ally without damage");
    let m=training_orc();ice_physics=0;tap(FIRE,4);steps(5);
    check(frozen(m) && !actor_windup(seat(m)),"Frost interrupts an orc attack");
}

fn frost_checks() {
    old_frost_checks();
    versus(0);let q=actor(1);let p=self();
    tap(FIRE,4);steps(21);tap(FIRE,4);steps(6);
    check(!chill(q) && !frozen(q),"cold only accumulates on contact");
    steps(1);
    check(chill(q)==360 && !frozen(q) && chill_pace(q)==750,"one bolt chills the target");
    steps(14);tap(FIRE,4);steps(7);
    check(chill(q)==720 && !frozen(q) && chill_pace(q)==390,"two bolts heavily slow the target");
    write_command(command(1),FIRE,FIRE,0,0,1);steps(18);
    check(actor_fire_ticks(1)>=11 && actor_fire_ticks(1)<=13,"heavy frost slows a held spell");
    steps(4);
    check(health(q)==100 && chill(q)==1000 && frozen(q)==120 && load64(q+ICE_POSE)==tick &&
        !actor_fire_ticks(1) && pose_charge(q)>11,"the third bolt locks the casting pose and interrupts the spell");
    let yaw=load64(q+YAW);
    write_command(command(1),1|BLOCK|JUMP,1|BLOCK|JUMP,11000,0,7);steps(2);
    check(game_z(q)== -9000 && game_y(q)==0 && !guarding(q) && ability(q)==CAST_FLAME &&
        load64(q+YAW)!=yaw && frost_yaw(q)==yaw,"frozen players can look around without moving their body");
    let t=frozen(q);
    check(!coat_fighter(q,p,0,1200,-8660,360) && frozen(q)==t,"repeat hits cannot extend a freeze");
    write_command(command(1),1,0,0,0,0);steps(t-1);
    check(frozen(q)==1 && game_z(q)== -9000,"last tick is still immobilized");
    steps(1);
    check(!frozen(q) && !chill(q) && game_z(q)> -9000 && !coat_fighter(q,p,0,1200,-8660,360),
        "natural thaw restores control and briefly protects against repeated freezing");
    steps(61);check(coat_fighter(q,p,0,1200,-8660,360),"can chill again after protection ends");
    write_command(command(1),0,0,0,0,0);steps(50);
    check(chill(q)>0 && chill(q)<360,"cold dissipates without another hit");
    steps(68);check(!chill(q) && chill_pace(q)==1000,"partial frost wears off completely");

    wand_duel();tap(FIRE,4);steps(6);tap(ALT,1);steps(6);
    check(!chill(q) && !frozen(q) && health(q)==92,"heat clears partial frost before a freeze");
    wand_duel();init_fighter(1,WIZARD,1,1,0,0,5300,180000);
    coat_fighter(q,p,0,1280,5600,360);tap(ALT,1);steps(6);
    check(!chill(q) && health(q)==100,"a friendly flame clears partial frost without hurting an ally");
    steps(12);freeze_fighter(q,p);tap(ALT,1);steps(6);
    check(!frozen(q) && !chill(q) && health(q)==100 && load64(q+THAW_GUARD),"friendly heat also rescues a frozen ally");
    set_health(q,0);
    check(!load64(q+THAW_GUARD) && !load64(q+ICE_POSE),"a departing player loses all lingering frost state");
    versus(0);move_to(q,0,0,1000,180000,0);run_action(FIRE,4,9);
    check(mana(p)==8696 && !load64(bolt(1)),"no jet on a short tap");
    steps(1);check(load64(bolt(1)+KIND)==FROST_JET && load64(p+CHANNEL)==FROST_JET,"hold to spray");
    steps(27);check(chill(q)>360 && chill(q)<1000 && !frozen(q),"jet adds small deposits in flight");
    steps(33);check(frozen(q)==114 && mana(p)==7108,"sustained jet freezes at short range and spends mana");
    run_action(0,4,8);tap(FIRE,1);steps(19);
    check(!frozen(q) && !chill(q) && health(q)==65 && load64(q+THAW_GUARD),"fire breaks a full freeze immediately");
    versus(0);run_action(FIRE,4,51);
    check(chill(q)==360 && !frozen(q),"the jet has shorter reach than the initial bolt");
    versus(0);tap(FIRE,4);write_command(command(1),8,0,0,0,0);steps(frost_life);
    check(!chill(q) && !thermal_count(surfaces),"dodging a bolt leaves no phantom frost");
    wand_duel();actor_protect(1,20);tap(FIRE,4);steps(6);
    check(!chill(q),"spawn immunity blocks the cold");
    wand_duel();steps(5);freeze_fighter(q,p);room_begin();
    air_feed(room_air,room_point(game_x(q),eye(q),game_z(q)),0,4000,0);
    steps(1);check(!frozen(q) && !chill(q) && health(q)==100,"hot air breaks ice without a direct shot");
    wand_duel();write_command(command(1),BLOCK,BLOCK,0,0,0);tap(FIRE,4);steps(12);
    check(reflected==1 && !chill(q) && chill(p)==360,"parrying chills the original caster");
    wand_duel();tap(FIRE,4);steps(6);let oldz=game_z(q);
    write_command(command(1),1,0,0,0,0);steps(6);
    check(game_z(q)-oldz==468,"partial frost reduces actual walking speed");
    let m=training_orc();run_action(FIRE,4,64);
    check(frozen(m) && !actor_windup(seat(m)),"a sustained spray interrupts a monster");
    frost_material_checks();
}
fn frost_material_checks() {
    setup(SURVIVAL,0);spawn_in=5000;
    let p=self();let c=put_cell(0,0,-6,ROCK);rebuild();
    let i=0;
    while i<2 {chill_surface(c,0,500,-5500,0);i=i+1;}
    check(frost_level(c)==576 && load8(c+1)==100,"stone chills more slowly");
    chill_surface(c,0,500,-5500,0);
    check(load8(c+1)==84 && brittle_hit(c,20)>20,"heavy frost cracks masonry");
    i=0;while i<20 {chill_surface(c,0,500,-5500,1);i=i+1;}
    check(load8(c+1)==84 && load8(c)==ROCK,"sustained cold cannot repeatedly crack the same stone");
    put_cell(0,0,-6,WOOD);rebuild();
    check(!frost_level(c) && !thermal_count(surfaces),"replacing a block clears the old coating");
    ignite(c);chill_surface(c,0,500,-5500,0);chill_surface(c,0,500,-5500,0);
    check(!load8(c+4) && brittle_cut(c,100)>120,"frozen timber goes out and becomes brittle");
    heat_surface(c,2100);
    check(!frost_level(c) && thermal_water(thermal_read(surfaces,index_of(c))),"heat liquefies the coating");
    steps(66);check(!thermal_count(surfaces),"meltwater drains and frees the site");

    put_cell(0,0,-6,ICE);rebuild();
    chill_surface(c,0,500,-5500,0);
    check(!thermal_count(surfaces) && load8(c)==ICE,"Frost cannot start a thaw timer on permanent ice");
    heat_surface(c,315);check(frost_level(c)==685,"fire weakens a map's ice seal");
    chill_surface(c,0,500,-5500,0);
    check(!thermal_count(surfaces) && load8(c)==ICE,"refreezing a damaged seal restores permanent ice");

    put_cell(0,0,-6,WATER);rebuild();
    i=0;while i<3 {chill_surface(c,0,144,-6000,0);i=i+1;}
    check(ice_form(c)==pool_ice && piece_top(c)==223 && !piece_blocks(c),"ice thickens on water");
    move_to(p,0,0,-4600,0,0);run_action(1,0,12);
    check(game_y(p)==223 && underfoot_ice(p)==1000,"walk up onto a frozen pool");
    let z=game_z(p);run_action(0,0,2);
    check(game_z(p)<z-90,"a player releasing movement slides on ice");
    heat_surface(c,1800);rebuild();steps(15);
    check(load8(c)==WATER && game_y(p)==0 && !underfoot_ice(p),"a melted sheet no longer supports a player");
    move_to(p,0,0,-6000,0,0);
    chill_surface(c,0,144,-6000,0);
    check(game_y(p)==151 && game_grounded(p) && underfoot_ice(p)==1000,"a pool can freeze under the player's boots");
    chill_surface(c,0,150,-6000,0);
    check(game_y(p)==187 && piece_top(c)==game_y(p),"thickening ice lifts the player without embedding them");
    heat_surface(c,2200);rebuild();steps(18);
    let ceiling=game_y(p)+load64(p+32)+100;
    game_solid(solids,-500,ceiling,-6500,500,ceiling+500,-5500);
    chill_surface(c,0,144,-6000,0);
    check(game_y(p)==0 && load8(c)==WATER && game_grounded(p),"ice cannot push a player into the ceiling");
    setup(SURVIVAL,0);spawn_in=5000;
    c=put_cell(0,0,-6,WATER);let other=put_cell(1,0,-7,WATER);rebuild();
    chill_surface(c,430,144,-6440,0);
    check(!frost_level(other),"ice cannot spread across a dry corner between pools");
    let shore=put_cell(1,0,-6,WATER);rebuild();
    chill_surface(c,430,144,-6440,0);
    check(frost_level(other)>150 && ice_form(other)==pool_ice && frost_level(shore)>frost_level(other) &&
        frost_level(shore)<frost_level(c),"a splash spreads into connected water with falling strength");
    steps(650);
    check(load8(other)==WATER && load8(shore)==WATER && !thermal_count(surfaces),"natural warming releases and dries a frozen pool");
    setup(SURVIVAL,0);spawn_in=5000;set_angles(p,0,-15000);tap(FIRE,4);steps(24);
    let key=world_cell(0,-6000)+floor_sites;
    check(thermal_cold(thermal_read(surfaces,key))==360 && !load8(c),"single bolt frosts paving without creating a cube");
    tap(ALT,4);check(!thermal_cold(thermal_read(surfaces,key)),"Melt works on a thin floor coating");
    steps(30);run_action(FIRE,4,35);
    let height=piece_top(c);
    check(ice_form(c)==grown_ice && height>0 && height<500,"the first ridge rises only part way");
    steps(41);run_action(0,4,14);
    let m=fracture_shape(shapes,c);
    check(load8(c)==ICE && piece_top(c)>height && m && fracture_remaining(m)<400 &&
        fracture_remaining(m)>72,"sustained frost grows irregular destructible ice");
    heat_surface(c,1700);rebuild();
    check(!load8(c) && !fracture_shape(shapes,c) && !piece_blocks(c),"melting accreted ice leaves no solid or pool");
    steps(102);check(!thermal_count(surfaces),"paving dries after a melt");
}
