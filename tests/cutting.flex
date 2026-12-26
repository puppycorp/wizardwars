// Feed tracked poses through the same gesture, input and strike path as
// the game. A negative age holds the walking pose for controlled comparisons.
// Nonnegative ages let the enemy move through its real attack.
fn cut_subject(kind,age) {
    vr_clear_hands();setup(SURVIVAL,0);spawn_in=5000;
    observed=self();equip(observed,8);
    let q=add_mob(0,0,-1480,kind);
    set_health(q,240);set_angles(q,180000,0);
    if age<0 {stun(q,80);}
    while age>0 {actor_heavy_attack(seat(q),0);age=age-1;}
    vr_alloc_hands();vr_set_hand_mode(1,1);
    return q;
}
fn sword_sample(x,y,z,ex,ey) {
    game_vector(vr_hand_pos+24,x,y-eye(self()),z);
    game_vector(vr_hand_basis+72,0,0,-1000000);
    game_vector(vr_hand_basis+120,ex,ey,0);
    let keys=vr_sword_poll(self(),0);
    game_input_sample(input,keys);step_world();
}
fn pass_sword(start,step,height,edge,n) {
    let i=0;
    while i<n {
        sword_sample(start+i*step,height,-425,edge*1000000,(!edge)*1000000);
        i=i+1;
    }
}
fn sword_comparison() {
    let q=cut_subject(TROLL,-1);
    pass_sword(840,-115,1200,1,13);
    let sev=load64(q+SEVERED);let u=arm_cut(sev,3);let s=severed_piece(0);
    check((sev&7)==SEVER_RARM && u>1300 && u<1600 && arm_cut(sev,2)==2000,
        "an edge-first pass through the right forearm takes only the distal section");
    check(health(q)==177 && severed_next==1 && load64(s+S_PROFILE)==cut_profile(sev,3) &&
        (sounds&8388608),"one hit credit and a matching fragment and cue");
    check(load64(s+72)>0 && game_x(s)>400,"the inward stroke deflects the hand off the torso");
    let r=prepare_hit_rig(q);let i=0;let seen=0;
    while i<load64(r) {
        let link=r+8+i*hit_link_bytes;
        if load64(link+HIT_PART)==(3|HIT_DISTAL) {
            seen=1;check(game_abs(game_y(link+24)-1200)<45,"remaining forearm stops at the actual cut");
        }
        i=i+1;
    }
    check(seen,"a forearm cut preserves the elbow");
    // Swing through the empty space where the wrist used to be.
    sword_sample(-540,1200,-425,1000000,0);steps(18);
    vr_bow_reset();pass_sword(900,-115,1160,1,5);
    check(!actor_hits_a(0) && health(q)==177 && severed_next==1,"no ghost collider 4 cm below the cut");
    sword_sample(440,1160,-425,1000000,0);steps(18);
    vr_bow_reset();pass_sword(-840,130,2050,-1,13);
    sev=load64(q+SEVERED);
    check((sev&7)==6 && arm_cut(sev,2)>1000 && arm_cut(sev,2)<2000 && arm_cut(sev,3)==u && severed_next==2,
        "backhand can sever the opposite raised arm while preserving the original profile");
    check(living(q) && health(q)==79,"the return strike also counts once");
    vr_clear_hands();game_input_sample(input,0);steps(90);
    check(!stunned(q) && game_grounded(q) && !actor_windup(seat(q)) && health(self())==100,
        "an orc with neither hand cannot start its slam after recovering");
    q=cut_subject(TROLL,-1);pass_sword(-840,130,1550,-1,13);
    sev=load64(q+SEVERED);
    check((sev&7)==SEVER_LARM && arm_cut(sev,2)<1000 && arm_cut(sev,3)==2000,
        "an upper-arm pass leaves a shorter section and an intact opposite side");
    q=cut_subject(TROLL,-1);pass_sword(840,-115,1200,0,13);
    check(health(q)==230 && !load64(q+SEVERED) && !drop_next && !active_mark(q),"same pass with the flat is blunt");
    q=cut_subject(TROLL,-1);pass_sword(840,-115,1200,-1,13);
    check(health(q)==230 && !load64(q+SEVERED) && !drop_next && !active_mark(q),"spine-first pass cannot sever");
    q=cut_subject(TROLL,-1);pass_sword(650,-54,1200,1,13);
    check(health(q)==197 && !load64(q+SEVERED),"a slow edge drag wounds without cutting through");
    let m=active_mark(q);
    check(m && load64(m+16)==14 && game_y(m+24)==1200 && game_abs(game_y(m+48))==1000000,
        "the mark retains the point and plane of the slow cut on the right bracer");
    check((sounds&16777216) && !(sounds&8388608) && drop_next==6,
        "a shallow scrape on the metal throws sparks without drawing blood");
    let id=seat(q);set_health(q,0);q=init_fighter(id,TROLL,2,0,0,0,-1480,180000);
    check(!active_mark(q),"a new occupant never inherits a blade mark");
    q=cut_subject(TROLL,-1);pass_sword(400,-115,1200,1,13);
    check(health(q)==197 && !load64(q+SEVERED),"starting inside the forearm cannot establish entry");
    q=cut_subject(TROLL,-1);pass_sword(840,-115,2400,1,13);
    check(health(q)==240 && !actor_hits_a(0),"same path above the shoulder misses");
    q=cut_subject(TROLL,-1);pass_sword(840,-115,1200,1,1);
    check(!actor_frame(0) && !actor_hits_a(0) && !tracked_speed(self()) && health(q)==240,
        "first tracked sample never draws a line from the origin");
    pass_sword(840,0,1200,1,10);
    check(health(q)==240 && !actor_hits_a(0),"stationary sword cannot damage");
    q=cut_subject(TROLL,-1);actor_protect(seat(q),30);pass_sword(840,-115,1200,1,13);
    check(health(q)==240 && !load64(q+SEVERED) && !severed_next && !drop_next && !active_mark(q),
        "immunity rejects wounds, severing and cosmetic fragments");
    q=cut_subject(TROLL,-1);
    put_cell(0,0,-1,ROCK);put_cell(0,1,-1,ROCK);rebuild();pass_sword(840,-115,1200,1,7);
    check(health(q)==240 && !load64(q+SEVERED) && actor_recoil(0),"cover stops the bevel before the bone");
}
fn repeated_cuts() {
    let height=1300;
    while height<=1550 {
        let q=cut_subject(TROLL,-1);
        pass_sword(840,-115,1200,1,13);
        let first=cut_profile(load64(q+SEVERED),3);
        vr_clear_hands();game_input_sample(input,0);steps(18);stun(q,80);
        vr_set_hand_mode(1,1);pass_sword(900,-115,height,1,13);
        let sev=load64(q+SEVERED);let second=cut_profile(sev,3);
        let s=severed_piece(1);let ends=load64(s+S_PROFILE);
        check(health(q)==114 && (sev&7)==SEVER_RARM && severed_next==2 &&
            load64(severed_piece(0)+S_PROFILE)==first && (ends>>23)==first && (ends&8388607)==second,
            "a second cut leaves the old hand intact and detaches only the intervening section");
        check((second&2047)<(first&2047) && ((second&2047)>1000)==(height==1300),
            "a subsequent cut keeps its original location along either bone");
        let axis=s+S_AXIS;
        if height==1300 {
            check(dist2(game_x(axis),game_z(axis))+game_y(axis)*game_y(axis)<80*80,
                "a short severed section has a matching physical pivot");
        }
        height=height+250;
    }
}
fn interrupted_cuts() {
    let test=0;
    while test<6 {
        let q=cut_subject(TROLL,-1);
        pass_sword(840,-115,1200,1,6);
        let track=cut_track(0,seat(q));
        check(load64(track)==3 && load64(track+C_STATION) && health(q)==240 && !load64(q+SEVERED),
            "reaching the bone alone is not a completed cut");
        let entry=game_x(track+C_ENTRY);let centre=game_x(track+C_POINT);
        if test==0 {sword_sample(265,1200,-425,1000000,0);}
        if test==1 {sword_sample(380,1200,-425,1000000,0);}
        if test==2 {tap(BLOCK,0);}
        if test==3 {tap(0,1);}
        if test==4 {vr_set_hand_mode(1,0);vr_sword_poll(self(),0);}
        if test==5 {
            let old=actor_address(seat(q));let id=seat(q);
            set_health(q,0);q=init_fighter(id,TROLL,2,0,0,0,-1480,180000);
            check(old!=actor_address(id),"reused seat has a new lifetime");
            sword_sample(150,1200,-425,1000000,0);
        }
        check(!load64(track) && !load64(q+SEVERED) && !severed_next,
            "stopping, reversing, guarding, switching, losing tracking or respawning breaks the stroke");
        if test==5 {check(health(q)==100,"a reserved cut cannot hurt a new occupant");}
        else {
            check(health(q)==197,"an interrupted edge contact settles as a single wound");
            let m=active_mark(q);
            check(m && load64(m+16)==14 && entry>centre+105 && game_abs(game_x(m+24)+entry)<3,
                "an interrupted cut scores the entry surface, even after reaching the bone");
            if !test {
                let d=drop_slot(0);
                check((sounds&16777216) && load64(d+D_LIFE)>0 && game_x(d)>entry &&
                    (load64(d+D_COLOR)>>24)==3,"bracer sparks kick back from the entry side");
                steps(10);
                check(!load64(d+D_LIFE),"the hot metal cools without leaving a stain");
            }
        }
        test=test+1;
    }
}
fn aimed_cuts() {
    let q=cut_subject(TROLL,-1);set_angles(q,0,0);
    pass_sword(840,-115,1200,1,13);
    check((load64(q+SEVERED)&7)==SEVER_LARM,"turning the orc around swaps the exposed arm");
    q=cut_subject(TROLL,25);pass_sword(840,-130,2200,1,13);
    check((load64(q+SEVERED)&7)==SEVER_RARM && arm_cut(load64(q+SEVERED),3)>1000,
        "a raised animated forearm can be cut above the standing box");
    check(load64(severed_piece(0)+72)<0 && game_x(severed_piece(0))<0,
        "an unobstructed fragment follows the strike across the body");
    let reaction=load64(q+CUT_RECOVERY);
    check(reaction && !actor_windup(seat(q)) && orc_dance_frame(q)>=walk_frames &&
        orc_dance_frame(q)<(reaction&1023),"an interrupted slam lowers the raised arm from its actual pose");
    steps(25);
    check(!load64(q+CUT_RECOVERY),"stagger recovery ends with the stun");
    q=cut_subject(TROLL,25);pass_sword(840,-130,1200,1,13);
    check(!load64(q+SEVERED) && health(q)==197,"swinging through the old arm position only wounds the torso");
    q=cut_subject(ZOMBIE,-1);pass_sword(-840,125,1150,-1,13);
    check((load64(q+SEVERED)&7)==SEVER_LARM && arm_cut(load64(q+SEVERED),2)>1000,
        "zombie forearm follows its scaled skeleton");
    q=cut_subject(TROLL,-1);pass_sword(840,-115,2010,1,13);
    check(health(q)==197 && !load64(q+SEVERED),"a horizontal face hit stays above the neck");
    q=cut_subject(TROLL,-1);set_health(q,40);
    let i=0;while i<11 {sword_sample(0,2450-i*140,-425,0,1000000);i=i+1;}
    check(!living(q) && !load64(q+SEVERED) && !severed_next && corpse_next==1,
        "a lethal overhead skull hit cannot automatically remove the head");
    q=cut_subject(TROLL,0);pass_sword(840,-155,1820,1,13);
    let sev=load64(q+SEVERED);
    check(!living(q) && (sev&7)==SEVER_HEAD && cut_profile(sev,1)>0 && load64(self()+KILLS)==1,
        "a level follow-through catches the exposed neck during a windup");
    check(severed_next==1 && (load64(severed_piece(0)+64)&255)==1 && corpse_next==1 &&
        load64(corpse_slot(0)+40)==sev,"the falling head and corpse share the measured cut");
    q=cut_subject(TROLL,-1);vr_clear_hands();make_item(bag(self(),8),SPEAR);
    tap(FIRE,8);steps(24);
    check(health(q)==188 && !load64(q+SEVERED) && !active_mark(q),"spear thrust damages without severing");
    q=cut_subject(TROLL,-1);vr_clear_hands();set_angles(self(),0,10000);
    tap(FIRE,8);steps(9);
    check((load64(q+SEVERED)&7)==SEVER_RARM && health(q)==177,"aimed desktop diagonal crosses the right arm");
    q=cut_subject(TROLL,-1);vr_clear_hands();set_angles(self(),0,0);
    tap(THIRD,8);steps(24);
    check(health(q)==158 && !load64(q+SEVERED),"desktop overhead through the middle does ordinary heavy damage");
}
fn leg_checks() {
    let q=cut_subject(SPIDER,-1);pass_sword(1250,-120,210,1,13);
    let sev=load64(q+SEVERED);let u=leg_station(sev,8);
    check((sev&2047)==128 && u>1500 && u<2000 && severed_next==1 &&
        (load64(severed_piece(0)+S_PROFILE)&2047)==u,"a low stroke takes just one spider foot");
    q=cut_subject(SPIDER,-1);pass_sword(1250,-120,510,1,13);
    sev=load64(q+SEVERED);
    check((sev&2047)==128 && leg_station(sev,8)<u && leg_station(sev,9)==2000,
        "a higher cut leaves a shorter stump and seven complete legs");
}
// The same physical speed produces different frame-to-frame distances on
// each display. Interpolate the frames back onto the simulation clock.
fn cadence_trial(hz,rate) {
    let q=cut_subject(TROLL,-1);
    let frame_no=0;let previous=0;
    while frame_no<=hz/5 {
        let now=frame_no*60000000/hz;
        let count=now/1000000-previous/1000000;
        game_vector(vr_hand_pos+24,840-frame_no*60*rate/hz,1200-eye(self()),-425);
        game_vector(vr_hand_basis+72,0,0,-1000000);
        game_vector(vr_hand_basis+120,1000000,0,0);
        let span=vr_blade_frame(count,now%1000000);
        while count>0 {vr_blade_step(span,count);count=count-1;}
        previous=now;frame_no=frame_no+1;
    }
    return q;
}
fn cadence_checks() {
    let q=cadence_trial(60,120);let sev=load64(q+SEVERED);
    check((sev&7)==SEVER_RARM,"60 Hz tracked stroke reaches the forearm");
    let hz=30;
    while hz<=150 {
        q=cadence_trial(hz,120);
        check(health(q)==177 && load64(q+SEVERED)==sev,"render cadence does not change the cut");
        q=cadence_trial(hz,48);
        check(health(q)==240 && !load64(q+SEVERED),"a slow hand cannot gain speed on a dropped frame");
        hz=hz+30;
    }
}
// Keep speed and the point on the forearm fixed. Turn the whole stroke
// about that point so the blade's plane changes with the direction.
fn angled_stroke(angle) {
    let q=cut_subject(TROLL,-1);let i=0;
    let c=render__cos(angle);let s=render__sin(angle);
    while i<13 {
        let d=(5-i)*115;
        sword_sample(338+c*d/1000000,1200+s*d/1000000,-425,c,s);
        i=i+1;
    }
    return q;
}
fn angle_checks() {
    let q=angled_stroke(-25000);let rising=cut_profile(load64(q+SEVERED),3);
    check((load64(q+SEVERED)&7)==SEVER_RARM && (rising&2047)>1000 && ((rising>>11)&32),
        "a rising cut records its tilted section in the forearm");
    q=angled_stroke(25000);let falling=cut_profile(load64(q+SEVERED),3);
    check((load64(q+SEVERED)&7)==SEVER_RARM && (falling&2047)>1000 && !((falling>>11)&32) &&
        (rising>>11)!=(falling>>11),"opposite oblique cuts retain different section angles");
    q=angled_stroke(-80000);
    check(health(q)==197 && !load64(q+SEVERED) && !severed_next,
        "an edge-first stroke along the arm wounds without dividing it");
    q=cut_subject(TROLL,-1);
    pass_sword(840,-115,1200,1,2);
    // The target moves onto the edge between ticks. Resolving both
    // endpoints against its final location would start inside the arm.
    store64(q,game_x(q)+270);bounds(q);
    sword_sample(610,1200,-425,1000000,0);
    let track=cut_track(0,seat(q));
    check(load64(track)==3 && load64(track+C_STATION) && load64(track+C_TRAVEL)>115 && health(q)==240,
        "relative motion records the entry and bone crossing in one tick");
    pass_sword(495,-115,1200,1,3);
    check(health(q)==177 && (load64(q+SEVERED)&7)==SEVER_RARM && !load64(track),
        "a cut into a moving forearm still needs follow-through");
}
fn timed_stroke(x,count,phase) {
    game_vector(vr_hand_pos+24,x,1200-eye(self()),-425);
    game_vector(vr_hand_basis+72,0,0,-1000000);game_vector(vr_hand_basis+120,1000000,0,0);
    let span=vr_blade_frame(count,phase);
    while count>0 {
        if span {vr_blade_step(span,count);}else {step_world();}
        count=count-1;
    }
}
fn tracking_checks() {
    let q=cut_subject(TROLL,-1);
    timed_stroke(840,0,0);let i=1;
    while i<=5 {timed_stroke(840-i*115,1,0);i=i+1;}
    let c=cut_track(0,seat(q));let travel=load64(c+C_TRAVEL);
    check(load64(c)==3 && load64(c+C_STATION),"tracked edge reaches bone");
    timed_stroke(265,0,0);
    check(load64(c)==3 && load64(c+C_TRAVEL)==travel && health(q)==240,
        "a second poll at the same timestamp neither adds travel nor interrupts a stroke");
    timed_stroke(150,1,0);
    check(health(q)==177 && (load64(q+SEVERED)&7)==SEVER_RARM,"follow-through survives duplicate polls");
    q=cut_subject(TROLL,-1);
    timed_stroke(840,0,0);timed_stroke(725,1,0);
    vr_set_hand_mode(1,0);vr_blade_frame(0,200000);vr_set_hand_mode(1,1);
    timed_stroke(-540,1,0);
    check(!tracked_speed(self()) && !actor_frame(0) && health(q)==240 && !severed_next,
        "a tracking gap cannot join opposite sides of a target");
    q=cut_subject(TROLL,-1);timed_stroke(840,0,0);timed_stroke(-540,8,0);
    check(!tracked_speed(self()) && health(q)==240 && !severed_next,
        "a capped backlog cannot turn lost time into a swing");
    q=cut_subject(TROLL,-1);
    timed_stroke(840,1,0);equip(self(),1);equip(self(),8);timed_stroke(480,1,0);
    check(!tracked_speed(self()) && !actor_frame(0) && health(q)==240,
        "swapping away and back between polls clears old wrist velocity");
    vr_playspace_yaw=90000;timed_stroke(120,1,0);
    check(!tracked_speed(self()) && !actor_frame(0) && health(q)==240,
        "a playspace snap cannot drag the edge through an enemy");
    vr_playspace_yaw=0;
    q=cut_subject(TROLL,-1);timed_stroke(360,0,0);
    game_input_sample(input,1);timed_stroke(360,1,0);
    let b=tracked_blade(self());let h=hand_state(0)+T_HISTORY;
    check(game_z(self())<0 && game_z(b)==game_z(self())-425 && game_z(h)==game_z(b+B_MID) &&
        !tracked_speed(self()) && !actor_frame(0) && health(q)==240,
        "walking moves the grip and trail with the eyes without starting a stroke");
    game_input_sample(input,0);
    check(!track_sword(q,vr_hand_pos+24,vr_hand_basis+72,1,0) && !vr_blade_direct(q),
        "only a player seat can own a tracked sword");
    q=cut_subject(TROLL,-1);timed_stroke(840,0,0);timed_stroke(725,1,0);
    game_vector(vr_hand_basis+120,0,0,-1000000);
    check(!vr_blade_frame(2,0) && !vr_blade_direct(self()),"a collapsed basis interrupts sampling before interpolation");
    timed_stroke(265,1,0);
    check(!tracked_speed(self()) && !actor_frame(0) && health(q)==240,"a recovered orientation starts at rest");
}
// Simulate the SDK's decoded right controller and hand buffers. Some
// runtimes expose both, then briefly lose the palm while still seeing
// fingers. Exercise the same input poll as the headset loop.
fn xr_source_checks() {
    let q=cut_subject(TROLL,-1);holster_reset();
    let session=alloc(280+416+1952);let actions=session+280;let hands=actions+416;
    store64(session+8,VR_OPENXR);store64(session+48,1);
    store64(session+240,actions);store64(session+264,hands);
    let ctrl=actions+128+144;let palm=hands+32+960;
    store64(ctrl,1);game_vector(ctrl+8,725,-400,-425);
    render_quat_basis(ctrl+32,0,0,-707107,707107);
    store64(palm,1);store64(palm+8,VR_GESTURE_PINCH_MIDDLE);
    game_vector(palm+104,265,-400,-425);store64(palm+128+24,18);
    bytes_copy(palm+32,ctrl+32,72);
    vr_session=session;vr_poll_input();vr_blade_frame(1,0);
    check(vr_hand_mode_r==1 && !choice && game_x(vr_hand_pos+24)==725 &&
        game_x(tracked_blade(self())+B_EDGE)>999990,"the controller owns both pose and roll when both sources are active");
    store64(ctrl,0);store64(palm+8,0);vr_poll_input();
    check(vr_hand_mode_r==2 && !vr_blade_frame(1,0) && !tracked_speed(self()) && !actor_frame(0) &&
        game_x(tracked_blade(self()))==265,"switching to a palm cannot complete a controller swing");
    store64(palm+128+24,0);vr_poll_input();vr_blade_frame(0,0);
    check(!vr_hand_mode_r && !vr_blade_direct(self()),"fingertips alone cannot keep a sword active");
    store64(palm+128+24,18);vr_poll_input();vr_blade_frame(1,0);
    store64(session+48,0);vr_poll_input();
    check(!vr_hand_mode_r && !vr_blade_direct(self()) && health(q)==240,"a suspended headset releases stale samples");
    vr_session=0;syscall(11,session,280+416+1952,0,0,0,0);
}
fn cut_physics_checks() {
    let q=cut_subject(TROLL,-1);
    pass_sword(840,-115,1550,1,13);
    let s=severed_piece(0);let rise=game_y(s)+load64(s+32)/2;
    check(severed_next==1 && rise>650 && !game_grounded(s),"the loose arm starts above the paving");
    vr_clear_hands();game_input_sample(input,0);steps(70);
    check(game_grounded(s) && !load64(s+40) && !load64(s+S_SPIN) && game_y(s)==ground_y(game_x(s),game_z(s)) &&
        load64(s+32)<=load64(s+24)*2+6,"a rotating arm settles lengthwise on the floor");
    equip(self(),5);
    move_to(self(),game_x(s),0,game_z(s)+3200,0,angle_toward(game_y(s)+load64(s+32)/2-eye(self()),3200));
    check(find_grab(self())==loose_first && load64(s+96)==1,
        "Gravity can recover a severed monster arm from the floor");
    release_grab(self());
    q=cut_subject(TROLL,0);pass_sword(840,-155,1820,1,13);
    let r=corpse_rig(0);let c=corpse_slot(0);
    let start=game_y(game_ragdoll_chest(r));
    check(corpse_next==1 && game_ragdoll_age(r)>0 && start>800,"a fatal cut releases the posed skeleton");
    let id=seat(q);let live=init_fighter(id,TROLL,2,0,4500,0,-6000,180000);
    stun(live,100);vr_clear_hands();game_input_sample(input,0);steps(62);
    check(game_y(game_ragdoll_chest(r))<start/2 && game_grounded(game_ragdoll_character(r)) &&
        game_abs(game_x(r))<1800 && !load64(live+SEVERED) && (load64(c+40)&7)==SEVER_HEAD,
        "the old body collapses independently of a new fighter in its seat");
    steps(38);
    check(game_ragdoll_age(r)==90 &&
        mix_record(0,r,game_ragdoll_pose_bytes())==mix_record(0,game_ragdoll_previous(r),game_ragdoll_pose_bytes()),
        "sleeping bodies have identical poses at every interpolation phase");
    // A droplet falls onto a raised block. Its stain belongs to that
    // surface and must disappear when the block is removed.
    gore_reset();put_cell(2,0,0,WOOD);rebuild();
    let rng=random_state;
    blood_spray(2000,1110,0,TROLL,0,-130,0,1);
    let d=drop_slot(0);let i=0;
    while i<25 {blood_tick();i=i+1;}
    check(load64(d+D_SIZE)<0 && game_y(d)==1005 && load64(d+D_LIFE)>0 && random_state==rng,
        "ballistic drops leave a stain on cover without consuming gameplay randomness");
    store8(site(2,0,0)+1,0);rebuild();blood_tick();
    check(!load64(d+D_LIFE),"a stain disappears with its supporting block");
    blood_spray(2000,230,0,TROLL,0,-130,0,1);d=drop_slot(1);i=0;
    while i<30 {blood_tick();i=i+1;}
    check(load64(d+D_SIZE)<0 && game_y(d)==5 && load64(d+D_LIFE)>0,"droplets land on the paving below");
    while i<300 {blood_tick();i=i+1;}
    check(!load64(d+D_LIFE),"stains expire from the fixed pool");
}
fn cutting_checks() {
    sword_comparison();repeated_cuts();interrupted_cuts();aimed_cuts();angle_checks();
    cadence_checks();tracking_checks();xr_source_checks();cut_physics_checks();leg_checks();
    first_person=1;camera_update();
    check(effects()>0 && game_scene_ok(scene),"cut spider and its loose foot fit in the scene");
    vr_clear_hands();first_person=0;observed=0;
}
