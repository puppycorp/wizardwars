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
    check(count>small*8 && ground_y(0,4000)<= -675 && terrain_tiles>1,"full charge carves several stepped rings");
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
    let state=checksum();carve_ground(0,9000,0,90);
    check(!crater_cells && checksum()==state,"a high airburst cannot dig through empty air");
    carve_ground(0,0,0,90);rebuild();
    check(ground_y(0,0)== -depth_limit*ledge && checksum()!=state,"terrain participates in LAN checksums");
    let depth=ground_y(0,0);carve_ground(0,depth,0,90);rebuild();
    check(ground_y(0,0)==depth,"repeated blasts respect bedrock");
    carve_ground(49500,0,-49500,90);rebuild();
    check(ground_y(49000,-49000)<0 && ground_y(50000,-50000)==0,"blasts stay inside the perimeter");
}
