fn firebolt_checks() {
    versus(0);let p=self();let q=actor(1);
    let b=bolt(0);
    run_action(FIRE,1,45);
    check(actor_fire_ticks(0)==45 && !load64(b) && mana(p)==10000,"holding stores a spell without spending or firing");
    run_action(0,0,1);
    check(!actor_fire_ticks(0) && load64(b+FIRE_POWER)==45 && load64(b+DAMAGE)==60 &&
        mana(p)==7700 && load64(hand(p)+WAIT)==27,"release spends the half charge once");
    let half=load64(b+FIRE_POWER);steps(44);
    check(health(q)==40 && !load64(b) && !load64(bolt(1)),"only one Firebolt on release");
    restart(235);
    let side=init_fighter(71,TROLL,2,0,3600,0,-8100,0);
    run_action(FIRE,1,140);
    check(actor_fire_ticks(0)==fire_limit() && !load64(b),"full charge waits for release");
    run_action(0,0,1);
    let power=load64(b+FIRE_POWER);
    check(power==90 && mana(p)==6800 && load64(b+DAMAGE)==85 && load64(b+MASS)>4 &&
        fire_size(power)>fire_size(half) && blast_radius(power)>blast_radius(half),"charged size, cost, damage and force");
    steps(43);
    check(health(q)==15 && health(side)<100 && health(p)==100,"larger blast reaches another target beyond tap radius");
    restart(235);move_to(q,760,0,-9000,180000,0);tap(FIRE,1);steps(44);
    check(health(q)==100 && load64(b),"tap misses beside a fighter");
    restart(235);move_to(q,760,0,-9000,180000,0);run_action(FIRE,1,90);run_action(0,0,45);
    check(health(q)==15 && !load64(b),"larger charged core hits on the same line");
    restart(235);run_action(FIRE,1,90);run_action(0,0,35);
    write_command(command(1),BLOCK,BLOCK,0,0,0);steps(6);
    check(reflected==1 && bolt_owner(b)==q && load64(b+FIRE_POWER)==90 && !crater_cells,
        "parry keeps the full charge without detonating it");
    write_command(command(1),0,0,0,0,0);steps(45);
    check(health(p)==15 && health(q)==100,"reflected charge hits original caster");

    restart(235);run_action(FIRE,1,29);tap(0,7);tap(0,1);
    check(!actor_fire_ticks(0) && !load64(b) && mana(p)==10000,"swap cancels safely");
    run_action(FIRE,1,33);run_action(BLOCK,0,1);run_action(0,0,3);
    check(!load64(b) && !actor_fire_ticks(0),"guard interrupts charging");
    run_action(FIRE,1,30);stun(p,12);run_action(0,0,14);
    check(!load64(b) && !actor_fire_ticks(0),"stun cannot force a release");
    run_action(FIRE,1,18);run_action(ALT,0,1);
    check(load64(b+KIND)==FLAME_JET && !actor_fire_ticks(0) && !load64(b+FIRE_POWER),
        "secondary switches directly to the flame jet");
    restart(235);set_mana(p,500);tap(FIRE,1);
    check(!load64(b) && !load64(hand(p)+WAIT),"no unaffordable cast");
    set_mana(p,1400);run_action(FIRE,1,90);let limited=actor_fire_ticks(0);
    check(limited>0 && limited<fire_limit() && fire_cost(limited)<=mana(p),"charge stops at an affordable cost");
    run_action(0,0,1);check(load64(b+FIRE_POWER)==limited && mana(p)>=0,"partial charge releases at low mana");
}
fn crater_checks() {
    setup(SANDBOX,0);let p=self();
    set_angles(p,0,-10500);tap(FIRE,1);steps(28);
    let small=crater_cells;
    check(small>0 && small<5,"a tap chips the paving");
    restart(235);
    let item=place_loot(0,4000,POTION);
    set_angles(p,0,-10500);run_action(FIRE,1,90);run_action(0,0,46);
    let count=crater_cells;
    check(count>small*8 && ground_y(0,4000)<= -675 && terrain_tiles>1,"full charge carves a stepped crater");
    check(load64(item+64)<0 && load64(item+64)==footing(0,4000,137),"loose items settle on the crater floor");
    let t=scenery_hit(0,1600,4000,0,-4000,0);
    check(t>400000 && t<1000000 && 1600-t*4000/1000000==ground_y(0,4000) && !last_cell,
        "sight and collision reach the lowered surface");
    run_action(1,0,50);run_action(0,0,15);
    check(game_grounded(p) && game_y(p)<= -675 && game_y(p)==footing(game_x(p),game_z(p),load64(p+24)),
        "walk down into the crater");
    run_action(1|SPRINT,0,34);
    check(game_z(p)<0 && game_y(p)==0 && game_grounded(p),"walk back over the lip");
    restart(235);
    check(!crater_cells && terrain_tiles==1 && !ground_y(0,4000),"restarting restores the arena floor");
    set_angles(p,0,-10500);tap(ALT,7);steps(30);
    check(crater_cells>small && crater_cells<count && rubble_next,"a grenade chips the floor and ejects stones");
    restart(235);
    let state=checksum();carve_ground(0,9000,0,90);
    check(!crater_cells && checksum()==state,"a high airburst cannot dig through empty air");
    carve_ground(0,0,0,90);rebuild();
    check(ground_y(0,0)== -depth_limit*ledge && checksum()!=state,"terrain participates in LAN checksums");
    let depth=ground_y(0,0);carve_ground(0,depth,0,90);rebuild();
    check(ground_y(0,0)==depth,"repeated blasts respect bedrock");
    carve_ground(49500,0,-49500,90);rebuild();
    check(ground_y(49000,-49000)<0 && ground_y(50000,-50000)==0,"blasts stay inside the perimeter");
}

// Fire into the space between two allies. Only the observer's shield
// changes. An actual piece of the crater must reach them after the blast.
fn blast_trial(guard) {
    rules=SANDBOX;humans=2;party_builds=0;local_id=0;mode=PLAY;restart(257);
    let p=actor(0);let q=actor(1);
    move_to(p,0,0,9500,0,-9800);equip(p,6);
    move_to(q,0,0,-11500,180000,-4300);equip(q,1);
    while tick<205 {
        let fire=0;if tick<90 {fire=FIRE;}
        let held=0;let slot=6;
        if guard && tick>=69 && tick<199 {held=ALT;slot=2;}
        write_command(command(0),held,held&(load64(p+HELD)^ -1),0,0,slot);
        write_command(command(1),fire,fire&(load64(q+HELD)^ -1),0,0,1);
        require(step_pair(),"Blast trial");
        if tick==145 {
            check(crater_cells && health(p)==100 && !load64(p+DEBRIS_UNTIL),
                "the blast has already excavated paving before the stone arrives");
        }
    }
    check(load64(p+DEBRIS_UNTIL)>0,"a real fragment crosses the observer");
    if guard {check(health(p)==100 && game_z(p)==9632,"dome stops the wound but takes the stone's impulse");}
    else {check(health(p)==79 && game_z(p)>10000,"the same flying stone wounds and shoves an ally");}
    return mix_record(2166136261,terrain,10208);
}
fn debris_checks() {
    setup(SANDBOX,0);let p=self();let random_before=random_state;
    let cleared=carve_ground(0,0,0,90);rebuild();
    // Sample all exposed courses, including the bottom of the crater.
    // Walking, projectile collision and the surface height must agree.
    let chipped=0;let tile=0;
    while tile<paver_count {
        let id=load64(pavers+tile*8);let j=0;
        chipped=chipped|(1<<load8(terrain+id));
        while j<64 {
            let x=cell_x(id)-438+(j%8)*125;let z=cell_z(id)-438+(j/8)*125;
            let hit=scenery_hit(x,1000,z,0,-2000,0);
            let surface=ground_y(x,z);
            check(!last_cell && hit<=1000000 && 1000-2000*hit/1000000==surface &&
                footing(x,z,60)==surface,"a chipped course supports both shots and feet");
            j=j+1;
        }
        tile=tile+1;
    }
    check(chipped==(1<<(depth_limit+1))-2,"charged blast leaves irregular edges on all four courses");
    let n=0;let asymmetric=0;let high=0;let low=1000;let i=0;let rise=0;
    while i<10201 {
        let level=load8(terrain+i);
        if level!=load8(terrain+10200-i) {asymmetric=asymmetric+1;}
        if level {
            rise=as_max(rise,level-as_min(load8(terrain+i-1),load8(terrain+i+1)));
            rise=as_max(rise,level-as_min(load8(terrain+i-101),load8(terrain+i+101)));
        }
        i=i+1;
    }
    i=0;
    while i<128 {
        let v=chunk(i);
        if load64(v+64) {
            n=n+1;high=as_max(high,load64(v+24));low=as_min(low,load64(v+24));
            check(ground_y(game_x(v),game_z(v))<0 && load64(v+40)>0 &&
                load64(v+56)==ROCK && load64(v+IMPACT_TIME)>0,"paving lifts from the broken tiles");
        }
        i=i+1;
    }
    check(n>=15 && high-low>=90 && asymmetric>=10 && random_state==random_before,
        "asymmetric blast with varied stones keeps AI random stream intact");
    check(rise<=2,"a torn rim stays within the controller's two-ledge step height");
    let shape=mix_record(2166136261,terrain,10208);
    let digest=checksum();let first=rubble_next;
    check(cleared==crater_cells && !carve_ground(0,0,0,90) && rubble_next==first,
        "no more stones from an unchanged surface");
    restart(235);carve_ground(0,0,0,90);rebuild();
    check(checksum()==digest,"repeatable debris and terrain on replay");
    restart(235);steps(1);carve_ground(0,0,0,90);rebuild();
    check(shape!=mix_record(2166136261,terrain,10208),"different impact times produce different tears");

    restart(235);
    // Two fast stones graze the player's left edge in the same turn.
    spawn_fragment(525,740,7000,ROCK,199,0,31,297);
    spawn_fragment(525,740,7000,ROCK,199,0,31,297);
    steps(10);
    check(health(p)>=77 && health(p)<93 && load64(p+VZ)>0 && !actor_immunity(0),
        "a shard edge can hit and shove, with one wound per shower");
    let hurt=health(p);steps(24);
    check(health(p)==hurt && !load64(chunk(0)+IMPACT_TIME),"spent debris cannot repeatedly deal damage");
    restart(235);
    spawn_fragment(0,740,7000,ROCK,199,0,31,297);run_action(BLOCK,0,10);
    check(health(p)==100 && load64(chunk(0)+80)<0 && load64(p+VZ)>0,
        "facing guard turns flying debris away and recoils");
    restart(235);
    spawn_fragment(0,740,7000,ROCK,75,0,0,36);steps(60);
    check(health(p)==100,"harmless pebbles settle without wounding players");
    restart(235);
    spawn_fragment(game_x(p),5350,game_z(p),ROCK,205,0,0,0);steps(48);
    check(health(p)<100,"a falling block can strike a wizard directly below it");
    restart(235);
    let wood=put_cell(0,0,8,WOOD);rebuild();
    spawn_fragment(0,355,6820,ROCK,200,0,0,292);steps(4);
    check(!load8(wood) && rubble_next>1,"high momentum debris breaks a second wall");
    restart(235);
    let floor=put_cell(0,0,0,ROCK);let pool=put_cell(1,0,0,WATER);rebuild();
    carve_ground(0,0,0,90);rebuild();
    check(load8(floor) && load8(pool) && !ground_y(0,0) && !ground_y(1000,0),
        "an intact foundation and pool survive excavation");
    let bare=blast_trial(0);
    check(bare==blast_trial(1),"guarding changes the hit without altering the crater");
}
