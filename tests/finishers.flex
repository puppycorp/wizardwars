import "strike-fixture.flex";

// Exercise full flight, charge and collision where possible. The stone
// fixtures pass a swept segment to the same contact routine as flying rubble.
fn frost_finishers() {
    impact_duel();let p=self();let q=actor(1);let c=reaction(q);
    tap(FIRE,4);steps(21);tap(FIRE,4);steps(21);
    check(chill(q)>0 && !frozen(q) && health(q)==100,"partial frost is never lethal");
    tap(FIRE,4);steps(7);
    check(frozen(q) && health(q)==100,"the bolt completing a freeze does not shatter");
    let b=bolt(6);store64(b+KIND,FROST_JET);store64(b+48,-490);apply_hit(b,q,p);
    check(frozen(q) && health(q)==100,"channelled frost cannot execute");
    store64(b+KIND,FROST);apply_hit(b,q,0);apply_hit(b,q,q);
    check(frozen(q) && health(q)==100,"ownerless and friendly frost cannot execute");
    let cracks=count_cue(SFX_SHARD);
    steps(14);tap(FIRE,4);steps(3);
    check(living(q) && frozen(q),"a follow-up needs a collision");
    steps(6);
    check(!living(q) && score_a==1 && fallen(q) && load64(c+KO_DIRECT) && load64(c+KO_SHATTER),
        "a fourth direct bolt shatters the frozen opponent and scores");
    check(count_cue(SFX_SHARD)==cracks+1 && !load64(c+KO_LAND) && !load64(c+KO_WALL) &&
        load64(c+KO_PIECES)==262128,"fourteen physical shards before any surface contact");
    let s=impact_piece(c,6);let x=game_x(s);let z=game_z(s);let root=game_z(fall_rig(q));
    steps(8);
    check(dist2(game_x(s)-x,game_z(s)-z)>110000 && game_z(fall_rig(q))==root && fall_fade(q)==1000,
        "shattered joints travel independently of the dissolved body");
    steps(26);
    check(count_cue(SFX_SHARD)==cracks+1 && !count_cue(SFX_LAND),"no second shatter or invisible body thud");
    impact_duel();freeze_fighter(q,p);actor_protect(1,9);
    store64(b+KIND,FROST);apply_hit(b,q,p);
    check(living(q) && frozen(q) && !load64(c+KO_PIECES),"Frost respects spawn protection");
    impact_duel();freeze_fighter(q,p);precise_hits=0;
    store64(b+KIND,FROST);apply_hit(b,q,p);
    check(living(q) && frozen(q),"previous recordings retain the old follow-up behavior");
    impact_duel();freeze_fighter(q,p);
    store64(b+KIND,CAST_FLAME);store64(b+DAMAGE,7);apply_hit(b,q,p);
    store64(b+KIND,FROST);apply_hit(b,q,p);
    check(living(q) && !frozen(q) && !load64(c+KO_DIRECT),"fire rescue beats a later Frost finisher");
}
fn stone_at(q,material,r,dx,dy,dz,x,y,z,owner) {
    let b=chunk(0);bytes_fill(b,0,chunk_size);
    x=game_x(q)+x;y=game_y(q)+y-r;z=game_z(q)+z;
    game_place(b,x+dx,y+dy,z+dz);
    store64(b+24,r);store64(b+32,r*2);store64(b+56,material);
    store64(b+THROWN_BY,owner);store64(b+IMPACT_TIME,40);
    return impact(b,x,y,z,0,0,0);
}
fn stone_checks() {
    impact_duel();let q=actor(1);let c=reaction(q);
    store64(q+HELMET,1);store64(q+ROBE,PLATE);
    stone_at(q,ROCK,150,0,0,-410,0,1583,530,actor_address(0));
    check(!living(q) && (load64(q+SEVERED)&SEVER_HEAD) && load64(c+KO_PIECES)==2 &&
        load64(self()+KILLS)==1,"heavy direct stone headshot beats armor and credits thrower");
    let s=impact_piece(c,1);let start=game_z(s);steps(7);
    check(game_z(s)<start-480 && load64(s+S_PITCH),"detached head keeps the hit direction and spins");
    impact_duel();stone_at(q,ROCK,150,0,0,-410,0,1180,530,actor_address(0));
    check(health(q)>0 && health(q)<100 && !load64(q+SEVERED),"chest hit from the same stone is ordinary damage");
    impact_duel();stone_at(q,ROCK,150,0,0,-175,0,1583,423,actor_address(0));
    check(health(q)>0 && health(q)<100,"a slow stone cannot decapitate");
    impact_duel();stone_at(q,ROCK,85,0,0,-410,0,1583,530,actor_address(0));
    check(health(q)>0 && health(q)<100,"fast pebbles cannot decapitate");
    impact_duel();stone_at(q,WOOD,170,0,0,-410,0,1583,530,actor_address(0));
    check(health(q)>0 && health(q)<100,"timber uses ordinary damage");
    impact_duel();stone_at(q,ROCK,150,0,0,-640,349,1620,530,actor_address(0));
    check(living(q) && !load64(q+SEVERED),"near miss beside the head");
    impact_duel();write_command(command(1),CROUCH,0,0,0,0);step_pair();
    stone_at(q,ROCK,150,0,0,-410,0,1117,530,actor_address(0));
    check(!living(q) && (load64(q+SEVERED)&SEVER_HEAD),"a crouch lowers the skull with the wizard");
    impact_duel();actor_protect(1,10);
    stone_at(q,ROCK,150,0,0,-410,0,1583,530,actor_address(0));
    check(health(q)==100 && !load64(c+KO_PIECES),"protected heads stay attached");
    impact_duel();actor_on_guard(1,1,1,0,0);
    stone_at(q,ROCK,150,0,0,-410,0,1583,530,actor_address(0));
    check(health(q)==100 && mana(q)<10000 && !load64(q+SEVERED),"a frontal guard stops a headshot");
    impact_duel();precise_hits=0;
    stone_at(q,ROCK,150,0,0,-410,0,1583,530,actor_address(0));
    check(living(q) && !load64(q+SEVERED),"legacy rocks keep their old outcome");
    impact_duel();
    check(!stone_at(q,ROCK,150,0,-231,0,0,2110,43,0) && health(q)==100,
        "falling stone waits for skull entry");
    stone_at(q,ROCK,150,0,-231,0,0,1879,43,0);
    check(!living(q) && (load64(q+SEVERED)&SEVER_HEAD),"heavy falling stone can cross the skull on the next tick");
}
fn fire_launch() {
    impact_duel();let q=actor(1);let c=reaction(q);let z=game_z(q);
    game_solid(solids,-3000,0,z-3700,3000,5000,z-2900);
    hurt_from(q,self(),200,CAST_FLAME,0,0,-600);steps(6);
    check(game_z(q)==z && game_z(fall_rig(q))<z-2000 && !load64(c+KO_WALL) &&
        game_y(c+KO_BODY)>game_y(q)+600,"a firebolt flings the visible wizard up and across the room");
    steps(3);
    check(load64(c+KO_WALL) && load64(c+KO_FORCE)>300 && load64(c+KO_VZ)>0 &&
        game_z(c+KO_CONTACT)==z-2900 && game_z(c+KO_NORMAL)>0,"firebolt body hits the wall and rebounds");
    check(count_cue(SFX_ROCK)==1 && !count_cue(SFX_LAND) && game_z(fire_path(c,7))>z-2900,
        "impact audio and trail follow the actual collision");
    local_id=1;camera_update();
    check(observed==q && !hide_body && camera_z>z-2900 &&
        dist2(camera_x-game_x(fall_rig(q)),camera_z-game_z(fall_rig(q)))>1800*1800,
        "the victim sees the wall slam without looking through the wall");
    local_id=0;steps(38);
    check(count_cue(SFX_ROCK)==1 && count_cue(SFX_LAND)==1,"one wall slam followed by one landing");
}

// Exercise the replicated hand codec, blade interpolation and edge solve.
// Each sample moves the hilt by 130 mm. The target faces the attacker.
fn blade_duel() {
    impact_duel();let q=actor(1);equip(self(),8);
    move_to(self(),0,0,1800,0,0);move_to(q,0,0,320,180000,0);
    return q;
}
fn blade_injuries() {
    let q=blade_duel();let c=reaction(q);
    blade_pass(1000,1,1,13);
    let loss=arm_cut(load64(q+SEVERED),2);
    check(loss>1000 && loss<2000 && living(q) && health(q)<100 && load64(c+KO_PIECES)==4,
        "an edge crossing the left forearm leaves a living, wounded caster");
    let s=impact_piece(c,2);let z=game_x(s);steps(9);
    check(game_x(s)<z && load64(s+S_PROFILE)==loss && load64(s+120)>0,
        "the detached forearm follows the edge with its cut station");
    blade_duel();blade_pass(1240,-1,-1,13);
    let right=arm_cut(load64(q+SEVERED),3);
    check(right>0 && right<1000 && living(q) && load64(c+KO_PIECES)==8,
        "reverse arc severs the other upper arm");
    let reserve=mana(q);
    write_command(command(1),0,FIRE,0,0,1);step_pair();
    check(mana(q)<reserve && arm_cut(load64(q+SEVERED),3)==right,
        "a wizard can still cast through the missing sword hand");
    let rig=prepare_hit_rig(q);let i=0;let missing=1;
    while i<load64(rig) {
        if load64(rig+8+i*hit_link_bytes+HIT_PART)==(3|HIT_DISTAL) {missing=0;}
        i=i+1;
    }
    check(missing,"the detached forearm leaves the combat rig");
    blade_duel();write_command(command(1),CROUCH,0,0,0,0);blade_pass(1450,1,1,13);
    check(living(q) && !load64(q+SEVERED),"a crouching wizard ducks the standing neck cut");
    blade_duel();blade_pass(1450,1,1,6);
    check(living(q) && !load64(q+SEVERED),"entering the neck is not yet a complete cut");
    blade_duel();blade_pass(1450,1,0,13);
    check(living(q) && !load64(q+SEVERED),"a flat blade cannot sever the neck");
    blade_duel();blade_pass(1580,1,1,13);
    check(living(q) && !(load64(q+SEVERED)&SEVER_HEAD),"a face slash is not a neck cut");
    blade_duel();actor_protect(1,30);blade_pass(1450,1,1,13);
    check(health(q)==100 && !load64(q+SEVERED) && !load64(c+KO_PIECES),"an immune wizard remains whole");
    blade_duel();precise_hits=0;blade_pass(1450,1,1,13);
    check(living(q) && !load64(q+SEVERED),"previous sword recordings use the original hitbox");
    blade_duel();blade_pass(1450,1,1,13);
    check(!living(q) && load64(q+SEVERED)&SEVER_HEAD && load64(c+KO_PIECES)==2 &&
        fallen(q) && score_a==1,"a complete neck cut detaches the head and scores once");
    let h=checksum();let saved=impacts;let marks=contact_marks;impacts=0;contact_marks=0;
    blade_duel();blade_pass(1450,1,1,13);
    check(impacts && !living(q) && load64(q+SEVERED)&SEVER_HEAD && checksum()==h,
        "a dedicated simulation agrees with a client rendering the same cut");
    impacts=saved;contact_marks=marks;
    blade_duel();blade_pass(1450,-1,-1,13);
    check(!living(q) && load64(q+SEVERED)&SEVER_HEAD,"clean neck cut from the other side");
    steps(duel_pause+1);
    check(living(q) && !load64(q+SEVERED) && !load64(c+KO_PIECES),"new round clears body damage and missing limbs");
}

fn guided_strike(rise,expected) {
    let q=blade_duel();
    guide_begin();guide_motion(0,-rise);
    let i=0;
    while i<25 {
        if i==12 {guide_button(1);}
        if i>=12 {guide_motion(-44,0);}
        guide_frame(1,0);next_hand_input(hand_command(0));step_pair();
        i=i+1;
    }
    guide_button(0);guide_active=0;
    check(health(q)<100 && (load64(q+SEVERED)&7)==expected && (!living(q))==(expected==SEVER_HEAD),
        "only a guided mouse stroke through the neck is lethal");
}
