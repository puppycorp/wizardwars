import "../game/app.flex";

// Capture real simulation poses, projectile lights and terrain after input.
fn advance_action(held,slot,steps) {
    game_input_sample(input,held);choice=slot;
    while steps>0 {step_world();steps=steps-1;}
}
fn capture_frame(path) {capture=path;screenshot();}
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
    advance_action(FIRE,6,1);advance_action(0,0,3);
    launch_frame(q,"target/wand-bolt.png");
    advance_action(0,0,16);require(tumbling(q) && game_y(q)>1000,"Missing launch");
    launch_frame(q,"target/wand-flight.png");
    advance_action(0,0,18);require(tumbling(q) && game_grounded(q),"Missing landing");
    launch_frame(q,"target/wand-down.png");
    advance_action(0,0,16);require(!tumbling(q),"Missing recovery");
    launch_frame(q,"target/wand-up.png");
    rules=SURVIVAL;humans=1;restart(235);spawn_in=5000;
    let ogre=add_mob(0,0,-1600,TROLL);
    advance_action(0,6,24);advance_action(FIRE,6,1);advance_action(0,0,15);
    require(tumbling(ogre) && !actor_windup(seat(ogre)),"Wand failed to interrupt the slam");
    launch_frame(ogre,"target/wand-orc.png");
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
    wand_frames();shield_frames();
    hud_close();graphics_close();render_close(device);gui_quit();
    return 0;
}
