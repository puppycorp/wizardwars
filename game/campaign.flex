import "survival.flex";

// The three encounters use one persistent arena. At the second stage two
// ice locks bar the route to the northern gate. The Regent fights with a
// wizard loadout and can be stunned, disarmed or interrupted like a player.
global chapter=0;
global regent=0;
fn campaign_start() {
    chapter=1;regent=0;quota=5+humans;spawn_in=55;
    let i= -3;
    while i<=3 {
        put_cell(i,0,-4,ROCK);
        put_cell(i,1,-4,ICE);
        if game_abs(i)==2 {put_cell(i,2,-4,ICE);}
        i=i+1;
    }
    rebuild();
}
fn gate_locked(side) {return load8(site(side*2,1,-4))==ICE;}
fn gate_open() {return !gate_locked(-1) && !gate_locked(1);}
fn campaign_wave() {
    if spawned<quota {
        spawn_in=as_max(0,spawn_in-1);
        if !spawn_in {
            let x=(spawned%4*2-3)*1000;
            let kind=TROLL;if spawned%2==0 {kind=SPIDER;}
            if add_mob(x,0,-1500,kind) {spawn_in=67;}
        }
    }
}
fn campaign_rules() {
    if chapter==1 {
        campaign_wave();
        if spawned>=quota && !alive {
            chapter=2;revive_team();sounds=sounds|16;
            burst(0,2400,-4000,0x71eaff);
        }
    }else if chapter==2 && gate_open() {
        let i=0;
        while i<humans {
            let p=actor(i);
            if living(p) && dist2(game_x(p),game_z(p)+14500)<3200*3200 {
                chapter=3;revive_team();sounds=sounds|16;
                regent=init_fighter(humans,WIZARD,2,2,0,0,-31200,180000);
                store64(regent+BOSS,1);actor_prepare_bot(seat(regent),75,4);
                set_health(regent,125+humans*110);store64(regent+MAX_HP,health(regent));
                burst(0,1400,-31200,0xff653e);return 1;
            }
            i=i+1;
        }
    }else if chapter==3 && !living(regent) {result=1;}
}
