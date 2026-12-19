global checks=0;
fn check(condition,label) {
    checks=checks+1;
    if !condition {
        say("Failed at tick ");write_number(tick);say(" on seed ");write_number(seed);say(" - ");say(label);say("\n");
        syscall(231,1,0,0,0,0,0);
    }
}
fn steps(count) {while count>0 {step_world();count=count-1;}}
fn run_action(keys,n,ticks) {
    game_input_sample(input,keys);choice=n;steps(ticks);
}
fn tap(keys,n) {
    game_input_sample(input,keys);game_input_sample(input,0);choice=n;step_world();
}
fn setup(id,class) {
    rules=id;build=class;humans=1;local_id=0;mode=PLAY;
    restart(235);
}
fn versus(class) {
    rules=DUEL;humans=2;local_id=0;build=class;party_builds=class|(1<<2);mode=PLAY;restart(235);
}
fn move_to(p,x,y,z,yaw,pitch) {
    game_place(p,x,y,z);game_walk(p,solids,0,0,0,6);bounds(p);set_angles(p,yaw,pitch);
}
