import "../game/app.flex";
import "mouse-blade.flex";

// Capture real simulation poses, projectile lights and terrain after input.
fn advance_action(held,slot,steps) {
    game_input_sample(input,held);choice=slot;
    while steps>0 {step_world();steps=steps-1;}
}
fn capture_frame(path) {capture=path;screenshot();}
fn timber_view(path,overhead) {
    let before=checksum();
    camera_update();hide_body=1;
    if overhead {perspective(0,5500,700,0,900,0,1520000);}
    else {perspective(0,1340,4700,0,1100,0,1590000);}
    draw_view();
    require(fire_start<game_count(scene) && game_scene_ok(scene),"Missing fire volume");
    require(render_finish(device,0) && render_capture_png(device,path,width,height,0),"Burning timber");
    require(checksum()==before,"Fire rendering changed combat state");
}
fn shield_frames() {
    rules=DUEL;humans=2;party_builds=4;local_id=1;restart(235);
    let hit=0;
    while tick<153 {
        let fire=0;if tick<90 {fire=FIRE;}
        let guard=0;if tick>=122 {guard=BLOCK;}
        write_command(command(0),fire,fire&(load64(actor(0)+HELD)^ -1),0,0,1);
        write_command(command(1),guard,guard&(load64(self()+HELD)^ -1),0,0,2);
        require(step_pair(),"Shield duel");
        if load64(self()+SHIELD_FLASH)==shield_ticks {
            require(reflected==1 && load64(self()+SHIELD_PAID)==2900,"Missing return cost");
            capture_frame("target/shield-hit.png");hit=1;
        }
    }
    require(hit,"Missing shield contact frame");capture_frame("target/shield-rest.png");
}
// A stationary second camera reveals the feet and the far hand. Render
// without the HUD so weapon colours cannot be confused with a slot icon.
fn portrait(path,phase) {
    pose_phase=phase;
    camera_update();
    let p=self();let x=game_x(p);let z=game_z(p);
    perspective(x-1350,1260,z-4050,x,1220,z-243,2130000);
    draw_view();
    require(render_finish(device,0) && render_capture_png(device,path,width,height,0),"Combat portrait");
    pose_phase=1000;
}
// Stay level with the floor and follow only the horizontal displacement.
// The vertical rise, fall and recovery must come from the simulated joints.
fn launch_frame(p,path) {
    let before=checksum();
    pose_phase=670;camera_update();
    let z=game_z(p);
    perspective(3850,1480,z+1460,0,1190,z,2080000);
    draw_view();
    require(render_finish(device,0) && render_capture_png(device,path,width,height,0),"Wand frame");
    require(before==checksum(),"Drawing a ragdoll changed the match");
    pose_phase=1000;
}
fn wand_frames() {
    start_slot=1;rules=DUEL;humans=2;restart(25);
    let q=actor(1);game_place(q,0,0,5300);bounds(q);
    advance_action(0,6,1);portrait("target/wand.png",1000);
    advance_action(THIRD,6,1);advance_action(0,0,3);
    launch_frame(q,"target/wand-bolt.png");
    advance_action(0,0,16);require(tumbling(q) && game_y(q)>1000,"Missing launch");
    launch_frame(q,"target/wand-flight.png");
    advance_action(0,0,18);require(tumbling(q) && game_grounded(q),"Missing landing");
    launch_frame(q,"target/wand-down.png");
    advance_action(0,0,16);require(!tumbling(q),"Missing recovery");
    launch_frame(q,"target/wand-up.png");
    rules=SURVIVAL;humans=1;restart(235);spawn_in=5000;
    let ogre=add_mob(0,0,-1600,TROLL);
    advance_action(0,6,24);advance_action(THIRD,6,1);advance_action(0,0,15);
    require(tumbling(ogre) && !actor_windup(seat(ogre)),"Wand failed to interrupt the slam");
    launch_frame(ogre,"target/wand-orc.png");
}
fn set_pose_pt(joints,idx,x,y,z,r) {
    let p=joints+idx*32;
    store64(p,x);store64(p+8,y);store64(p+16,z);store64(p+24,r);
}
// A stopped stroke scores the outside of the bracer. Let the orc start
// lifting its hand before checking that the mark stayed on the metal.
fn bracer_frames() {
    rules=SURVIVAL;humans=1;restart(235);spawn_in=5000;
    let p=self();observed=p;equip(p,8);
    let q=add_mob(0,0,-1480,TROLL);set_angles(q,180000,0);stun(q,9);
    vr_alloc_hands();vr_set_hand_mode(1,1);
    game_vector(vr_hand_basis+72,0,0,-1000000);game_vector(vr_hand_basis+120,1000000,0,0);
    let t=0;
    while t<=6 {
        game_vector(vr_hand_pos+24,840-115*as_min(t,5),1200-eye(p),-425);
        game_input_sample(input,vr_sword_poll(p,0));step_world();t=t+1;
    }
    vr_clear_hands();advance_action(0,0,10);
    let m=active_mark(q);
    require(m && load64(m+16)==14 && !load64(q+SEVERED) && actor_windup(seat(q)),"Bracer wound");
    let before=checksum();
    camera_update();orc_joints(q,orc_dance_frame(q));
    let at=hit_point(10);game_ragdoll_mix(at,hit_point(11),440);
    perspective(game_x(at)+1000,game_y(at)+140,game_z(at)+580,game_x(at),game_y(at),game_z(at),2350000);
    draw_view();
    require(render_finish(device,0) && render_capture_png(device,"target/nick.png",width,height,0),"Bracer frame");
    store64(m,0);draw_view();
    require(render_finish(device,0) && render_capture_png(device,"target/bracer.png",width,height,0),"Bracer reference");
    require(before==checksum(),"Drawing a cosmetic wound changed the match");
    observed=0;
}
fn vr_hand_frames() {
    mode=PLAY;rules=DUNGEON;humans=1;local_id=0;start_slot=1;restart(235);
    advance_action(0,1,120);
    vr_mode=2;vr_init();
    vr_set_hand_mode(0,2);vr_set_hand_mode(1,2);
    // Open left hand floating in upper-left foreground.
    let jl=vr_hand_joints;
    set_pose_pt(jl,0,-235,-165,-465,18);
    set_pose_pt(jl,1,-255,-255,-405,22);
    set_pose_pt(jl,2,-215,-225,-420,14);set_pose_pt(jl,3,-198,-192,-438,12);
    set_pose_pt(jl,4,-184,-162,-455,10);set_pose_pt(jl,5,-172,-136,-468,9);
    set_pose_pt(jl,6,-222,-212,-430,13);set_pose_pt(jl,7,-214,-158,-455,11);
    set_pose_pt(jl,8,-210,-118,-470,10);set_pose_pt(jl,9,-208,-88,-480,9);
    set_pose_pt(jl,10,-206,-60,-488,8);
    set_pose_pt(jl,11,-240,-214,-425,13);set_pose_pt(jl,12,-236,-154,-458,11);
    set_pose_pt(jl,13,-234,-110,-474,10);set_pose_pt(jl,14,-233,-76,-484,9);
    set_pose_pt(jl,15,-232,-46,-492,8);
    set_pose_pt(jl,16,-258,-216,-422,12);set_pose_pt(jl,17,-257,-160,-452,10);
    set_pose_pt(jl,18,-257,-120,-468,9);set_pose_pt(jl,19,-257,-88,-478,9);
    set_pose_pt(jl,20,-257,-60,-486,8);
    set_pose_pt(jl,21,-276,-220,-418,11);set_pose_pt(jl,22,-278,-168,-444,10);
    set_pose_pt(jl,23,-280,-134,-458,9);set_pose_pt(jl,24,-281,-106,-466,8);
    set_pose_pt(jl,25,-282,-82,-472,7);
    store64(vr_hand_pos,-235);store64(vr_hand_pos+8,-165);store64(vr_hand_pos+16,-465);
    store64(vr_hand_gest,VR_GESTURE_OPEN);

    // Index-pinching right hand gripping the Fire staff.
    let jr=vr_hand_joints+VR_HAND_JOINTS*32;
    set_pose_pt(jr,0,235,-215,-500,18);
    set_pose_pt(jr,1,260,-290,-435,22);
    set_pose_pt(jr,2,215,-265,-455,14);set_pose_pt(jr,3,196,-230,-478,12);
    set_pose_pt(jr,4,194,-196,-502,10);set_pose_pt(jr,5,204,-176,-522,9);
    set_pose_pt(jr,6,218,-255,-465,13);set_pose_pt(jr,7,208,-205,-492,11);
    set_pose_pt(jr,8,200,-180,-512,10);set_pose_pt(jr,9,202,-172,-520,9);
    set_pose_pt(jr,10,206,-178,-520,8);
    set_pose_pt(jr,11,236,-255,-460,13);set_pose_pt(jr,12,232,-206,-495,11);
    set_pose_pt(jr,13,220,-188,-518,10);set_pose_pt(jr,14,224,-198,-508,9);
    set_pose_pt(jr,15,232,-215,-495,8);
    set_pose_pt(jr,16,254,-256,-456,12);set_pose_pt(jr,17,252,-210,-488,10);
    set_pose_pt(jr,18,242,-196,-510,9);set_pose_pt(jr,19,246,-208,-500,9);
    set_pose_pt(jr,20,252,-222,-488,8);
    set_pose_pt(jr,21,272,-260,-450,11);set_pose_pt(jr,22,272,-218,-480,10);
    set_pose_pt(jr,23,262,-206,-500,9);set_pose_pt(jr,24,266,-216,-492,8);
    set_pose_pt(jr,25,270,-228,-482,7);
    store64(vr_hand_pos+24,235);store64(vr_hand_pos+32,-215);store64(vr_hand_pos+40,-500);
    store64(vr_hand_basis+72,0);store64(vr_hand_basis+80,140000);store64(vr_hand_basis+88,-990000);
    store64(vr_hand_basis+120,0);store64(vr_hand_basis+128,990000);store64(vr_hand_basis+136,140000);
    store64(vr_hand_gest+32,VR_GESTURE_PINCH_INDEX);store64(vr_hand_gest+40,950);
    capture_frame("target/vr-hands.png");
    let p=self();
    place_loot(game_x(p),game_z(p)-3800,POTION);
    set_pose_pt(jr,2,212,-240,-465,14);set_pose_pt(jr,3,205,-215,-488,12);
    set_pose_pt(jr,4,220,-200,-508,10);set_pose_pt(jr,5,240,-198,-508,9);
    set_pose_pt(jr,6,216,-245,-468,13);set_pose_pt(jr,7,210,-205,-495,11);
    set_pose_pt(jr,8,210,-195,-512,10);set_pose_pt(jr,9,215,-215,-506,9);set_pose_pt(jr,10,220,-232,-490,8);
    set_pose_pt(jr,11,235,-246,-464,13);set_pose_pt(jr,12,234,-204,-498,11);
    set_pose_pt(jr,13,232,-195,-515,10);set_pose_pt(jr,14,234,-216,-508,9);set_pose_pt(jr,15,236,-234,-492,8);
    set_pose_pt(jr,16,253,-248,-460,12);set_pose_pt(jr,17,253,-208,-492,10);
    set_pose_pt(jr,18,251,-200,-510,9);set_pose_pt(jr,19,252,-218,-502,9);set_pose_pt(jr,20,254,-235,-488,8);
    set_pose_pt(jr,21,270,-252,-456,11);set_pose_pt(jr,22,271,-214,-486,10);
    set_pose_pt(jr,23,269,-206,-502,9);set_pose_pt(jr,24,269,-222,-496,8);set_pose_pt(jr,25,270,-236,-482,7);
    store64(vr_hand_gest+32,VR_GESTURE_GRAB);store64(vr_hand_gest+40,0);store64(vr_hand_gest+48,950);
    advance_action(PICK,1,6);
    capture_frame("target/vr-pull.png");
    advance_action(0,1,1);holster_reset();
    set_angles(self(),0,-36000);
    // Reach left hand down toward Left Hip holster (-215, -385, -245).
    set_pose_pt(jl,0,-215,-375,-230,18);
    set_pose_pt(jl,1,-235,-455,-170,22);
    set_pose_pt(jl,2,-195,-425,-185,14);set_pose_pt(jl,3,-178,-392,-203,12);
    set_pose_pt(jl,4,-164,-362,-220,10);set_pose_pt(jl,5,-152,-336,-233,9);
    set_pose_pt(jl,6,-202,-412,-195,13);set_pose_pt(jl,7,-194,-358,-220,11);
    set_pose_pt(jl,8,-190,-318,-235,10);set_pose_pt(jl,9,-188,-288,-245,9);set_pose_pt(jl,10,-186,-260,-253,8);
    set_pose_pt(jl,11,-220,-414,-190,13);set_pose_pt(jl,12,-216,-354,-223,11);
    set_pose_pt(jl,13,-214,-310,-239,10);set_pose_pt(jl,14,-213,-276,-249,9);set_pose_pt(jl,15,-212,-246,-257,8);
    set_pose_pt(jl,16,-238,-416,-187,12);set_pose_pt(jl,17,-237,-360,-217,10);
    set_pose_pt(jl,18,-237,-320,-233,9);set_pose_pt(jl,19,-237,-288,-243,9);set_pose_pt(jl,20,-237,-260,-251,8);
    set_pose_pt(jl,21,-256,-420,-183,11);set_pose_pt(jl,22,-258,-368,-209,10);
    set_pose_pt(jl,23,-260,-334,-223,9);set_pose_pt(jl,24,-261,-306,-231,8);set_pose_pt(jl,25,-262,-282,-237,7);
    store64(vr_hand_pos,-215);store64(vr_hand_pos+8,-375);store64(vr_hand_pos+16,-230);
    holster_hover=HOLSTER_LEFT;
    capture_frame("target/vr-holsters.png");
    holster_reset();holster_hover= -1;
    make_item(bag(self(),9),CROSSBOW);equip(self(),9);
    store64(self()+CHARGE,42);
    set_angles(self(),0,-6000);
    bytes_fill(vr_hand_basis,0,144);
    vr_bow_active=1;vr_crank_angle=330000;
    store64(vr_hand_pos+24,175);store64(vr_hand_pos+32,-210);store64(vr_hand_pos+40,-390);
    store64(vr_hand_pos,15);store64(vr_hand_pos+8,-135);store64(vr_hand_pos+16,-565);
    set_pose_pt(jr,0,175,-210,-390,18);
    set_pose_pt(jr,1,175,-212,-418,22);
    set_pose_pt(jr,2,145,-200,-420,14);set_pose_pt(jr,3,138,-185,-442,12);
    set_pose_pt(jr,4,148,-178,-465,10);set_pose_pt(jr,5,164,-176,-468,9);
    set_pose_pt(jr,6,158,-202,-428,13);set_pose_pt(jr,7,156,-172,-452,11);
    set_pose_pt(jr,8,164,-166,-468,10);set_pose_pt(jr,9,170,-182,-462,9);set_pose_pt(jr,10,174,-196,-448,8);
    set_pose_pt(jr,11,176,-204,-426,13);set_pose_pt(jr,12,176,-172,-454,11);
    set_pose_pt(jr,13,178,-168,-470,10);set_pose_pt(jr,14,180,-184,-462,9);set_pose_pt(jr,15,180,-198,-448,8);
    set_pose_pt(jr,16,194,-206,-422,12);set_pose_pt(jr,17,194,-176,-450,10);
    set_pose_pt(jr,18,195,-172,-466,9);set_pose_pt(jr,19,196,-186,-458,9);set_pose_pt(jr,20,196,-200,-444,8);
    set_pose_pt(jr,21,210,-210,-418,11);set_pose_pt(jr,22,212,-182,-444,10);
    set_pose_pt(jr,23,212,-178,-458,9);set_pose_pt(jr,24,212,-190,-452,8);set_pose_pt(jr,25,212,-202,-438,7);
    set_pose_pt(jl,0,15,-135,-565,18);
    set_pose_pt(jl,1,12,-142,-578,22);
    set_pose_pt(jl,2,34,-128,-562,14);set_pose_pt(jl,3,48,-118,-568,12);
    set_pose_pt(jl,4,54,-116,-584,10);set_pose_pt(jl,5,44,-120,-598,9);
    set_pose_pt(jl,6,28,-122,-568,13);set_pose_pt(jl,7,36,-106,-582,11);
    set_pose_pt(jl,8,42,-108,-600,10);set_pose_pt(jl,9,40,-124,-602,9);set_pose_pt(jl,10,36,-136,-592,8);
    set_pose_pt(jl,11,16,-124,-570,13);set_pose_pt(jl,12,24,-108,-584,11);
    set_pose_pt(jl,13,30,-110,-602,10);set_pose_pt(jl,14,28,-126,-602,9);set_pose_pt(jl,15,24,-138,-592,8);
    set_pose_pt(jl,16,2,-126,-572,12);set_pose_pt(jl,17,10,-112,-584,10);
    set_pose_pt(jl,18,16,-114,-602,9);set_pose_pt(jl,19,14,-128,-602,9);set_pose_pt(jl,20,10,-138,-592,8);
    set_pose_pt(jl,21,-12,-130,-574,11);set_pose_pt(jl,22,-4,-118,-586,10);
    set_pose_pt(jl,23,2,-120,-600,9);set_pose_pt(jl,24,0,-132,-600,8);set_pose_pt(jl,25,-2,-140,-590,7);
    store64(vr_hand_gest,VR_GESTURE_GRAB);store64(vr_hand_gest+8,0);store64(vr_hand_gest+16,950);
    store64(vr_hand_gest+32,VR_GESTURE_GRAB);store64(vr_hand_gest+40,0);store64(vr_hand_gest+48,900);
    capture_frame("target/vr-crossbow.png");
    holster_reset();vr_bow_reset();holster_hover= -1;
    equip(self(),8);set_angles(self(),0,-6000);
    store64(vr_hand_gest,VR_GESTURE_OPEN);store64(vr_hand_gest+8,0);store64(vr_hand_gest+16,150);
    store64(vr_hand_pos,-235);store64(vr_hand_pos+8,-165);store64(vr_hand_pos+16,-465);
    set_pose_pt(jl,0,-235,-165,-465,18);set_pose_pt(jl,1,-255,-255,-405,22);
    set_pose_pt(jl,2,-215,-225,-420,14);set_pose_pt(jl,3,-198,-192,-438,12);
    set_pose_pt(jl,4,-184,-162,-455,10);set_pose_pt(jl,5,-172,-136,-468,9);
    set_pose_pt(jl,6,-222,-212,-430,13);set_pose_pt(jl,7,-214,-158,-455,11);
    set_pose_pt(jl,8,-210,-118,-470,10);set_pose_pt(jl,9,-208,-88,-480,9);set_pose_pt(jl,10,-206,-60,-488,8);
    set_pose_pt(jl,11,-240,-214,-425,13);set_pose_pt(jl,12,-236,-154,-458,11);
    set_pose_pt(jl,13,-234,-110,-474,10);set_pose_pt(jl,14,-233,-76,-484,9);set_pose_pt(jl,15,-232,-46,-492,8);
    set_pose_pt(jl,16,-258,-216,-422,12);set_pose_pt(jl,17,-257,-160,-452,10);
    set_pose_pt(jl,18,-257,-120,-468,9);set_pose_pt(jl,19,-257,-88,-478,9);set_pose_pt(jl,20,-257,-60,-486,8);
    set_pose_pt(jl,21,-276,-220,-418,11);set_pose_pt(jl,22,-278,-168,-444,10);
    set_pose_pt(jl,23,-280,-134,-458,9);set_pose_pt(jl,24,-281,-106,-466,8);set_pose_pt(jl,25,-282,-82,-472,7);
    let si=0;
    while si<4 {
        let sang=(28000-si*22000+360000)%360000;
        let sx=280-si*55;let sy= -140-si*20;let sz= -450-si*12;
        store64(vr_hand_pos+24,sx);store64(vr_hand_pos+32,sy);store64(vr_hand_pos+40,sz);
        store64(vr_hand_basis+72,render__sin(sang));store64(vr_hand_basis+80,140000-si*95000);store64(vr_hand_basis+88,-render__cos(sang));
        store64(vr_hand_basis+120,render__cos(sang));store64(vr_hand_basis+128,450000);store64(vr_hand_basis+136,render__sin(sang));
        vr_sword_poll(self(),0);
        si=si+1;
    }
    set_pose_pt(jr,0,115,-200,-486,18);set_pose_pt(jr,1,135,-245,-445,22);
    set_pose_pt(jr,2,95,-215,-465,14);set_pose_pt(jr,3,85,-190,-482,12);
    set_pose_pt(jr,4,98,-178,-502,10);set_pose_pt(jr,5,112,-176,-502,9);
    set_pose_pt(jr,6,102,-206,-472,13);set_pose_pt(jr,7,96,-172,-496,11);
    set_pose_pt(jr,8,98,-168,-514,10);set_pose_pt(jr,9,106,-186,-506,9);set_pose_pt(jr,10,112,-200,-492,8);
    set_pose_pt(jr,11,120,-208,-468,13);set_pose_pt(jr,12,118,-172,-496,11);
    set_pose_pt(jr,13,118,-168,-516,10);set_pose_pt(jr,14,122,-188,-508,9);set_pose_pt(jr,15,126,-202,-492,8);
    set_pose_pt(jr,16,138,-210,-464,12);set_pose_pt(jr,17,138,-176,-492,10);
    set_pose_pt(jr,18,138,-174,-512,9);set_pose_pt(jr,19,140,-190,-504,9);set_pose_pt(jr,20,142,-204,-488,8);
    set_pose_pt(jr,21,156,-214,-460,11);set_pose_pt(jr,22,156,-182,-486,10);
    set_pose_pt(jr,23,156,-180,-504,9);set_pose_pt(jr,24,156,-194,-498,8);set_pose_pt(jr,25,156,-206,-484,7);
    store64(vr_hand_gest+32,VR_GESTURE_GRAB);store64(vr_hand_gest+40,0);store64(vr_hand_gest+48,920);
    capture_frame("target/vr-sword.png");
    // Drive the same measured stroke through both eyes. The simulated
    // motion must produce a matching loose forearm and capped bracer.
    rules=SURVIVAL;humans=1;local_id=0;restart(235);spawn_in=5000;
    let vp=self();observed=vp;equip(vp,8);set_angles(vp,0,-12000);
    vr_bow_reset();vr_set_hand_mode(1,1);vr_playspace_yaw=0;
    let target=add_mob(0,0,-1480,TROLL);set_angles(target,180000,0);stun(target,80);
    game_vector(vr_hand_basis+72,0,0,-1000000);game_vector(vr_hand_basis+120,1000000,0,0);
    let di=0;
    while di<12 {
        game_vector(vr_hand_pos+24,840-115*di,-400,-425);
        game_input_sample(input,vr_sword_poll(vp,0));step_world();di=di+1;
    }
    let sev=load64(target+SEVERED);
    require((sev&7)==SEVER_RARM && arm_cut(sev,3)>1000 && severed_next==1 &&
        load64(severed_piece(0)+S_PROFILE)==cut_profile(sev,3),"Missing forearm cut");
    // Let the deflected hand fall clear of the wound. Take the stereo
    // reference from below the bracer to see the cap in both eyes.
    advance_action(0,0,21);
    game_place(vp,920,0,-580);store64(vp+32,915);store64(vp+STANCE,1);bounds(vp);
    set_angles(vp,333000,26500);
    let before=checksum();
    capture_frame("target/vr-dismember.png");
    require(before==checksum(),"Stereo rendering advanced the cut");
    // Realistic 27 cm wand held in VR right hand with a fast bolt ahead.
    rules=SURVIVAL;humans=1;local_id=0;restart(235);spawn_in=5000;
    vp=self();observed=vp;equip(vp,6);set_angles(vp,0,-4000);
    vr_bow_reset();vr_set_hand_mode(0,2);vr_set_hand_mode(1,2);vr_playspace_yaw=0;
    store64(vr_hand_pos+24,225);store64(vr_hand_pos+32,-195);store64(vr_hand_pos+40,-460);
    store64(vr_hand_basis+72,0);store64(vr_hand_basis+80,180000);store64(vr_hand_basis+88,-983600);
    store64(vr_hand_basis+120,0);store64(vr_hand_basis+128,983600);store64(vr_hand_basis+136,180000);
    store64(vr_hand_gest+32,VR_GESTURE_PINCH_INDEX);store64(vr_hand_gest+40,950);
    set_pose_pt(jr,0,225,-195,-460,18);set_pose_pt(jr,1,245,-265,-395,22);
    set_pose_pt(jr,2,205,-240,-415,14);set_pose_pt(jr,3,190,-205,-438,12);
    set_pose_pt(jr,4,192,-175,-462,10);set_pose_pt(jr,5,204,-160,-476,9);
    set_pose_pt(jr,6,210,-230,-425,13);set_pose_pt(jr,7,202,-182,-452,11);
    set_pose_pt(jr,8,198,-158,-472,10);set_pose_pt(jr,9,202,-152,-478,9);set_pose_pt(jr,10,208,-160,-476,8);
    set_pose_pt(jr,11,226,-230,-420,13);set_pose_pt(jr,12,222,-184,-452,11);
    set_pose_pt(jr,13,214,-168,-472,10);set_pose_pt(jr,14,218,-178,-464,9);set_pose_pt(jr,15,224,-194,-452,8);
    set_pose_pt(jr,16,244,-232,-416,12);set_pose_pt(jr,17,242,-188,-446,10);
    set_pose_pt(jr,18,234,-176,-466,9);set_pose_pt(jr,19,238,-188,-456,9);set_pose_pt(jr,20,242,-202,-444,8);
    set_pose_pt(jr,21,260,-236,-412,11);set_pose_pt(jr,22,260,-196,-440,10);
    set_pose_pt(jr,23,252,-186,-458,9);set_pose_pt(jr,24,256,-196,-450,8);set_pose_pt(jr,25,260,-208,-440,7);
    vr_sword_poll(vp,0);vr_sword_poll(vp,0);
    game_input_sample(input,FIRE);step_world();
    game_input_sample(input,0);step_world();step_world();
    capture_frame("target/vr-wand.png");
    vr_close();vr_mode=0;first_person=0;vr_clear_hands();holster_reset();vr_bow_reset();gore_reset();start_slot=1;
}
fn run_game() {
    survival_init();mode=PLAY;rules=SANDBOX;restart(235);
    device=require(render_open_headless(width,height,4),"Opening OpenGL 4.5");
    graphics_init();hud_init();
    set_angles(self(),0,-10500);
    advance_action(FIRE,1,15);capture_frame("target/charge.png");
    advance_action(FIRE,1,75);capture_frame("target/full.png");
    advance_action(0,0,22);capture_frame("target/blast.png");
    advance_action(0,0,45);capture_frame("target/crater.png");

    // Keep the fire at the same tick and add cover between it and the
    // camera. Only the rays that hit the foreground stone should stop.
    restart(235);
    let wood=put_cell(0,0,0,WOOD);rebuild();ignite(wood);advance_action(0,0,28);
    timber_view("target/fire-timber.png",0);
    timber_view("target/fire-above.png",1);
    put_cell(0,0,2,ROCK);rebuild();
    timber_view("target/fire-cover.png",0);

    restart(235);set_angles(self(),0,-6000);
    advance_action(FIRE,2,29);capture_frame("target/guard.png");
    advance_action(ALT,0,14);capture_frame("target/sphere.png");
    restart(235);game_place(self(),-12000,0,-5800);bounds(self());
    set_angles(self(),0,-20500);
    advance_action(0,4,1);capture_frame("target/water.png");
    advance_action(FIRE,0,1);advance_action(0,0,25);capture_frame("target/ice.png");
    require(load64(hand(self()))==FROST && load8(site(-12,0,-10))==ICE,"Frozen pool");

    // Both the multisample and quarter-size bloom targets must track resizes.
    width=1023;height=563;present(0);
    width=1280;height=720;capture_frame("target/restored.png");
    start_slot=8;rules=SURVIVAL;restart(235);spawn_in=5000;
    set_angles(self(),0,-12400);
    add_mob(0,0,-1620,TROLL);
    advance_action(0,0,36);capture_frame("target/slam.png");
    advance_action(0,0,81);capture_frame("target/sweep.png");
    restart(235);spawn_in=5000;
    carve_ground(0,0,-3530,90);rebuild();
    // Measure the ring on the slope, with no knockback moving the camera.
    bytes_fill(rubble,0,128*chunk_size);rubble_next=0;
    let m=add_mob(0,0,-1620,TROLL);
    set_angles(self(),0,-12400);
    while actor_windup(seat(m))<36 && tick<90 {step_world();}
    require(actor_windup(seat(m))==36 && game_y(m)<game_y(self()),"Uphill slam");
    capture_frame("target/uphill.png");
    // Two overlapping enemies. The later seat is closer to its impact.
    restart(235);spawn_in=5000;
    let a=add_mob(0,0,-1620,TROLL);let b=add_mob(0,0,-1620,TROLL);
    stun(a,16);advance_action(0,0,36);present(0);
    require(label_priority(self(),b,seat(b))<label_priority(self(),a,seat(a)) && shown_bars==1,
        "Crowded attack labels overlap or hide the imminent blow");
    restart(235);spawn_in=5000;
    portrait("target/ready.png",1000);
    advance_action(FIRE,8,6);portrait("target/cut.png",600);
    advance_action(FIRE,0,1);capture_frame("target/slash.png");
    advance_action(FIRE,0,16);portrait("target/low.png",1000);
    advance_action(FIRE,0,7);portrait("target/rise.png",650);
    restart(235);spawn_in=5000;
    advance_action(THIRD,8,14);portrait("target/overhead.png",1000);
    restart(235);spawn_in=5000;make_item(bag(self(),8),METHUSELAH);
    advance_action(FIRE,8,21);portrait("target/greatsword.png",1000);
    wand_frames();shield_frames();vr_hand_frames();bracer_frames();mouse_checks();
    hud_close();graphics_close();render_close(device);gui_quit();
    return 0;
}
