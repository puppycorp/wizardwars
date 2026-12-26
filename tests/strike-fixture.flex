// Drive a real swing through the same replicated pose codec as VR and mouse.
fn blade_pass(height,side,edge,count) {
    let i=0;
    while i<count {
        game_vector(hand_pose,side*(840-i*130),height-eye(self()),-425);
        game_vector(hand_pose+24,0,0,-1000000);
        game_vector(hand_pose+72,edge*1000000,(!edge)*1000000,0);
        require(encode_hand(hand_command(0),hand_pose,hand_pose+24,1,0,!tick),"Encode cutting arc");
        step_pair();i=i+1;
    }
}

// A complete exchange using only accepted controls. The injured player
// backs up, sights their own forearm, lifts it and throws it at seat 1.
fn return_turn() {
    let a=0;let b=0;let press=0;let pitch=0;let slot=0;let blade=0;
    store64(hand_command(1),0);
    if tick<46 {a=1|SPRINT;b=a;}
    if tick==40 {blade=8;}
    if tick>=60 && tick<73 {
        game_vector(hand_pose,840-(tick-60)*130,1000-eye(actor(1)),-425);
        game_vector(hand_pose+24,0,0,-1000000);game_vector(hand_pose+72,1000000,0,0);
        require(encode_hand(hand_command(1),hand_pose,hand_pose+24,1,180000,tick==60),"Sword hand");
    }
    if tick>=78 && tick<103 {b=2|SPRINT;}
    if tick>=81 && tick<94 {a=2|SPRINT;}
    if tick==94 {slot=5;pitch= -25000;}
    if tick>=100 && tick<=146 {a=FIRE;}
    if tick==100 {press=FIRE;}
    if tick>=105 && tick<125 {pitch=1300;}
    if tick==146 {press=ALT;}
    write_command(command(0),a,press,0,pitch,slot);
    write_command(command(1),b,0,0,0,blade);
    step_pair();
}
