// The bolt must really travel from the wand. No direct damage/pose
// overrides in these checks of the input, defense and recovery path.
fn wand_duel() {
    versus(0);
    move_to(actor(1),0,0,5300,180000,0);
}
fn wand_checks() {
    wand_duel();let p=self();let q=actor(1);
    tap(THIRD,6);
    check(ability(p)==STAFF && mana(p)==8900 && load64(hand(p)+WAIT)==70 &&
        load64(bolt(0)+KIND)==STAFF && !stunned(q),"wand fires for eleven mana");
    write_command(command(1),FIRE,FIRE,0,0,1);steps(4);
    check(actor_fire_ticks(1) && !tumbling(q) && health(q)==100,"stun has travel time");
    steps(1);
    check(health(q)==85 && tumbling(q)==wand_duration() && !actor_fire_ticks(1) &&
        !load64(bolt(0)) && !game_grounded(q),"hit interrupts charge without releasing it");
    let r=ragdoll(1);let left_arm=game_ragdoll_elbow(r,-1);let boot=game_ragdoll_foot(r,-1);
    check(ragdoll_live(1) && game_ragdoll_character(r)==q && !game_ragdoll_age(r) &&
        !ragdoll_live(0) && !ragdoll_clear_boxes(),"actor borrows the arena and only its own character");
    let input_bits=1|FIRE|DASH|BLOCK|JUMP|DROP;
    write_command(command(1),input_bits,input_bits,0,0,7);steps(15);
    check(game_y(q)>1100 && game_z(q)<2400 && game_x(q)==0 && !game_grounded(q) &&
        !guarding(q) && !parrying(q) && !load64(q+DASH_CD) && ability(q)==CAST_FLAME &&
        !actor_fire_ticks(1) && mana(q)==10000,"movement, attacks and item use suspended");
    check(game_z(game_ragdoll_head(r))<game_z(r)-620 && game_z(boot)>game_z(r)+460 &&
        game_y(left_arm+24)!=game_y(game_ragdoll_hand(r,1)),"spine rotates, feet trail and hands move independently");
    check(game_ragdoll_age(r)==15 && ragdoll_y(1,ragdoll_head())==game_y(game_ragdoll_head(r)) &&
        ragdoll_z(1,ragdoll_foot(0))==game_z(boot),"actor and renderer share the same tick and skeleton");
    let hash=checksum();let previous=game_ragdoll_elbow(game_ragdoll_previous(r),-1);
    store64(previous,load64(previous)+1);check(checksum()!=hash,"LAN hash covers limb momentum");
    store64(previous,load64(previous)-1);check(checksum()==hash,"ragdoll state round trip");
    let rest=game_ragdoll_rest(r);store64(rest,load64(rest)+1);
    check(checksum()!=hash,"LAN hash covers the recovery pose");
    store64(rest,load64(rest)-1);check(checksum()==hash,"rig checksum round trip");
    write_command(command(1),0,0,0,0,0);steps(16);
    check(game_grounded(q) && game_y(q)==0 && tumbling(q)==15 && load64(q+BOX+32)<800 &&
        contact(0,1600,2000,0,0,-4000,q+BOX)>1000000 && contact(0,260,2000,0,0,-4000,q+BOX)<1000000,
        "downed hit volume lets an overhead shot miss");
    let i=0;
    while i<game_ragdoll_pose_bytes() {
        check(game_y(r+i)>=80,"limbs stay above paving");
        i=i+24;
    }
    steps(14);let z=game_z(q);
    check(tumbling(q)==1 && game_y(game_ragdoll_head(r))>1500 && z<0 && z> -1000,"get up after a five to six metre throw");
    write_command(command(1),1|JUMP,JUMP,0,0,7);step_world();
    check(!stunned(q) && !tumbling(q) && !ragdoll_live(1) && game_z(q)>z && game_y(q)>100 && ability(q)==ARC &&
        load64(q+BOX+32)==game_y(q)+1800,"normal movement, equipment and hit volume return on time");

    wand_duel();set_mana(p,1050);tap(THIRD,6);
    check(!load64(bolt(0)) && !load64(hand(p)+WAIT),"no free wand shot without mana");
    wand_duel();write_command(command(1),ALT,0,0,0,6);tap(THIRD,6);steps(8);
    check(!tumbling(q) && !reflected && health(q)==100 && mana(q)<9500 &&
        game_z(q)==5241 && load64(q+VZ)<0 && game_grounded(q),
        "held wand guard absorbs the stun but yields to the bolt");
    wand_duel();tap(THIRD,6);steps(4);
    write_command(command(1),ALT,ALT,0,0,6);steps(1);
    check(reflected==1 && bolt_owner(bolt(0))==q && !tumbling(q),"wand parry transfers ownership");
    write_command(command(1),0,0,0,0,0);steps(12);
    check(tumbling(p) && game_z(p)>9900 && load64(p+VZ)>0 && health(p)==85 && health(q)==100,
        "return bolt launches the original caster along the reflected direction");
    wand_duel();actor_protect(1,30);tap(THIRD,6);steps(12);
    check(health(q)==100 && game_z(q)==5300 && !stunned(q),"immunity rejects damage and impulse together");
    wand_duel();set_health(q,10);tap(THIRD,6);steps(5);
    check(!living(q) && !tumbling(q) && load64(p+KILLS)==1,"lethal hit preserves normal knockout");
    wand_duel();tap(RELOAD,6);steps(7);
    check(!tumbling(q) && !stunned(q) && game_z(q)==5300,"disarm never launches");
    stun(q,16);steps(8);
    check(!tumbling(q) && game_z(q)==5300,"ordinary stagger stays on the ground");
    wand_duel();put_cell(0,1,7,ROCK);put_cell(0,0,7,ROCK);rebuild();tap(THIRD,6);steps(12);
    check(!tumbling(q) && health(q)==100,"cover stops stun bolts");
}
fn ragdoll_checks() {
    wand_duel();let p=self();let q=actor(1);let r=ragdoll(1);
    let i=0;
    while i<4 {put_cell(0,i,3,ROCK);i=i+1;}
    rebuild();tap(THIRD,6);steps(5);
    let closest=5300;i=0;
    while i<wand_duration() {
        step_world();closest=as_min(closest,game_z(q));
        check(game_z(q)>=3820 && game_y(q)>=0 && game_z(game_ragdoll_head(r))>=3500,"swept body and head cannot pass through a wall");
        i=i+1;
    }
    check(closest==3820 && game_z(q)>closest && game_grounded(q),"wall contact and rebound");
    wand_duel();game_solid(solids,-2000,2020,-8000,2000,3000,6000);
    tap(THIRD,6);steps(5);i=0;
    while i<45 {
        step_world();check(game_y(q)<=220 && game_y(game_ragdoll_head(r))<2020,"low ceiling stops the rise");
        i=i+1;
    }
    wand_duel();carve_ground(0,0,-300,90);rebuild();tap(THIRD,6);steps(51);
    check(game_grounded(q) && game_y(q)<0 && game_y(q)==footing(game_x(q),game_z(q),load64(q+24)),
        "landing follows excavated terrain");
    wand_duel();write_command(command(1),THIRD,THIRD,0,0,8);tap(THIRD,6);steps(5);
    check(tumbling(q) && !actor_frame(1) && !actor_form(1) && !actor_combo(1),"knockdown breaks a sword windup");
    write_command(command(1),0,0,0,0,0);steps(13);
    let head_z=game_z(game_ragdoll_head(r));let x=game_x(q);let address=actor_address(1);
    wand_impact(q,610,0,0);stun(q,3);
    check(game_z(game_ragdoll_head(r))==head_z && tumbling(q)==wand_duration(),"second impact relaunches the current pose");
    let hip=game_y(r);steps(1);
    check(game_y(r)-hip>0 && game_y(r)-hip<200,"relaunch lifts the current pelvis without snapping upright");
    steps(4);check(game_x(q)>x+1000,"lateral impact follows bolt velocity");
    init_fighter(1,WIZARD,2,1,0,0,5300,0);
    check(!actor_topple(address,0,0,-610) && !tumbling(q) && !ragdoll_live(1) && !load64(q+VX),
        "a new occupant never inherits a fall");
    check(!actor_topple(actor_address(1),0,0,0) && !ragdoll_live(1),"empty impulse cannot attach a fighter");
    store64(q+ROPE,1);store64(q+GRAB,-1);store64(grab_owner(-1),2);store64(q+CHARGE,40);
    wand_impact(q,0,0,-610);
    check(!load64(q+ROPE) && !load64(q+GRAB) && !load64(grab_owner(-1)) && !load64(q+CHARGE),
        "knockdown releases the tether, held object and bow");
    set_health(q,0);
    check(!ragdoll_live(1) && !ragdoll_step(1,0) && !tumbling(q),"knockout releases the falling body");
    let m=training_orc();steps(orc_impact_tick(1)-8);tap(THIRD,6);steps(1);
    let body=ragdoll(seat(m));
    check(tumbling(m)==wand_duration() && game_y(game_ragdoll_hand(body,1))>game_y(game_ragdoll_head(body)) &&
        game_y(game_ragdoll_hand(body,-1))>game_y(game_ragdoll_head(body)),"ragdoll inherits both raised fists");
    steps(9);
    check(tumbling(m) && !actor_windup(seat(m)) && health(p)==100 && game_z(m)< -2600,
        "wand cancels a committed slam and throws the orc");
    steps(tumbling(m)-1);
    check(game_grounded(m) && game_z(m)> -6300 && game_z(m)< -4500,"heavy orc has a shorter throw");
    let z=game_z(m);steps(5);check(game_z(m)>z,"orc resumes pursuit");
    setup(SURVIVAL,0);spawn_in=5000;m=add_mob(0,0,-2900,SPIDER);set_angles(p,0,-23500);
    tap(THIRD,6);steps(10);
    check(tumbling(m) && game_y(m)>300 && game_z(m)< -3700,"low aimed wand hit launches a spider");
    setup(MOBA,0);let fort=tower(2);let hp=health(fort);
    let b=cast(p,STAFF,610,15,2,wand_life);
    apply_hit(b,fort,p);
    check(health(fort)<hp && !stunned(fort) && !tumbling(fort) && !wand_impact(nexus(2),0,0,610),
        "structures never become ragdolls");
}
// A prone target with its head against a wall used to compress the spine
// instead of folding at the hips. Exercise frontal and oblique contacts.
fn rag_corner_checks() {
    wand_duel();game_solid(solids,-3000,0,-3000,3000,6000,-400);
    game_solid(solids,360,0,-400,3000,6000,3000);
    let angle=0;
    while angle<360000 {
        let q=init_fighter(1,WIZARD,2,1,0,0,0,angle);
        store64(q+STANCE,2);store64(q+32,660);bounds(q);
        wand_impact(q,0,0,-610);
        let r=ragdoll(1);let i=1;
        while i<wand_duration() {
            step_world();
            let dy=game_y(game_ragdoll_chest(r))-game_y(r);
            let length=render_root(range2(r,game_ragdoll_chest(r))+dy*dy);
            check(length>=493 && length<=501 && game_z(q)>= -80 && game_x(q)<=40,
                "contact rotates the spine without collapsing it");
            i=i+1;
        }
        steps(1);
        check(!tumbling(q) && load64(q+STANCE)==2 && game_grounded(q),"prone recovery");
        angle=angle+45000;
    }
}

// Put a loose object in the chest's path. Its own drift pass must be
// the only position update, and the reaction must also reach the torso.
fn thrown_contact(kind,held) {
    wand_duel();
    let v=chunk(0);let handle=1;
    if kind {
        bytes_fill(v,0,chunk_size);game_place(v,0,1400,4800);
        store64(v+24,130);store64(v+32,260);
        store64(v+56,kind);store64(v+64,390);store64(v+88,6);
    }else {
        let d=place_loot(0,4800,PULSE);let i=(d-loot)/80;
        handle= -i-1;v=loot_body(i);store64(v+8,1150);sync_loot(i);
    }
    if held {store64(grab_owner(handle),1);}
    wand_impact(actor(1),0,0,-610);step_world();
    if held {check(game_z(v)==4800 && !load64(v+80),"a held object stays with its caster");}
    else {
        check(game_z(v)<4600 && load64(v+80)==(game_z(v)-4800)*98/100,"contact impulse moves a prop exactly once");
        if !kind {check(load64(pickup(-handle-1)+56)==game_z(v),"loot follows the shared contact impulse");}
    }
    return game_z(v);
}
fn rag_prop_checks() {
    let light=thrown_contact(WOOD,0);let light_chest=game_z(game_ragdoll_chest(ragdoll(1)));
    let heavy=thrown_contact(ROCK,0);let heavy_chest=game_z(game_ragdoll_chest(ragdoll(1)));
    check(heavy>light && heavy_chest>light_chest,"stone moves less than wood and slows the torso more");
    thrown_contact(0,0);thrown_contact(0,1);thrown_contact(WOOD,1);
}
