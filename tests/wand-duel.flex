// Comprehensive checks for the 270 mm magic wand, fast WAND_BOLT shots,
// timed flick block/reflect (VR and desktop), dodging, shield parity and V-guide.
fn wand_len3(a,b) {
    let dx=game_x(b)-game_x(a);let dy=game_y(b)-game_y(a);let dz=game_z(b)-game_z(a);
    return render_root(dx*dx+dy*dy+dz*dz);
}
fn wand_pose_buf(pos,bas,x,y,z,fx,fy,fz,ux,uy,uz) {
    game_vector(pos,x,y,z);
    game_vector(bas,fx,fy,fz);
    game_vector(bas+24,0,0,0);
    game_vector(bas+48,ux,uy,uz);
}
fn wand_duel_reset() {
    vr_clear_hands();guide_active=0;
    store64(hand_command(0),0);store64(hand_command(1),0);
    game_input_sample(input,0);choice=0;
    versus(0);
    move_to(actor(0),0,0,0,180000,0);
    move_to(actor(1),0,0,4400,0,0);
    equip(actor(0),6);equip(actor(1),6);
}
fn wand_duel_checks() {
    let pos=alloc(24);let bas=alloc(72);

    // 1. 270 mm physical geometry (-50 mm pommel to +220 mm tip).
    wand_duel_reset();
    let p=actor(0);let q=actor(1);
    vr_alloc_hands();vr_set_hand_mode(1,1);vr_playspace_yaw=0;
    store64(vr_hand_pos+24,200);store64(vr_hand_pos+32,-180);store64(vr_hand_pos+40,-420);
    game_vector(vr_hand_basis+72,0,0,-1000000);game_vector(vr_hand_basis+120,1000000,0,0);
    vr_sword_poll(p,0);vr_sword_poll(p,0);
    let b=tracked_blade(p);
    check(vr_blade_direct(p) && wand_len3(b,b+B_TIP)==220 && wand_len3(b+B_ROOT,b+B_TIP)==270,
        "wand geometry is 270 mm total with 220 mm from grip to tip");

    // 2. VR trigger shooting from wand tip along wand axis (independent of head look),
    //    plus damage, mana cost, cooldown and wall clamp.
    wand_duel_reset();
    move_to(p,0,0,0,0,0);
    move_to(q,3200,0,-420,270000,0);
    wand_pose_buf(pos,bas,200,-180,-420,1000000,0,0,0,1000000,0);
    require(encode_hand(hand_command(0),pos,bas,1,0,1),"Encoding shot pose");
    steps(1);
    require(encode_hand(hand_command(0),pos,bas,1,0,0),"Encoding held shot pose");
    b=tracked_blade(p);
    let tx=game_x(b+B_TIP);let ty=game_y(b+B_TIP);let tz=game_z(b+B_TIP);
    tap(FIRE,6);
    check(load64(bolt(0)+KIND)==WAND_BOLT && mana(p)==9550 && load64(hand(p)+WAIT)==14 &&
        load64(bolt(0)+8)==tx+1100 && load64(bolt(0)+16)==ty && load64(bolt(0)+24)==tz &&
        load64(bolt(0)+32)==1100 && load64(bolt(0)+40)==0 && load64(bolt(0)+48)==0,
        "VR wand shoots fast WAND_BOLT from tip along wand axis");
    steps(2);
    check(health(q)==85 && !load64(bolt(0)),"WAND_BOLT deals 15 damage along wand axis");

    wand_duel_reset();
    move_to(p,0,0,750,0,0);
    move_to(q,0,0,-1000,180000,0);
    put_cell(0,0,0,ROCK);put_cell(0,1,0,ROCK);rebuild();
    wand_pose_buf(pos,bas,0,0,-200,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(0),pos,bas,1,0,1),"Encoding wall-clamp pose");
    steps(1);
    require(encode_hand(hand_command(0),pos,bas,1,0,0),"Encoding held wall-clamp pose");
    tap(FIRE,6);
    check(mana(p)==9550 && !load64(bolt(0)),"VR wand shot clamps spawn in front of intervening wall");
    steps(3);
    check(!load64(bolt(0)) && health(q)==100,"clamped wand shot cannot pierce intervening wall");

    // 3a. Timed VR flick reflect + ownership.
    wand_duel_reset();
    wand_pose_buf(pos,bas,0,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,1),"Encoding defender init");
    tap(FIRE,6);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding defender hold");
    steps(1);
    wand_pose_buf(pos,bas,50,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding defender flick");
    steps(1);
    check(reflected==1 && load64(bolt(0)+BOUNCES)==1 && bolt_owner(bolt(0))==q &&
        !load64(q+WAND_FLICK) && load64(q+WAND_FLICK_CD)<=5 && health(q)==100,
        "timed VR flick reflects incoming WAND_BOLT");

    // 3b. Aimed VR return to a 3rd fighter.
    wand_duel_reset();
    let r=init_fighter(2,WIZARD,1,0,-2200,0,1200,0);equip(r,6);stun(r,20);
    let dx=game_x(r)-game_x(q);let dz=game_z(r)-(game_z(q)-700);
    let dl=as_max(1,render_root(dist2(dx,dz)));
    let fx=dx*1000000/dl;let fz=dz*1000000/dl;
    wand_pose_buf(pos,bas,0,-160,-400,fx,0,fz,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,1),"Encoding aimed defender init");
    tap(FIRE,6);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding aimed defender hold");
    steps(1);
    wand_pose_buf(pos,bas,50,-160,-400,fx,0,fz,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding aimed defender flick");
    steps(2);
    check(reflected==1 && bolt_owner(bolt(0))==q && load64(bolt(0)+32)< -300,
        "aimed VR flick redirects bolt along wand axis");
    steps(5);
    check(health(r)==85 && health(p)==100,"aimed VR return strikes the third target");

    // 3c. Cross-body swat falls back to AIM direction.
    wand_duel_reset();
    wand_pose_buf(pos,bas,0,-160,-400,1000000,0,0,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,1),"Encoding cross-body init");
    tap(FIRE,6);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding cross-body hold");
    steps(1);
    wand_pose_buf(pos,bas,50,-160,-400,1000000,0,0,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding cross-body flick");
    steps(2);
    check(reflected==1 && bolt_owner(bolt(0))==q && game_abs(load64(bolt(0)+32))<20 && load64(bolt(0)+48)< -1000,
        "cross-body VR swat returns bolt along gaze AIM");

    // 3d. Multi-bounce rally caps at 5 bounces then blocks.
    wand_duel_reset();
    move_to(q,0,0,1800,0,0);
    let shot=cast(p,WAND_BOLT,wand_bolt_speed,15,2,wand_bolt_life);
    check(shot!=0,"rally bolt launched");
    let bi=0;
    while bi<5 {
        let def=q;if bi%2 {def=p;}
        store64(def+WAND_FLICK,9);store64(def+WAND_FLICK_POWER,2);store64(def+WAND_FLICK_CD,0);
        game_vector(shot+8,game_x(def),eye(def)-160,game_z(def)+((bi%2)*2-1)*500);
        game_vector(shot+32,0,0,(1-(bi%2)*2)*1100);
        store64(shot,wand_bolt_life);
        fly(shot);
        bi=bi+1;
    }
    check(load64(shot+BOUNCES)==5 && reflected==5,"five consecutive wand reflections succeed");
    store64(p+WAND_FLICK,9);store64(p+WAND_FLICK_POWER,2);store64(p+WAND_FLICK_CD,0);
    game_vector(shot+8,game_x(p),eye(p)-160,game_z(p)+500);
    game_vector(shot+32,0,0,-1100);
    fly(shot);
    check(!load64(shot) && reflected==5 && health(p)==100,"sixth flick blocks instead of exceeding bounce cap");

    // 4a. Soft flick (speed 32..39) blocks without reflecting.
    wand_duel_reset();
    wand_pose_buf(pos,bas,0,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,1),"Encoding soft check init");
    steps(1);
    wand_pose_buf(pos,bas,35,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding soft check flick");
    steps(1);
    check(load64(q+WAND_FLICK)==8 && load64(q+WAND_FLICK_POWER)==1,"soft flick grants block power only");
    wand_duel_reset();
    wand_pose_buf(pos,bas,0,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,1),"Encoding soft init");
    tap(FIRE,6);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding soft hold");
    steps(1);
    wand_pose_buf(pos,bas,35,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding soft flick");
    steps(1);
    check(!load64(bolt(0)) && !reflected && load64(q+WAND_FLICK_CD)==21 && health(q)==100,
        "soft VR flick blocks WAND_BOLT");

    // 4b. Late flick ticks (1..3) block without reflecting.
    wand_duel_reset();
    let late_shot=cast(p,WAND_BOLT,wand_bolt_speed,15,2,wand_bolt_life);
    store64(q+WAND_FLICK,2);store64(q+WAND_FLICK_POWER,2);
    game_vector(late_shot+8,game_x(q),eye(q)-160,game_z(q)-900);
    game_vector(late_shot+32,0,0,1100);
    fly(late_shot);
    check(!load64(late_shot) && !reflected && health(q)==100,"late flick ticks block without reflecting");

    // 4c. Low-mana fallback blocks when reflect cost cannot be paid.
    wand_duel_reset();
    set_mana(q,500);
    let low_shot=cast(p,WAND_BOLT,wand_bolt_speed,15,2,wand_bolt_life);
    store64(q+WAND_FLICK,9);store64(q+WAND_FLICK_POWER,2);
    game_vector(low_shot+8,game_x(q),eye(q)-160,game_z(q)-900);
    game_vector(low_shot+32,0,0,1100);
    fly(low_shot);
    check(!load64(low_shot) && !reflected && health(q)==100 && mana(q)<500,
        "low-mana reflect flick downgrades to block");

    // 5. Bad timing / anti-spam / discontinuity / out-of-reach miss.
    wand_duel_reset();
    wand_pose_buf(pos,bas,0,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,1),"Encoding stationary init");
    tap(FIRE,6);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding stationary hold");
    steps(5);
    check(health(q)==85 && !reflected,"stationary wand cannot block WAND_BOLT");

    wand_duel_reset();
    wand_pose_buf(pos,bas,0,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,1),"Encoding spam init");
    steps(1);
    wand_pose_buf(pos,bas,55,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding early flick");
    steps(1);
    steps(9);
    wand_pose_buf(pos,bas,0,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding spam retry");
    steps(1);
    check(!load64(q+WAND_FLICK) && load64(q+WAND_FLICK_CD)>0,"early flick cooldown prevents spam");

    wand_duel_reset();
    wand_pose_buf(pos,bas,0,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,1),"Encoding jump init");
    steps(1);
    wand_pose_buf(pos,bas,600,-160,-400,0,0,-1000000,0,1000000,0);
    require(encode_hand(hand_command(1),pos,bas,1,0,0),"Encoding jump pose");
    steps(1);
    check(!load64(q+WAND_FLICK),"tracking jump resets without granting flick");

    wand_duel_reset();
    wand_pose_buf(pos,bas,0,-160,-400,0,0,-1000000,0,1000000,0);
    track_sword(q,pos,bas,1,0);track_sword(q,pos,bas,1,0);
    store64(q+WAND_FLICK,9);store64(q+WAND_FLICK_POWER,2);
    check(wand_contact(q,1200,eye(q)-160,game_z(q)-1200,0,0,1100,0)>1000000,
        "out-of-reach bolt misses wand flick sphere");

    // 6. Dodging: sidestep/dash and crouching under head-height bolt.
    wand_duel_reset();
    write_command(command(1),4,4|DASH,0,0,6);tap(FIRE,6);steps(6);
    check(health(q)==100 && game_abs(game_x(q))>400,"sidestep dash dodges narrow WAND_BOLT");

    wand_duel_reset();
    write_command(command(1),CROUCH,CROUCH,0,0,6);tap(FIRE,6);steps(6);
    check(health(q)==100 && load64(q+BOX+32)<eye(p),"crouching ducks under eye-level WAND_BOLT");

    // 7. Shield compatibility: absorb + recoil, centre reflect, wing deflect.
    wand_duel_reset();
    move_to(q,0,0,4400,0,0);equip(q,2);
    write_command(command(1),BLOCK,0,0,0,2);tap(FIRE,6);steps(6);
    check(health(q)==100 && !reflected && load64(q+VZ)>0 && mana(q)<10000,
        "held shield absorbs WAND_BOLT with recoil");

    wand_duel_reset();equip(q,2);
    tap(FIRE,6);steps(2);
    write_command(command(1),BLOCK,BLOCK,0,0,2);steps(3);
    check(reflected==1 && load64(bolt(0)+BOUNCES)==1 && bolt_owner(bolt(0))==q &&
        game_abs(load64(bolt(0)+32))<20 && load64(bolt(0)+48)< -1000,
        "shield flat centre reflects WAND_BOLT along aim");

    wand_duel_reset();equip(q,2);move_to(q,400,0,4400,0,0);
    tap(FIRE,6);steps(2);
    write_command(command(1),BLOCK,BLOCK,0,0,2);steps(3);
    check(reflected==1 && load64(bolt(0)+BOUNCES)==1 && load64(bolt(0)+32)!=0,
        "shield curved wing deflects WAND_BOLT sideways");

    // 8. Desktop RMB flick reflect, held RMB guard, and V-guided mouse wand.
    wand_duel_reset();
    tap(FIRE,6);steps(2);
    write_command(command(1),ALT,ALT,0,0,6);steps(3);
    check(reflected==1 && bolt_owner(bolt(0))==q && health(q)==100,
        "desktop RMB flick reflects incoming WAND_BOLT");

    wand_duel_reset();
    write_command(command(1),ALT,ALT,0,0,6);steps(1);
    write_command(command(1),ALT,0,0,0,6);steps(9);
    check(!load64(q+WAND_FLICK) && guarding(q)==1,"held RMB enters wand guard after flick expires");
    tap(FIRE,6);steps(6);
    check(health(q)==100 && !reflected && mana(q)<9800,"held RMB wand guard absorbs WAND_BOLT");

    wand_duel_reset();
    guide_begin();
    guide_frame(1,0);next_hand_input(hand_command(0));
    tap(FIRE,6);
    check(guide_active && display_hand(p) && vr_blade_direct(p),"V-guide activates tracked wand");
    let gtip=tracked_blade(p)+B_TIP;let gaxis=tracked_blade(p)+B_AXIS;
    check(load64(bolt(0)+KIND)==WAND_BOLT &&
        load64(bolt(0)+8)==game_x(gtip)+game_x(gaxis)*1100/1000000 &&
        load64(bolt(0)+16)==game_y(gtip)+game_y(gaxis)*1100/1000000 &&
        load64(bolt(0)+24)==game_z(gtip)+game_z(gaxis)*1100/1000000,
        "V-guided wand fires from tracked tip");

    wand_duel_reset();
    guide_begin();
    guide_frame(1,0);next_hand_input(hand_command(0));step_world();
    let in_shot=cast(q,WAND_BOLT,wand_bolt_speed,15,2,wand_bolt_life);
    game_vector(in_shot+8,game_x(p),eye(p)-160,game_z(p)+1200);
    game_vector(in_shot+32,0,0,-1100);
    guide_motion(120,0);guide_frame(1,0);next_hand_input(hand_command(0));step_world();
    check(load64(p+WAND_FLICK)>0 || reflected==1,"V-guided fast mouse flick triggers wand flick");
    steps(2);
    check(reflected==1 && health(p)==100,"V-guided fast mouse flick reflects incoming WAND_BOLT");
    guide_active=0;vr_clear_hands();

    // 9. Levitation spell (choice=13 / T on desktop / R-Stick Up or Right Pinky Pinch in VR).
    wand_duel_reset();
    tap(0,13);
    check(load64(bolt(0)+KIND)==LEVITATE && mana(p)==9400 && load64(hand(p)+WAIT)==55 &&
        load64(bolt(0)+48)==700,"choice=13 fires LEVITATE bolt for 6 mana upfront at 700 mm/tick");
    steps(6);
    check(health(q)==95 && load64(q+LEVITATING)>140 && !load64(bolt(0)) &&
        load64(p+LEV_TARGET)==actor_address(seat(q)) && load64(q+LEV_OWNER)==actor_address(seat(p)) &&
        mana(p)<9400,"LEVITATE captures enemy wizard, links caster, and drains capture mana");
    write_command(command(1),1|JUMP,JUMP,0,0,6);steps(45);
    check(game_y(q)>2000 && game_z(q)>3300,"levitated wizard hovers above 2 m and cannot sprint or jump away");
    write_command(command(1),0,0,0,0,6);steps(140);
    check(!load64(q+LEVITATING) && !load64(p+LEV_TARGET) && !load64(q+LEV_OWNER) &&
        game_y(q)==0 && game_grounded(q),"levitated wizard descends and clears link when spell expires");

    // 9b. Mid-air combo: Stun clears LEVITATING and topples target from mid-air.
    wand_duel_reset();
    tap(0,13);steps(50);
    check(load64(q+LEVITATING)>0 && game_y(q)>2000,"target hovering before mid-air stun");
    steps(6);
    set_angles(p,180000,angle_toward(eye(q)-eye(p),game_z(q)-game_z(p)));
    tap(THIRD,6);steps(8);
    check(!load64(q+LEVITATING) && tumbling(q)>0,"stun bolt clears levitation and launches mid-air ragdoll");

    // 9c. Counterplay: wand flick reflects LEVITATE back onto caster; shield parry reflects (release to hold).
    wand_duel_reset();
    tap(0,13);steps(4);
    write_command(command(1),ALT,ALT,0,0,6);steps(9);
    check(reflected==1 && load64(p+LEVITATING)>0 && !load64(q+LEVITATING),
        "timed wand flick reflects LEVITATE back onto caster");
    wand_duel_reset();equip(q,2);
    tap(0,13);steps(4);
    write_command(command(1),BLOCK,BLOCK,0,0,2);steps(1);
    write_command(command(1),0,0,0,0,2);steps(8);
    check(reflected==1 && load64(p+LEVITATING)>0,"shield parry reflects LEVITATE back onto caster");

    // 9d. Monster & loose prop levitation.
    setup(SURVIVAL,0);spawn_in=5000;
    p=self();equip(p,6);set_angles(p,0,0);
    let m=add_mob(0,0,-3500,TROLL);
    tap(0,13);steps(45);
    check(load64(m+LEVITATING)>0 && game_y(m)>1800,"LEVITATE lifts a troll off the ground");
    setup(SANDBOX,0);p=self();equip(p,6);set_angles(p,0,-20000);
    let loot_d=place_loot(game_x(p),game_z(p)-4300,POTION);
    let loot_i=(loot_d-loot)/80;let lb=loot_body(loot_i);
    tap(0,13);steps(12);
    check(load64(lb+88)== -3,"LEVITATE reverses gravity on nearby loose pickup");

    // 9e. VR bare-hand pinky pinch casts LEVITATE on right hand and THIRD (Stun) on left hand.
    setup(SURVIVAL,0);spawn_in=5000;p=self();observed=p;equip(p,6);
    vr_alloc_hands();vr_set_hand_mode(0,2);vr_set_hand_mode(1,2);
    store64(vr_hand_gest,VR_GESTURE_PINCH_LITTLE);
    store64(vr_hand_gest+32,VR_GESTURE_PINCH_LITTLE);
    choice=0;let gbits=vr_hand_gesture_bits();
    check(choice==13 && (gbits&THIRD)!=0,"VR pinky pinches map to LEVITATE and STUN on wand");
    choice=0;vr_clear_hands();observed=0;

    // 9f. Force-based mana scaling: mass & opposing motion direction.
    let troll_cap=levitate_cost_for(110,0,0,0,0,115,0,10);
    let wiz_cap=levitate_cost_for(wizard_mass,0,0,0,0,115,0,10);
    let spider_cap=levitate_cost_for(36,0,0,0,0,115,0,10);
    check(troll_cap>wiz_cap && wiz_cap>spider_cap,
        "levitation capture cost scales with target mass");
    let rock_rest=levitate_cost_for(material_mass(ROCK)*12,0,0,0,0,75,0,14);
    let wood_rest=levitate_cost_for(material_mass(WOOD)*12,0,0,0,0,75,0,14);
    let rock_fall=levitate_cost_for(material_mass(ROCK)*12,0,-120,0,0,75,0,14);
    let rock_rise=levitate_cost_for(material_mass(ROCK)*12,0,60,0,0,75,0,14);
    let wiz_opp=levitate_cost_for(wizard_mass,0,0,200,0,115,140,10);
    check(rock_rest>wood_rest*4 && rock_fall>rock_rest*2 && rock_rest>rock_rise*2 && wiz_opp>wiz_cap,
        "levitation costs more for heavy bodies and opposing motion");

    // 9g. Low-mana capture rejection and hover drop on exhaustion.
    wand_duel_reset();
    p=actor(0);q=actor(1);
    set_mana(p,1000);
    tap(0,13);steps(6);
    check(health(q)==95 && !load64(q+LEVITATING) && !load64(p+LEV_TARGET),
        "low mana rejects levitation capture after upfront cast");
    wand_duel_reset();
    p=actor(0);q=actor(1);
    tap(0,13);steps(6);
    check(load64(q+LEVITATING)>0 && load64(p+LEV_TARGET)==actor_address(seat(q)),
        "full mana captures target");
    set_mana(p,0);steps(2);
    check(!load64(q+LEVITATING) && !load64(p+LEV_TARGET) && !load64(q+LEV_OWNER),
        "running out of mana drops levitation hold");

    // 9h. Non-stunned target fires back; stun or caster guard breaks hold; caster slowed.
    wand_duel_reset();
    p=actor(0);q=actor(1);
    tap(0,13);steps(15);
    check(load64(q+LEVITATING)>0,"target hovers before firing back");
    set_angles(q,0,angle_toward(eye(p)-eye(q),game_z(q)-game_z(p)));
    write_command(command(1),FIRE,FIRE,0,0,6);steps(1);
    write_command(command(1),0,0,0,0,6);steps(6);
    check(health(p)==85,"non-stunned levitated target can fire WAND_BOLT back");
    wand_duel_reset();
    p=actor(0);q=actor(1);
    tap(0,13);steps(15);
    set_angles(q,0,angle_toward(eye(p)-eye(q),game_z(q)-game_z(p)));
    write_command(command(1),THIRD,THIRD,0,0,6);steps(1);
    write_command(command(1),0,0,0,0,6);steps(10);
    check(tumbling(p)>0 && !load64(q+LEVITATING) && !load64(p+LEV_TARGET),
        "levitated target stunning caster breaks levitation hold");
    wand_duel_reset();
    p=actor(0);q=actor(1);
    tap(0,13);steps(10);
    run_action(BLOCK,6,2);game_input_sample(input,0);
    check(!load64(q+LEVITATING) && !load64(p+LEV_TARGET),
        "raising shield drops caster levitation hold");
    wand_duel_reset();
    p=actor(0);q=actor(1);
    tap(0,13);steps(10);
    let sz0=game_z(p);
    write_command(command(0),1|SPRINT,0,0,0,6);steps(10);
    check(game_abs(game_z(p)-sz0)<1100,"caster cannot sprint while holding levitation");

    // 9i. Direct mid-air pickup catch.
    setup(SANDBOX,0);p=self();equip(p,6);set_angles(p,0,0);
    let air_d=place_loot(game_x(p),game_z(p)-3500,POTION);
    let air_b=loot_body((air_d-loot)/80);
    game_place(air_b,game_x(p),1350,game_z(p)-3500);store64(air_b+40,-10);
    tap(0,13);steps(8);
    check(load64(air_b+88)== -3 && load64(air_b+40)>0,"LEVITATE catches falling pickup directly in mid-air");

    // 9j. Telekinetic steering & release-to-fling momentum on enemy wizard.
    wand_duel_reset();
    p=actor(0);q=actor(1);
    tap(0,13);steps(12);
    let m_stat=mana(p);
    let i_hold=0;while i_hold<10 {step_world();i_hold=i_hold+1;}
    let stat_spent=m_stat-mana(p);
    wand_duel_reset();
    p=actor(0);q=actor(1);
    tap(0,13);steps(12);
    let m_whip=mana(p);
    let qx0=game_x(q);
    i_hold=0;
    while i_hold<10 {
        mouse_x=5000;step_world();i_hold=i_hold+1;
    }
    let whip_spent=m_whip-mana(p);
    check(game_x(q)-qx0 < -600 && load64(q+VX)<= -120 && whip_spent>stat_spent,
        "whipping aim steers levitated wizard laterally and costs extra mana");
    let rel_x=game_x(q);
    tap(0,13);
    check(!load64(q+LEVITATING) && !load64(p+LEV_TARGET) && load64(q+FLUNG)>0,
        "pressing levitate again releases wizard with fling momentum");
    steps(25);
    check(rel_x-game_x(q)>=2500,"released wizard flies along swing momentum");

    // 9k. Telekinetic steering & release-to-fling momentum on troll.
    setup(SURVIVAL,0);spawn_in=5000;
    p=self();equip(p,6);set_angles(p,0,0);
    let tm=add_mob(0,0,-3500,TROLL);
    tap(0,13);steps(16);
    check(load64(tm+LEVITATING)>0,"troll levitated before whip");
    i_hold=0;
    while i_hold<10 {
        mouse_x=5000;step_world();i_hold=i_hold+1;
    }
    let tx_rel=game_x(tm);
    tap(0,13);
    check(!load64(tm+LEVITATING) && load64(tm+FLUNG)>0,"troll released with fling momentum");
    steps(25);
    check(game_x(tm)-tx_rel>=2000,"flung troll travels laterally after release");
    steps(80);
    check(!load64(tm+FLUNG) && game_grounded(tm),"flung troll lands and clears fling state");

    // 9l. Gravity LMB fling parity (arms IMPACT_TIME and THROWN_BY when released fast).
    setup(SANDBOX,0);p=self();equip(p,5);
    set_angles(p,0,angle_toward(400-eye(p),3500));
    let gd=place_loot(game_x(p),game_z(p)-3500,POTION);
    let gb=loot_body((gd-loot)/80);
    game_input_sample(input,FIRE);steps(1);
    check(load64(p+GRAB)!=0,"gravity spell grabbed pickup");
    i_hold=0;
    while i_hold<6 {
        mouse_x=6000;step_world();i_hold=i_hold+1;
    }
    let gx_rel=game_x(gb);
    game_input_sample(input,0);step_world();
    check(load64(gb+IMPACT_TIME)>0 && source_actor(load64(gb+THROWN_BY))==p,
        "releasing fast gravity grab arms impact credit");
    steps(10);
    check(game_x(gb)-gx_rel>800,"released gravity pickup keeps flying laterally");

    // 9m. Unified Levitation: Wand T rips a ROCK block off a wall, steers it, and flings on second T.
    setup(SANDBOX,0);p=self();equip(p,6);set_angles(p,0,0);
    let cz_m=game_z(p)/1000-4;
    put_cell(0,0,cz_m,ROCK);put_cell(0,1,cz_m,ROCK);rebuild();
    tap(0,13);steps(10);
    let wg=load64(p+GRAB);
    check(wg>0 && grab_mass(wg)==7 && load64(grab_owner(wg))==1,
        "wand LEVITATE rips rock block into unified grab hold");
    let wb=object_body(wg);
    let wx0=game_x(wb);
    i_hold=0;
    while i_hold<8 {
        mouse_x=5500;step_world();i_hold=i_hold+1;
    }
    check(game_x(wb)-wx0>500,"wand LEVITATE steers ripped rock block sideways");
    tap(0,13);
    check(!load64(p+GRAB) && load64(wb+IMPACT_TIME)>0 && source_actor(load64(wb+THROWN_BY))==p,
        "second T releases steered rock block with throw impact credit");

    // 9n. Star Wars-style laser bolts + rapid chain wand-flick deflection (CD <= 5 on reflect).
    wand_duel_reset();
    p=actor(0);q=actor(1);
    let pb1=launch(p,PULSE,1500,14,1,80,0,0,1000000);
    game_vector(pb1+8,game_x(q),eye(q)-160,game_z(q)-1600);
    write_command(command(1),ALT,ALT,0,0,6);steps(1);
    write_command(command(1),0,0,0,0,6);steps(1);
    check(reflected==1 && load64(q+WAND_FLICK_CD)<=5 && health(q)==100,
        "wand reflect shortens flick cooldown for rapid chain deflection");
    steps(5);
    let pb2=launch(p,PULSE,1500,14,1,80,0,0,1000000);
    game_vector(pb2+8,game_x(q),eye(q)-160,game_z(q)-1600);
    write_command(command(1),ALT,ALT,0,0,6);steps(1);
    write_command(command(1),0,0,0,0,6);steps(4);
    check(reflected==2 && health(q)==100 && health(p)<100,
        "chained wand flicks deflect consecutive PULSE laser bolts back at shooter");

    // 9o. GRAV_GUN removed from supply racks; CROSSBOW takes its rack slot.
    setup(DUEL,0);
    let saw_grav_gun=0;let saw_xbow=0;let li=0;
    while li<loot_max {
        let lk=load64(pickup(li));
        if lk==15 {saw_grav_gun=1;}
        if lk==CROSSBOW {saw_xbow=1;}
        li=li+1;
    }
    check(!saw_grav_gun && saw_xbow,"stock drops CROSSBOW instead of removed GRAV_GUN");
}
