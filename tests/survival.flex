import "../game/app.flex";
import "actors.flex";
import "fixtures.flex";
import "dungeon.flex";
import "ctf.flex";
import "ministry.flex";
import "fire.flex";

fn arena_checks() {
    setup(SURVIVAL,0);
    let n=1;
    while n<=20 {
        restart(n);
        check(piece_count>=300 && piece_count<=2048,"obstacle budget");
        check(load64(solids)==piece_count-50+5,"solid count without pools");
        let i=0;
        while i<piece_count {
            let c=piece(i);let x=cx(c)/1000;let z=cz(c)/1000;
            check(load8(c)==load8(site(-x,cy(c)/1000,-z)),"rotational symmetry");
            check(load8(c+3)>0,"initial support");
            check(game_abs(x)>3 || game_abs(z)>3,"safe player spawn");
            i=i+1;
        }
        i=0;
        while i<loot_max {
            let q=pickup(i);
            if load64(q) {check(!load8(occupied+world_cell(load64(q+48),load64(q+56))),"accessible pickups");}
            i=i+1;
        }
        let initial=checksum();
        restart(n);check(initial==checksum(),"repeatable layout");
        navigate(0,0);
        i=0;
        while i<10201 {
            check(load8(occupied+i) || load64(route+i*8),"reachable arena");
            i=i+1;
        }
        n=n+1;
    }
}
fn movement_checks() {
    setup(SURVIVAL,0);let p=self();
    run_action(1,0,5);
    check(game_z(p)== -525 && !game_x(p),"walk forward");
    mouse_x=90000;run_action(1|SPRINT,0,5);
    check(game_x(p)==890 && game_z(p)== -525,"sprint relative to yaw");
    tap(JUMP,0);steps(11);check(game_y(p)>1000,"short jump tap");
    steps(40);check(game_grounded(p) && !game_y(p),"land");
    move_to(p,49000,0,0,90000,0);run_action(1|SPRINT,0,8);
    check(game_x(p)==49180,"perimeter sweep");
    restart(44);
    check(!game_input_held(input) && !game_input_pressed(input),"restart clears input");
    run_action(CROUCH,0,2);check(load64(p+32)==1220,"crouch height");
    tap(PRONE,0);check(load64(p+32)==660,"prone height");
    tap(PRONE,0);check(load64(p+32)==1800,"stand again");
    run_action(DASH,0,1);check(mana(p)==8800 && game_z(p)< -330,"directional dash");
    setup(SURVIVAL,1);
    set_angles(p,0,18000);run_action(FIRE,4,27);
    check(game_y(p)>2200 && game_z(p)< -4300 && mana(p)<9000,"flight costs mana");
    run_action(ALT,0,29);check(game_grounded(p),"flight descends");
    run_action(FIRE,5,20);let mp=mana(p);
    check(load64(p+HIDDEN),"veil hides player");
    run_action(FIRE|1|SPRINT,0,10);
    check(mana(p)<mp-300,"motion scales invisibility cost");
    run_action(0,0,1);check(!load64(p+HIDDEN),"veil ends on release");
}
fn combat_checks() {
    versus(0);let p=self();let q=actor(1);
    tap(FIRE,1);
    check(mana(p)==8600 && load64(bolt(0)),"fixed fireball cost");
    steps(40);
    check(health(q)==65 && !load64(bolt(0)),"fireball reaches opponent");
    check(mana(p)==9080,"released flame and regeneration");
    restart(25);
    move_to(q,0,0,5300,180000,0);
    run_action(ALT,1,15);check(health(q)<=84 && mana(p)<9700,"channelled flame jet");
    restart(25);
    tap(FIRE,1);steps(36);write_command(command(1),BLOCK,BLOCK,0,0,0);
    step_world();write_command(command(1),0,0,0,0,0);steps(48);
    check(reflected==1 && health(q)==100 && health(p)==65,"timed reflect transfers ownership");
    // At 36 degrees the flat centre is half a metre left of the wizard.
    restart(25);move_to(q,500,0,-9000,180000,0);tap(FIRE,1);steps(36);
    write_command(command(1),BLOCK,BLOCK,36000,0,0);step_world();write_command(command(1),0,0,0,0,0);
    steps(5);
    check(reflected==1 && load64(bolt(0)+32)< -220 && bolt_owner(bolt(0))==q,"aimed redirect");
    // A third side stands off the original line of fire in Battle Royale.
    rules=ROYALE;restart(25);
    move_to(p,0,0,9000,0,0);move_to(q,500,0,-9000,180000,0);
    let other=actor(2);move_to(other,-5900,0,-900,0,0);stun(other,90);
    tap(FIRE,1);steps(36);write_command(command(1),BLOCK,BLOCK,36000,0,0);
    step_world();write_command(command(1),0,0,0,0,0);steps(31);
    check(reflected==1 && health(other)==65 && health(p)==100 && health(q)==100,
        "parry redirects the incoming spell into a third wizard");
    rules=DUEL;
    restart(25);write_command(command(1),BLOCK,BLOCK,0,0,0);tap(FIRE,1);
    write_command(command(1),BLOCK,0,0,0,0);steps(44);
    check(!reflected && health(q)==100 && mana(q)<9000,"early parry becomes guard");
    restart(25);
    guard_input(q,FIRE,0);check(!guarding(q),"ordinary primary is not a ward");
    equip(q,2);guard_input(q,FIRE,0);
    check(!defend(q,0,-1,300,1),"front guard vulnerable behind");
    let mp=mana(q);check(defend(q,0,100,300,1)==1,"ward absorbs front hit");
    let fee=mp-mana(q);mp=mana(q);
    check(defend(q,0,100,1400,1)==1 && mp-mana(q)>fee,"impact scales mana cost");
    guard_input(q,ALT,0);mp=mana(q);
    check(defend(q,0,-300,300,1)==1 && mp-mana(q)==fee*2,"all-around shield is weaker");
    set_mana(q,1);
    check(!defend(q,0,-300,300,1) && !guarding(q),"ward breaks on exhaustion");
    restart(25);
    move_to(q,0,0,6850,180000,0);
    tap(FIRE,8);steps(5);check(health(q)==57,"katana quick swing");
    run_action(0,0,18);tap(THIRD,8);steps(19);
    check(!living(q) && score_a==1 && round_wait,"slow strike and duel scoring");
    restart(25);
    move_to(q,0,0,6850,180000,0);
    tap(FIRE,8);tap(0,1);steps(6);
    check(ability(p)==CAST_FLAME && !actor_frame(seat(p)) && health(q)==100,"switch cancels unfinished swing");
    move_to(q,0,0,10900,180000,0);run_action(FIRE,8,36);
    check(health(q)==100,"blade arc");
    restart(25);
    move_to(q,0,0,6500,180000,0);
    put_cell(0,0,8,ROCK);put_cell(0,1,8,ROCK);rebuild();
    tap(FIRE,1);steps(8);run_action(FIRE,8,15);
    check(health(q)==100 && !load64(p+KILLS),"cover blocks both attacks");
    restart(25);move_to(q,0,0,5300,180000,0);
    equip(q,7);tap(RELOAD,6);steps(6);
    check(ability(q)==CAST_FLAME && !load64(bag(q,7)),"staff disarms the active item");
    restart(25);move_to(q,0,0,5300,180000,0);
    tap(THIRD,6);steps(7);check(stunned(q)>0,"staff stun");
    write_command(command(1),1|FIRE,FIRE,0,0,0);steps(10);
    check(game_z(q)<3300 && game_y(q)>1000 && mana(q)==10000 && !actor_fire_ticks(1),
        "wand launches the target while suppressing actions");
}
// Swap the two players. A block, a dodge or a lethal strike arriving on
// the same tick must resolve the same way from either side of the arena.
fn simultaneous_checks() {
    let attacker=0;
    while attacker<2 {
        let defender=1-attacker;let q=actor(defender);
        versus(0);move_to(actor(1),0,0,6850,180000,0);
        write_command(command(attacker),FIRE,FIRE,0,0,8);step_pair();
        write_command(command(attacker),0,0,0,0,0);
        let n=0;while n<4 {step_pair();n=n+1;}
        write_command(command(defender),BLOCK,BLOCK,0,0,0);step_pair();
        check(health(q)==100 && mana(q)<9400,"same-tick guard against a slash");
        versus(2);party_builds=2|(2<<2);restart(235);move_to(actor(1),0,0,6250,180000,0);
        write_command(command(attacker),ALT,ALT,0,0,8);
        write_command(command(defender),FIRE,FIRE,0,0,2);step_pair();
        check(health(q)==100 && mana(q)<9000,"same-tick ward against sea of flames");
        versus(0);move_to(actor(1),0,0,7250,180000,0);
        write_command(command(attacker),FIRE,FIRE,0,0,8);step_pair();
        write_command(command(attacker),0,0,0,0,0);
        n=0;while n<4 {step_pair();n=n+1;}
        write_command(command(defender),FIRE,FIRE,0,0,3);step_pair();
        check(health(q)==100 && range2(q,actor(attacker))>9000000,"same-tick blink evades a slash");
        attacker=attacker+1;
    }
    versus(0);move_to(actor(1),0,0,6850,180000,0);
    let i=0;
    while i<2 {
        set_health(actor(i),43);write_command(command(i),FIRE,FIRE,0,0,8);i=i+1;
    }
    i=0;while i<6 {step_pair();i=i+1;}
    check(!living(actor(0)) && !living(actor(1)) && winner== -1 && round_wait && !score_a && !score_b,
        "simultaneous lethal swings draw the round");
}
fn weapon_checks() {
    versus(0);let p=self();let q=actor(1);
    run_action(FIRE,7,13);check(load64(hand(p)+AMMO)==21,"continuous primary");
    tap(RELOAD,0);steps(71);
    check(load64(hand(p)+AMMO)==21 && load64(hand(p)+LOADING)==1,"reload delay");
    steps(1);check(load64(hand(p)+AMMO)==24,"reload completion");
    tap(ALT,7);check(load64(hand(p)+AMMO)==20 && load64(bolt(0)+KIND)==BOMB,"pulse secondary");
    restart(235);
    make_item(bag(p,7),BOW);
    run_action(FIRE,7,36);check(load64(p+CHARGE)==36 && !load64(bolt(0)),"bow holds charge");
    run_action(0,0,1);check(load64(bolt(0)+DAMAGE)==61 && load64(hand(p)+AMMO)==7,"bow fires on release");
    versus(2);tap(FIRE,7);steps(15);mouse_x=90000;tap(ALT,0);
    check(load64(p+RECORDED) && load64(bolt(0)+48)< -1150 && !load64(bolt(0)+32),"replay aims at recorded position");
    versus(1);move_to(q,0,0,6000,180000,0);run_action(FIRE,7,23);
    check(!living(q) && !load64(q+ARC_HEAT),"arc builds up and detonates");
    versus(2);move_to(q,0,0,6000,180000,0);tap(ALT,8);
    check(!living(q) && load64(hand(p)+POWER_CD)==1800,"sea of flames long cooldown");
    setup(SURVIVAL,0);
    let far=add_mob(0,0,-3200,TROLL);let near=add_mob(0,0,-1550,TROLL);
    tap(FIRE,7);
    check(health(near)==86 && health(far)==100,"nearest swept hit");
}
fn inventory_checks() {
    setup(SURVIVAL,0);let p=self();
    tap(DROP,1);check(ability(p)==CAST_FLAME,"spells cannot be dropped");
    tap(LOCK,7);tap(DROP,0);check(ability(p)==PULSE && load64(hand(p)+LOCKED),"lock prevents drops");
    tap(LOCK,7);tap(FIRE,0);tap(DROP,0);let d=closest_pickup(p);
    check(ability(p)==CAST_FLAME && d && load64(d+AMMO)==23,"drop keeps remaining ammo");
    tap(PICK,0);check(ability(p)==PULSE && load64(hand(p)+AMMO)==23,"take restores slot");
    take(p,place_loot(0,0,SPEAR));take(p,place_loot(0,0,BOW));
    d=place_loot(0,0,BOMB);check(!take(p,d) && load64(d)==BOMB,"inventory capacity");
    take(p,place_loot(0,0,HELM));take(p,place_loot(0,0,PLATE));
    hurt_player(p,0,50);check(health(p)==66,"wearable damage reduction");
    d=place_loot(0,0,CLOAK);take(p,d);check(load64(d)==PLATE,"wearable swap");
    steps(18);check(load64(p+HIDDEN),"stationary cloak");
    run_action(1,0,1);check(!load64(p+HIDDEN),"movement reveals cloak");
    take(p,place_loot(0,0,TONIC));set_mana(p,1200);run_action(0,0,1);
    check(mana(p)==1237,"tonic boosts mana recovery");
    take(p,place_loot(0,0,POTION));tap(ELIXIR,0);
    check(mana(p)==5774 && load64(p+BOTTLES)==1,"flask restores fixed amount");
}
fn redirect_cost(speed) {
    setup(SURVIVAL,0);
    let p=self();let item=place_loot(0,-3600,POTION);
    let body=loot_body((item-loot)/80);
    set_angles(p,0,-18435);run_action(FIRE,5,1);
    check(load64(p+GRAB)<0,"gravity holds a loose pickup");
    // Give identical objects opposite initial velocities before throwing.
    set_angles(p,0,0);store64(body+40,0);store64(body+80,speed);
    let mp=mana(p);
    run_action(FIRE|ALT,0,1);
    check(!load64(p+GRAB) && load64(body+80)<0,"throw releases the held pickup");
    return mp-mana(p);
}
fn material_checks() {
    setup(SURVIVAL,0);let p=self();
    let a=put_cell(0,0,-6,WOOD);let b=put_cell(1,0,-6,WOOD);let c=put_cell(-1,0,-6,ROCK);
    rebuild();affect_cell(a,8,1);affect_cell(c,8,1);
    check(load8(a+4) && !load8(c+4) && load8(c+1)>load8(a+1),"material-specific fire and resistance");
    steps(56);check(load8(b+4),"fire spreads along a connection");
    steps(54);check(!load8(a) && load8(c)==ROCK && rubble_next,"wood burns away into debris");
    restart(235);
    let anchor=put_cell(0,0,-6,ROCK);let upper=put_cell(0,1,-6,WOOD);let beam=put_cell(1,1,-6,WOOD);
    rebuild();check(load8(upper+3) && load8(beam+3),"support reaches connected beam");
    check(trace(p,12000)==5499 || trace(p,12000)==5500,"material trace");
    affect_cell(anchor,400,0);world_materials();
    check(!load8(upper) && !load8(beam) && !load8(occupied+cell(0,-6)) && trace(p,12000)>=12000,"collapse updates collision and navigation");
    let water=put_cell(0,0,-6,WATER);rebuild();set_angles(p,0,-15000);
    tap(FIRE,4);check(load8(water)==WATER,"water stays liquid while Frost travels");
    steps(10);check(load8(water)==ICE && !load8(occupied+cell(0,-6)) &&
        ice_form(water)==pool_ice && piece_top(water)==151,"a thin ice sheet remains walkable");
    steps(21);tap(ALT,4);check(load8(water)==WATER && !load8(occupied+cell(0,-6)),"melt ice");
    put_cell(0,0,-6,ICE);affect_cell(water,1,1);rebuild();check(load8(water)==WATER,"hot spell melts ice");
    restart(235);
    put_cell(0,0,-6,ROCK);put_cell(0,1,-6,ROCK);rebuild();
    tap(FIRE,3);check(game_z(p)> -5500 && game_z(p)< -4300 && mana(p)==7600,"blink stops before wall");
    restart(235);tap(FIRE,3);check(game_z(p)== -12500,"open blink range");
    restart(235);put_cell(0,0,-6,WOOD);put_cell(0,1,-6,WOOD);rebuild();
    run_action(FIRE,5,1);
    let id=load64(p+GRAB);let mp=mana(p);
    check(id>0 && grab_mass(id)==1 && load64(grab_owner(id))==1,"pull wooden fragment");
    // A watch house collapse can fill the entire debris pool at once.
    let current=mix_record(2166136261,chunk(id-1),chunk_size);
    let i=0;
    while i<130 {spawn_fragment(7000,500,7000,ROCK,180,0,48,120);i=i+1;}
    check(current==mix_record(2166136261,chunk(id-1),chunk_size),"recycling debris preserves a held fragment");
    run_action(FIRE|ALT,0,1);
    check(!load64(p+GRAB) && load64(chunk(id-1)+80)< -250,"throw fragment");
    restart(235);put_cell(0,0,-6,ROCK);put_cell(0,1,-6,ROCK);rebuild();
    run_action(FIRE,5,1);id=load64(p+GRAB);
    check(id>0 && grab_mass(id)==7 && mana(p)<mp-1200,"stone requires more mana");
    run_action(FIRE|THIRD,0,1);check(load64(chunk(id-1)+88)<0 && !load64(p+GRAB),"invert gravity");
    let aligned=redirect_cost(-220);let reversed=redirect_cost(220);
    check(reversed>aligned*3,"reversing momentum consumes more mana");
    setup(SURVIVAL,0);
    let item=place_loot(0,-6400,POTION);let body=loot_body((item-loot)/80);
    set_angles(p,0,-10620);run_action(FIRE,5,1);
    check(game_z(body)> -6400 && game_z(body)<= -5960,"pull has finite speed");
    put_cell(0,0,-5,ROCK);put_cell(0,1,-5,ROCK);rebuild();steps(12);
    check(game_z(body)== -5637 && load64(item+56)==game_z(body),"cover intercepts a moving pickup");
    setup(SURVIVAL,2);put_cell(0,0,-6,ROCK);put_cell(0,1,-6,ROCK);rebuild();
    run_action(FIRE,4,16);
    check(load64(p+ROPE) && game_z(p)< -1000,"lasso attaches and pulls");
    let len=load64(p+LENGTH);run_action(FIRE|ALT,0,1);check(load64(p+LENGTH)>len,"pay out slack");
    run_action(0,0,1);check(!load64(p+ROPE),"release lasso");
    setup(SANDBOX,0);let n=piece_count;
    tap(FIRE,10);check(piece_count==n+1 && load8(site(0,0,3))==WOOD,"sandbox tool places material");
    set_angles(p,0,-9000);tap(ALT,10);check(piece_count==n,"sandbox removes material");
    tap(THIRD,0);check(load64(p+BLOCK_TYPE)==ROCK,"sandbox changes material");
}
fn interaction_checks() {
    setup(SURVIVAL,2);let p=self();
    let a=place_loot(0,-6000,HELM);let b=place_loot(3000,-6000,CLOAK);
    set_angles(p,0,-11500);run_action(FIRE,4,1);
    check(load64(p+ROPE) && load64(end_a(p)+32)<0,"hook loose pickup");
    set_angles(p,26565,-10310);run_action(FIRE|THIRD,0,1);
    check(!load64(p+ROPE) && load64(cord(p)+80) && load64(cord(p)+72)<0 && load64(cord(p)+32)!=load64(cord(p)+72),"bind two objects");
    run_action(0,0,8);
    check(load64(a+48)>400 && load64(b+48)<2600,"rope pulls both ends");
    take(p,a);check(!load64(cord(p)+80),"picking up anchor severs link");
    restart(235);
    put_cell(0,0,-6,ROCK);let c=put_cell(0,1,-6,WOOD);rebuild();
    run_action(FIRE,4,1);check(load64(p+ROPE),"hook wall");
    affect_cell(c,120,0);rebuild();steps(1);check(!load64(p+ROPE),"broken anchor releases player");
    versus(0);let q=actor(1);
    move_to(p,0,0,0,0,0);move_to(q,0,0,-5900,180000,0);
    put_cell(0,0,-9,ROCK);put_cell(0,1,-9,ROCK);rebuild();
    run_action(FIRE,5,20);run_action(FIRE|ALT,0,1);run_action(0,0,15);
    check(health(q)<65 && health(p)==100,"thrown stone impact");
    setup(SURVIVAL,0);
    c=put_cell(1,0,0,WOOD);rebuild();affect_cell(c,8,1);steps(24);
    check(health(p)==94,"burning timber damages a close player");
    restart(235);
    let count=piece_count;let i= -3;
    while i<=3 {
        let j= -3;
        while j<=3 {
            c=site(18+i,1,21+j);
            if load8(c)==WOOD {affect_cell(c,120,0);}
            j=j+3;
        }
        i=i+3;
    }
    rebuild();
    check(piece_count<count-55 && !load8(site(18,3,21)),"watch house deck collapses when posts break");
    restart(235);move_to(p,18000,4000,21000,0,0);
    add_mob(18000,0,21000,TROLL);steps(115);
    check(!load8(site(18,3,21)) && game_y(p)<4000,"troll breaks overhead cover");
}
fn wave_checks() {
    setup(SURVIVAL,0);
    restart(321);
    steps(119);check(!alive,"two-second grace period");
    steps(1);check(spawned==1 && alive==1,"first spawn");
    steps(120);check(spawned==2 && alive==2,"spawn interval");
    steps(2400);check(!living(self()) && result== -1,"game over");
    let end=tick;steps(10);check(end==tick,"freeze on death");
    restart(321);
    check(health(self())==100 && wave==1 && quota==10 && !load64(self()+KILLS) && !alive,"fresh run");
    // Run a complete first wave through the public input and tick path.
    // Track the closest threat with the katana, using look deltas and
    // held primary only. No spawn, health or death overrides.
    choice=8;game_input_sample(input,FIRE);
    let limit=4000;
    while !result && wave==1 && limit>0 {
        let q=nearest_enemy(self(),max_fighters);
        if q {
            mouse_x=angle_delta(angle_toward(game_x(q),-game_z(q)),load64(self()+YAW));
            // Bring the diagonal across the orc's arms. Drop it to leg
            // height when the closest target is a spider.
            let pitch=10000;if species(q)==SPIDER {pitch= -18000;}
            mouse_y=pitch-load64(self()+PITCH);
        }
        step_world();limit=limit-1;
    }
    check(wave==2 && quota==15 && !spawned && load64(self()+KILLS)==10 && living(self()),"full wave with real input");
    steps(120);check(spawned==1,"second wave starts");
    restart(235);add_mob(0,0,1000,SPIDER);spawn_in=5000;
    while alive<mob_limit {add_mob(0,0,0,TROLL);}
    check(!spawn_enemy(),"bounded mob pool");
    set_health(actor(22),0);alive=enemies_left();
    check(spawn_enemy() && alive==mob_limit,"pool reuse");
    humans=2;restart(235);set_health(actor(1),0);spawned=quota;
    steps(180);check(wave==2 && living(actor(1)),"co-op revival on next wave");
}
fn path_checks() {
    setup(SURVIVAL,0);
    // All ten spawns on each of 100 layouts must reach the player.
    let s=0;
    while s<100 {
        restart(s);navigate(0,0);
        let i=0;
        while i<10 {
            let m=spawn_enemy();
            check(m,"valid spawn");tick=0;
            while tick<1300 && !actor_windup(seat(m)) {
                chase(m,seat(m));tick=tick+1;
            }
            if !actor_windup(seat(m)) {
                say("Stuck at ");write_number(game_x(m));say(", ");write_number(game_y(m));say(", ");write_number(game_z(m));say("\n");
            }
            check(actor_windup(seat(m)),"enemy stuck on corner");
            set_health(m,0);alive=0;i=i+1;
        }
        s=s+1;
    }
}
fn mode_checks() {
    setup(DUEL,0);
    steps(5600);check(result==2 && score_b==3,"bot completes first-to-three match");
    versus(0);
    // Re-select the rifle after each round. Holding Fire on the reset
    // loadout now charges a spell until the button is released.
    while !result && tick<2100 {run_action(FIRE,7,1);}
    check(result==1 && score_a==3 && !score_b && round_no==3,"human match wins with real input");
    setup(ROYALE,0);check(alive==8,"eight-player royale");
    steps(420);check(ring<49000,"shrinking safe zone");steps(4500);
    check(result && alive<=1,"royale finishes");
    setup(ESCAPE,0);steps(1500);check(result== -1,"idle player overwhelmed");
    // A real Tempest run. Fly, dash and jump between objectives, strike the
    // ice seals, then defend the last two positions with the katana.
    setup(ESCAPE,1);restart(236);let p=self();
    while !result && tick<4800 {
        let tx=rune_x(mission)-game_x(p);let tz=rune_z(mission)-game_z(p);
        let d=render_root(dist2(tx,tz));let keys=0;let dir=angle_toward(tx,-tz);
        // Chips change the approach timing. Strafe between incoming
        // swings at the gate and turn back before leaving its radius.
        let defending=mission==3 && d<2000;
        if d>490 && !defending {
            keys=SPRINT|1;
            if game_grounded(p) && d>5100 {keys=keys|JUMP;}
            if d>7200 && !load64(p+DASH_CD) {keys=keys|DASH;}
            if d>7000 && game_y(p)<1900 && mana(p)>2900 {keys=keys|FIRE;choice=4;}
            else {choice=8;keys=keys|FIRE;}
        }else {
            let q=nearest_enemy(p,max_fighters);
            if q {dir=angle_toward(game_x(q)-game_x(p),game_z(p)-game_z(q));}
            keys=FIRE;choice=8;if defending {keys=keys|8;}
            if mission==1 && remaining_seals() {
                let sx=11000;if load8(site(11,1,-1))!=ICE {sx=15000;}
                dir=angle_toward(sx-game_x(p),game_z(p)+1000);
            }
        }
        mouse_x=angle_delta(dir,load64(p+YAW));game_input_sample(input,keys);step_world();
    }
    check(result==1 && mission==3 && !remaining_seals() && banished==5,"escape using only player commands");
}
fn event(e,kind,code,button) {
    store64(e,kind);store64(e+16,code);store64(e+56,button);
    handle_event(e);
}
fn input_checks() {
    setup(DUEL,0);mode=MENU;clock=game_clock(60,8);
    let e=gui_event();
    event(e,GUI_KEY_DOWN,81,0);check(rules==SURVIVAL && mode==MENU,"choose mode");
    event(e,GUI_KEY_DOWN,43,0);check(build==1 && ability(self())==CAST_FLAME && load64(bag(self(),4))==FLIGHT,"choose build");
    event(e,GUI_KEY_DOWN,40,0);check(mode==PLAY,"enter to start");advance(0);
    event(e,GUI_KEY_DOWN,26,0);advance(16667);
    check(game_z(self())== -105,"keyboard movement");event(e,GUI_KEY_UP,26,0);
    store64(e+40,30);store64(e+48,20);event(e,GUI_MOUSE_MOVE,0,0);
    event(e,GUI_MOUSE_DOWN,0,1);event(e,GUI_MOUSE_UP,0,1);advance(33334);
    check(load64(self()+YAW)==3150 && load64(self()+PITCH)== -2100,"relative pointer");
    check(load64(hand(self())+WAIT)==27 && !game_input_held(input),"short mouse tap");
    event(e,GUI_KEY_DOWN,31,0);event(e,GUI_MOUSE_DOWN,0,3);advance(50001);
    check(ability(self())==WARD && guarding(self())==2,"number and alternate button");
    event(e,GUI_MOUSE_UP,0,3);event(e,GUI_WHEEL,0,0);advance(66668);
    check(ability(self())==CAST_FLAME,"wheel selection");
    event(e,GUI_KEY_DOWN,43,0);check(holding_help,"open controls");
    event(e,GUI_KEY_UP,43,0);check(!holding_help,"release controls");
    steps(28);event(e,GUI_MOUSE_DOWN,0,1);steps(13);
    check(actor_fire_ticks(0)==13,"mouse hold charges after cooldown");
    event(e,GUI_KEY_DOWN,26,0);event(e,GUI_FOCUS,0,0);
    check(mode==PAUSE && !game_input_held(input) && !actor_fire_ticks(0),"focus loss pauses and cancels charging");
    let paused=tick;advance(5000000);
    event(e,GUI_MOUSE_DOWN,0,1);advance(8000000);
    check(mode==PLAY && tick==paused,"resume resets clock");
    set_health(self(),0);advance(8016667);check(mode==LOST,"defeat overlay");
    event(e,GUI_KEY_DOWN,40,0);
    check(living(self()) && !tick && mode==PLAY,"Enter to retry");
    event(e,GUI_KEY_DOWN,GUI_KEY_ESCAPE,0);check(mode==PAUSE,"escape to pause");
    event(e,GUI_KEY_DOWN,16,0);check(mode==MENU,"return to selection");
    store64(e+24,menu_left()+33);store64(e+32,menu_top()+192+2*48+8);
    event(e,GUI_MOUSE_DOWN,0,1);check(rules==SANDBOX,"click mode");
    store64(e+24,menu_left()+318);store64(e+32,menu_top()+513);
    event(e,GUI_MOUSE_DOWN,0,1);check(build==2,"click build");
    store64(e+24,menu_left()+350);store64(e+32,menu_top()+627);event(e,GUI_MOUSE_DOWN,0,1);
    check(lobby==2 && mode==MENU,"click join");
    event(e,GUI_KEY_DOWN,30,0);event(e,GUI_KEY_DOWN,55,0);
    check(same(lobby_ip,"1."),"type lobby address");
    event(e,GUI_KEY_DOWN,40,0);check(lobby_error && !room_stage,"reject incomplete address");
    event(e,GUI_KEY_DOWN,GUI_KEY_ESCAPE,0);check(!lobby && running,"cancel lobby");
    check(valid_ip("127.0.0.1") && !valid_ip("256.0.0.1") && !valid_ip("1.2.3.4.5"),"IPv4 validation");
    store64(e+24,menu_left()+52);event(e,GUI_MOUSE_DOWN,0,1);check(mode==PLAY,"click play");
    event(e,GUI_KEY_DOWN,39,0);event(e,GUI_MOUSE_DOWN,0,2);step_world();
    check(ability(self())==BUILD_TOOL && load64(self()+BLOCK_TYPE)==ROCK,"slot ten and middle mouse");
    choice=0;event(e,GUI_KEY_DOWN,23,0);
    check(choice==0,"T key does not trigger levitation outside wand");
    equip(self(),6);choice=0;event(e,GUI_KEY_DOWN,23,0);
    check(choice==13,"T key triggers levitation on wand");
    choice=0;
    event(e,GUI_KEY_DOWN,GUI_KEY_ESCAPE,0);event(e,GUI_KEY_DOWN,GUI_KEY_ESCAPE,0);
    check(!running,"escape to exit");
}
fn scene_checks() {
    setup(SURVIVAL,0);
    scene=game_scene(world_triangles);local_points=alloc(96);grips=alloc(max_fighters*24);
    frame=alloc(frame_bytes);view=game_view();check(build_arena(),"static geometry");
    let fresh=cached_scenery;ignite(site(5,1,5));
    check(fresh!=scenery_revision,"spreading fire invalidates the static mesh");
    camera_update();let casters=effects();let total=game_count(scene);
    check(cached_scenery==scenery_revision && effects()==casters && game_count(scene)==total,
        "cached geometry reuses the same shadow and dynamic ranges");
    carve_ground(2200,0,-2300,90);rebuild();effects();
    check(paver_count && floor_vertices>terrain_tiles*36 && terrain_tiles>1,"changed terrain updates the floor mesh");
    restart(235);effects();check(floor_vertices==36,"restored terrain invalidates the crater mesh");
    camera_update();let z=camera_z;
    check(z>4000 && camera_x>1200 && !hide_body,"third person camera");
    put_cell(0,0,1,ROCK);put_cell(0,1,1,ROCK);rebuild();camera_update();
    check(camera_z<600 && hide_body,"wall retracts camera");
    restart(235);set_angles(self(),0,82000);game_input_sample(input,FIRE);
    steps(110);camera_update();effects();
    check(game_scene_ok(scene),"vertical shots remain in scene range");
    let i=0;
    while i<32 {burst(0,2400,0,0xff9834);i=i+1;}
    while alive<mob_limit {add_mob(0,0,0,SPIDER);}
    i=0;
    while i<shot_max {cast(self(),CAST_FLAME,640,25,4,125);i=i+1;}
    effects();check(game_scene_ok(scene),"maximum effect load");
    // Alternate adjacent depths to defeat horizontal and vertical run
    // merging. Fill the rest of the block budget with isolated timbers.
    i=0;
    while i<10201 {
        store8(terrain+i,1+i%4);
        if piece_count<2048 && i%2==0 {put_cell(i%101-50,0,i/101-50,WOOD);}
        i=i+1;
    }
    crater_cells=10201;rebuild();effects();
    check(piece_count==2048 && terrain_tiles==10201 && game_scene_ok(scene),"fragmented arena at capacity");
    // At peak burn each timber contributes sparks and one 36-vertex box.
    // Leave the active spells and the fragmented floor in the same batch.
    i=0;let burning=0;
    while i<piece_count {
        let c=piece(i);
        if load8(c)==WOOD {ignite(c);store8(c+4,65);burning=burning+1;}
        i=i+1;
    }
    effects();
    check(burning>0 && game_scene_ok(scene) && game_count(scene)-fire_start>=burning*36,
        "burning arena at capacity");
    versus(0);camera_update();
    check(project(cursor_x,cursor_y,cursor_z,1280,720) && game_abs(projected_x-640)<12 &&
        game_abs(projected_y-360)<9,"cursor follows actual aim");
    let state=checksum();effects();camera_update();effects();check(state==checksum(),"drawing leaves simulation untouched");
}
fn set_test_hand(h,cx,cy,cz,closed) {
    let joints=vr_hand_joints+h*VR_HAND_JOINTS*32;
    let i=0;
    while i<VR_HAND_JOINTS {
        let j=joints+i*32;
        store64(j,cx+(i-12)*3);store64(j+8,cy);store64(j+16,cz);store64(j+24,10);
        i=i+1;
    }
    store64(vr_hand_pos+h*24,cx);store64(vr_hand_pos+h*24+8,cy);store64(vr_hand_pos+h*24+16,cz);
    let palm=joints+VR_JOINT_PALM*32;
    store64(palm,cx);store64(palm+8,cy);store64(palm+16,cz);store64(palm+24,18);
    let wrist=joints+VR_JOINT_WRIST*32;
    store64(wrist,cx);store64(wrist+8,cy-80);store64(wrist+16,cz+55);store64(wrist+24,22);
    let spread=85;if closed {spread=25;}
    let tips=0;
    while tips<4 {
        let tip=joints+(10+tips*5)*32;
        store64(tip,cx+(tips-1)*24);store64(tip+8,cy+spread);store64(tip+16,cz-20);store64(tip+24,8);
        tips=tips+1;
    }
    let thumb=joints+VR_JOINT_THUMB_TIP*32;
    store64(thumb,cx+24);store64(thumb+8,cy+spread/2);store64(thumb+16,cz-20);store64(thumb+24,9);
}
fn view_checks() {
    first_person=0;fp_toast=0;vr_mode=0;
    versus(0);build_arena();
    camera_update();check(!first_person && !hide_body,"third person default");
    let e=gui_event();
    mode=MENU;event(e,GUI_KEY_DOWN,6,0);check(!first_person,"view toggle ignored in menu");
    mode=PLAY;event(e,GUI_KEY_DOWN,6,0);check(first_person==1 && fp_toast>0,"C enters first person");
    camera_update();
    check(hide_body==1 && focal==1280000 && camera_x==game_x(self()) && camera_z==game_z(self()),"first person camera at eye");
    check(project(cursor_x,cursor_y,cursor_z,1280,720) && game_abs(projected_x-640)<12 && game_abs(projected_y-360)<9,"first person reticle matches aim");
    let b=0;
    while b<3 {
        setup(SURVIVAL,b);build_arena();
        let c=1;
        while c<=10 {
            choice=c;step_world();camera_update();
            let casters=effects();
            check(game_count(scene)>casters && game_scene_ok(scene),"first person viewmodel geometry");
            c=c+1;
        }
        b=b+1;
    }
    mouse_x=17;mouse_y= -9;game_input_sample(input,FIRE);
    vr_poll_input();check(mouse_x==17 && mouse_y== -9 && game_input_held(input)==FIRE,"vr_poll_input no-op without session");
    mouse_x=0;mouse_y=0;game_input_sample(input,0);
    vr_alloc_hands();vr_clear_hands();
    vr_set_hand_mode(0,2);vr_set_hand_mode(1,2);
    store64(vr_hand_gest,VR_GESTURE_GRAB|VR_GESTURE_PINCH_INDEX);
    store64(vr_hand_gest+32,VR_GESTURE_PINCH_INDEX|VR_GESTURE_PINCH_MIDDLE);
    choice=0;
    let gbits=vr_hand_gesture_bits();
    check(gbits==(BLOCK|ALT|FIRE) && choice==11,"bare hand gestures map to combat actions");
    choice=0;gbits=vr_hand_gesture_bits();
    check(choice==0 && (gbits&FIRE)!=0,"middle pinch cycles slot once per pinch");
    choice=1;
    set_test_hand(0,-240,-140,-450,0);set_test_hand(1,250,-120,-440,0);
    store64(vr_hand_basis+88,-1000000);store64(vr_hand_basis+128,1000000);
    let m=2;
    while m>=1 {
        vr_set_hand_mode(0,m);vr_set_hand_mode(1,m);
        let sidx=0;
        while sidx<3 {
            choice=1;
            if sidx==1 {choice=8;}
            else if sidx==2 {choice=7;}
            step_world();camera_update();
            let casters=effects();
            check(game_count(scene)>casters && game_scene_ok(scene),"VR tracked hand viewmodel geometry");
            sidx=sidx+1;
        }
        m=m-1;
    }
    vr_clear_hands();choice=1;
    check(vr_hand_mode(0)==0 && vr_hand_mode(1)==0,"vr_clear_hands resets tracking mode");
    setup(SANDBOX,0);build_arena();
    let pot=place_loot(0,-5000,POTION);let pbody=loot_body((pot-loot)/80);
    move_to(self(),0,0,0,0,-14000);
    let flasks=load64(self()+BOTTLES);
    run_action(PICK,1,1);
    check(load64(self()+PULL_ITEM)!=0 && game_z(pbody)> -5000,"hold PICK starts telekinetic pull");
    let casters=effects();
    check(game_count(scene)>casters && game_scene_ok(scene),"pull beam renders cleanly");
    run_action(0,0,1);
    check(load64(self()+PULL_ITEM)==0 && load64(self()+BOTTLES)==flasks,"releasing PICK stops pull");
    set_angles(self(),0,-14000);run_action(PICK,1,45);
    check(load64(self()+BOTTLES)==flasks+1 && load64(self()+PULL_ITEM)==0 && !load64(pot),"telekinetic pull catches distant item");
    vr_alloc_hands();vr_set_hand_mode(1,2);store64(vr_hand_gest+32,VR_GESTURE_GRAB);
    observed=self();
    check((vr_hand_gesture_bits()&SPRINT)!=0 && !(vr_hand_gesture_bits()&PICK),"right fist sprints when clear");
    place_loot(0,-4200,POTION);
    check((vr_hand_gesture_bits()&PICK)!=0,"right fist pulls aimed item");
    put_cell(0,0,-2,ROCK);put_cell(0,1,-2,ROCK);rebuild();
    check(!aimed_pickup(self(),8500) && (vr_hand_gesture_bits()&SPRINT)!=0,"wall blocks telekinetic pull");
    vr_clear_hands();observed=0;
    versus(0);build_arena();holster_reset();
    let hp=self();
    check(holster_slot(hp,HOLSTER_BACK)==1 && holster_slot(hp,HOLSTER_LEFT)==8 && holster_slot(hp,HOLSTER_RIGHT)==7,"default body holsters");
    check(!holster_kind(hp,HOLSTER_BACK) && holster_kind(hp,HOLSTER_LEFT)==KATANA && holster_kind(hp,HOLSTER_RIGHT)==PULSE,"active item omitted from its holster");
    check(holster_draw(hp,HOLSTER_LEFT) && choice==8,"draw from left hip");
    step_world();
    check(ability(hp)==KATANA && !holster_kind(hp,HOLSTER_LEFT) && holster_kind(hp,HOLSTER_BACK)==CAST_FLAME,"drawn blade hides left hip and stows staff on back");
    check(holster_stow(hp,HOLSTER_RIGHT),"stow katana onto right hip");
    check(holster_slot(hp,HOLSTER_RIGHT)==8 && holster_slot(hp,HOLSTER_LEFT)==7,"stowing swaps holster assignments");
    step_world();
    mode=PLAY;market_open=0;
    event(e,GUI_KEY_DOWN,47,0);check(choice==7,"[ draws from left hip");
    step_world();
    game_input_sample(input,SPRINT);
    event(e,GUI_KEY_DOWN,49,0);check(holster_slot(hp,HOLSTER_BACK)==7,"Shift+\\ stows onto back");
    game_input_sample(input,0);
    step_world();
    check(vr_holster_zone(200,50,-50)==HOLSTER_BACK && vr_holster_zone(-220,-420,-180)==HOLSTER_LEFT &&
          vr_holster_zone(220,-420,-180)==HOLSTER_RIGHT && vr_holster_zone(0,-200,-450)== -1,"VR holster zone classification");
    holster_reset();versus(0);build_arena();
    vr_alloc_hands();vr_set_hand_mode(0,2);vr_set_hand_mode(1,2);
    store64(vr_hand_pos,-220);store64(vr_hand_pos+8,-420);store64(vr_hand_pos+16,-180);
    store64(vr_hand_pos+24,250);store64(vr_hand_pos+32,-180);store64(vr_hand_pos+40,-480);
    let hsup=vr_holster_poll(hp,1,0);
    check(holster_hover==HOLSTER_LEFT && choice==8 && (hsup&1) && !(hsup&2),"VR holster grab edge draws and suppresses block");
    step_world();choice=1;step_world();
    holster_prev_grab_l=1;
    hsup=vr_holster_poll(hp,0,0);
    check(holster_slot(hp,HOLSTER_LEFT)==1 && (hsup&1)!=0,"VR holster release edge stows active slot into hip");
    vr_clear_hands();holster_reset();first_person=0;camera_update();
    check(effects()>0 && game_scene_ok(scene),"third person body holsters render within budget");
    first_person=1;camera_update();
    check(effects()>0 && game_scene_ok(scene),"first person holsters render within budget");
    versus(0);build_arena();
    event(e,GUI_KEY_DOWN,6,0);check(!first_person && fp_toast>0,"C returns to third person");
    let state=checksum();first_person=1;camera_update();effects();first_person=0;camera_update();effects();
    check(state==checksum(),"first person leaves simulation deterministic");
    fp_toast=0;
    start_slot=9;versus(0);build_arena();
    let cb=self();
    check(ability(cb)==CROSSBOW && load64(hand(cb)+AMMO)==6 && !load64(cb+CHARGE),"--crossbow equips 6-bolt crossbow");
    tap(FIRE,0);
    check(load64(hand(cb)+AMMO)==6 && !load64(bolt(0)),"unwound crossbow does not fire");
    run_action(ALT,0,30);
    check(load64(cb+CHARGE)==30,"ALT winds crossbow halfway");
    run_action(0,0,5);
    check(load64(cb+CHARGE)==30,"windlass holds ratchet when released");
    tap(FIRE,0);
    check(load64(hand(cb)+AMMO)==6 && !load64(bolt(0)),"half-wound crossbow does not fire");
    run_action(ALT,0,35);
    check(load64(cb+CHARGE)==60,"ALT locks crossbow full wound");
    tap(FIRE,0);
    check(load64(hand(cb)+AMMO)==5 && !load64(cb+CHARGE) && load64(bolt(0)) && load64(bolt(0)+KIND)==CROSSBOW,"wound crossbow fires bolt");
    versus(0);build_arena();cb=self();observed=cb;
    vr_alloc_hands();vr_set_hand_mode(0,2);vr_set_hand_mode(1,2);vr_bow_reset();
    store64(vr_hand_pos,40);store64(vr_hand_pos+8,-190);store64(vr_hand_pos+16,-450);
    store64(vr_hand_pos+24,180);store64(vr_hand_pos+32,-200);store64(vr_hand_pos+40,-390);
    let st=0;
    while st<5 {
        let sb=vr_bow_poll(cb,ALT,1,1,0,0);
        check(vr_bow_active && !(sb&ALT) && !vr_crank_angle,"stationary VR hand does not wind crossbow");
        st=st+1;
    }
    let saw_alt=0;st=0;
    while st<15 {
        let ca=(st*18000)%360000;
        store64(vr_hand_pos,35);
        store64(vr_hand_pos+8,-194+render__cos(ca)*95/1000000);
        store64(vr_hand_pos+16,-550+render__sin(ca)*95/1000000);
        let b=vr_bow_poll(cb,ALT|BLOCK,1,1,0,0);
        check(!(b&BLOCK),"VR cranking suppresses block");
        if b&ALT {saw_alt=1;}
        game_input_sample(input,b);step_world();
        st=st+1;
    }
    check(saw_alt && vr_crank_angle>0 && load64(cb+CHARGE)>0 && load64(cb+CHARGE)<60,"VR cranking builds partial windup");
    st=0;let held_b=0;
    while st<6 {
        held_b=vr_bow_poll(cb,ALT,1,1,0,0);
        game_input_sample(input,held_b);step_world();
        st=st+1;
    }
    check(!(held_b&ALT) && load64(cb+CHARGE)<60,"stopping VR crank halts windup at ratchet");
    st=15;
    while st<90 && load64(cb+CHARGE)<60 {
        let ca=(st*18000)%360000;
        store64(vr_hand_pos,35);
        store64(vr_hand_pos+8,-194+render__cos(ca)*95/1000000);
        store64(vr_hand_pos+16,-550+render__sin(ca)*95/1000000);
        let b=vr_bow_poll(cb,ALT,1,1,0,0);
        game_input_sample(input,b);step_world();
        st=st+1;
    }
    check(load64(cb+CHARGE)==60,"continued VR cranking locks full crossbow tension");
    store64(vr_hand_pos,100);store64(vr_hand_pos+8,-180);store64(vr_hand_pos+16,-640);
    let fb=vr_bow_poll(cb,BLOCK,0,1,0,0);
    check(vr_bow_aim_set && vr_bow_aim_z<0 && !(fb&BLOCK),"left foregrip aims wound crossbow");
    equip(cb,1);make_item(bag(cb,9),BOW);equip(cb,9);game_input_sample(input,0);step_world();vr_bow_reset();
    store64(vr_hand_pos,150);store64(vr_hand_pos+8,-180);store64(vr_hand_pos+16,-420);
    store64(vr_hand_pos+24,250);store64(vr_hand_pos+32,-180);store64(vr_hand_pos+40,-450);
    let b0=vr_bow_poll(cb,FIRE,0,1,0,0);
    check(vr_bow_active && !vr_bow_pull_mm && !(b0&FIRE),"two-handed VR bow grab starts draw without instant arrow");
    store64(vr_hand_pos,150);store64(vr_hand_pos+8,-170);store64(vr_hand_pos+16,-100);
    let b1=vr_bow_poll(cb,0,0,1,0,0);
    check(vr_bow_active && vr_bow_pull_mm>=40 && (b1&FIRE) && vr_bow_aim_set,"pulling VR hands apart draws bowstring");
    game_input_sample(input,b1);step_world();
    check(load64(cb+CHARGE)>0,"VR bow draw charges arrow");
    let b2=vr_bow_poll(cb,0,0,0,0,0);
    check(!vr_bow_active && !vr_bow_pull_mm && !(b2&FIRE),"releasing VR draw hand releases bowstring");
    check(vr_bow_aim_set && vr_bow_hold_aim>0,"releasing VR bow preserves drawn aim on release tick");
    game_input_sample(input,b2);step_world();
    check(!load64(cb+CHARGE) && load64(bolt(0)) && load64(bolt(0)+KIND)==BOW,"releasing VR draw looses arrow");
    equip(cb,1);make_item(bag(cb,9),CROSSBOW);equip(cb,9);vr_clear_hands();first_person=0;camera_update();
    check(effects()>0 && game_scene_ok(scene),"crossbow third-person renders within budget");
    first_person=1;camera_update();
    check(effects()>0 && game_scene_ok(scene),"crossbow FPS renders within budget");
    vr_alloc_hands();vr_set_hand_mode(0,2);vr_set_hand_mode(1,2);vr_crank_angle=45000;camera_update();
    check(effects()>0 && game_scene_ok(scene),"crossbow VR hands render within budget");
    vr_clear_hands();equip(cb,1);first_person=0;camera_update();
    check(effects()>0 && game_scene_ok(scene),"stowed crossbow holster renders within budget");
    setup(SURVIVAL,0);spawn_in=5000;build_arena();
    cb=self();observed=cb;equip(cb,8);
    vr_alloc_hands();vr_set_hand_mode(0,2);vr_set_hand_mode(1,2);vr_bow_reset();
    store64(vr_hand_pos+24,250);store64(vr_hand_pos+32,-220);store64(vr_hand_pos+40,-420);
    store64(vr_hand_basis+72,0);store64(vr_hand_basis+80,0);store64(vr_hand_basis+88,-1000000);
    store64(vr_hand_basis+120,0);store64(vr_hand_basis+128,1000000);store64(vr_hand_basis+136,0);
    let s0=vr_sword_poll(cb,0);
    check(vr_blade_direct(cb) && !tracked_speed(cb) && !(s0&(FIRE|THIRD|BLOCK)),"stationary VR sword does not swing or block");
    let target=add_mob(0,0,-1400,TROLL);
    let far_mob=add_mob(3500,0,-1400,TROLL);
    let target_hp=health(target);let far_hp=health(far_mob);
    let sw=0;let saw_slash=0;
    while sw<6 {
        let ang=(45000-sw*22000+360000)%360000;
        store64(vr_hand_pos+24,260-sw*110);store64(vr_hand_pos+32,-180);store64(vr_hand_pos+40,-520);
        store64(vr_hand_basis+72,render__sin(ang));store64(vr_hand_basis+80,-250000);store64(vr_hand_basis+88,-render__cos(ang));
        let sb=vr_sword_poll(cb,0);
        if sb&FIRE {saw_slash=1;}
        game_input_sample(input,sb);step_world();
        sw=sw+1;
    }
    check(saw_slash && tracked_speed(cb)>=52 && load64(hand_state(0)+T_COUNT)>=2,"fast VR arm swing triggers slash and fills trail history");
    check(health(target)<target_hp && health(far_mob)==far_hp,"physical VR blade sweep hits target without hitting far bystander");
    first_person=1;camera_update();
    check(effects()>0 && game_scene_ok(scene),"VR hand-tracked sword and trail render within budget");
    game_input_sample(input,0);
    let wt=0;
    while wt<20 {vr_sword_poll(cb,0);step_world();wt=wt+1;}
    vr_bow_reset();
    store64(vr_hand_pos+24,180);store64(vr_hand_pos+32,-150);store64(vr_hand_pos+40,-500);
    store64(vr_hand_basis+72,0);store64(vr_hand_basis+80,250000);store64(vr_hand_basis+88,-968000);
    vr_sword_poll(cb,0);
    store64(vr_hand_pos+32,-300);
    store64(vr_hand_basis+72,0);store64(vr_hand_basis+80,-450000);store64(vr_hand_basis+88,-893000);
    let chop=vr_sword_poll(cb,0);
    check((chop&THIRD)!=0,"fast downward VR chop triggers heavy THIRD cut");
    vr_bow_reset();
    store64(vr_hand_pos+24,0);store64(vr_hand_pos+32,-140);store64(vr_hand_pos+40,-360);
    store64(vr_hand_basis+72,-900000);store64(vr_hand_basis+80,0);store64(vr_hand_basis+88,-435000);
    vr_sword_poll(cb,0);
    let blk=vr_sword_poll(cb,0);
    check((blk&BLOCK)!=0,"raising VR blade across chest activates cross-guard block");
    start_slot=1;vr_clear_hands();holster_reset();first_person=0;observed=0;
}
fn sound_checks() {
    as_audio_init(24000);
    voices=alloc(voice_count*voice_size);
    let samples=alloc(512*4);
    let event_bit=1;
    while event_bit<(1<<voice_count) {
        bytes_fill(voices,0,voice_count*voice_size);
        mix_samples(samples,512,event_bit);
        let i=0;
        while i<2048 && !load8(samples+i) {i=i+1;}
        check(i<2048,"silent game cue");
        if event_bit==(1<<28) || event_bit==(1<<30) {
            let left=0;let right=0;i=0;
            while i<2048 {
                left=left+game_abs(signed_short(samples+i));right=right+game_abs(signed_short(samples+i+2));i=i+4;
            }
            if event_bit==(1<<28) {check(left>2*right,"upstairs footstep on the left");}
            else {check(right>2*left,"upstairs footstep on the right");}
        }
        event_bit=event_bit*2;
    }
}
fn face_position(p,x,y,z) {
    x=x-game_x(p);z=z-game_z(p);
    mouse_x=angle_delta(angle_toward(x,-z),load64(p+YAW));
    mouse_y=angle_toward(y-eye(p),render_root(dist2(x,z)))-load64(p+PITCH);
}
fn campaign_input(p) {
    let keys=0;
    if chapter==1 {
        choice=8;keys=FIRE;
        let q=nearest_enemy(p,max_fighters);
        if q {
            face_position(p,game_x(q),eye(p),game_z(q));
            let pitch=10000;if species(q)==SPIDER {pitch= -18000;}
            mouse_y=pitch-load64(p+PITCH);
        }
    }else if chapter==2 {
        if !gate_open() {
            let tx=2000;if gate_locked(-1) {tx= -2000;}
            choice=1;if load64(hand(p)+WAIT)==0 && actor_fire_ticks(0)<40 {keys=FIRE;}
            face_position(p,tx,1500,-4000);
        }else {
            keys=1|SPRINT;face_position(p,0,eye(p),-14500);
            if game_z(p)< -900 && game_grounded(p) {keys=keys|JUMP;}
        }
    }else {
        choice=7;keys=FIRE;
        if !load64(bag(p,7)+AMMO) {keys=RELOAD;}
        face_position(p,game_x(regent),eye(regent)-190,game_z(regent));
    }
    game_input_sample(input,keys);step_world();
}
fn extra_modes() {
    setup(CAMPAIGN,0);
    while !result && tick<2400 {campaign_input(self());}
    check(result==1 && chapter==3 && gate_open() && !living(regent),"campaign from first contact through Regent");
    setup(MOBA,0);let p=self();let q=actor(1);
    check(team(p)==1 && team(q)==2 && living(nexus(1)) && living(tower(2)),"lane layout");
    let i=0;
    while i<10 {
        check(living(actor(i)) && species(actor(i))==WIZARD && team(actor(i))==i%2+1,"five wizards per side");
        i=i+1;
    }
    check(!hurt_player(nexus(2),p,999) && health(nexus(2))==825,"core protected by tower");
    let e=gui_event();
    event(e,GUI_KEY_DOWN,5,0);check(market_open,"B opens market");
    event(e,GUI_KEY_DOWN,35,0);step_world();
    check(load64(p+BOTTLES)==2 && !load64(p+GOLD),"buy a potion");
    event(e,GUI_KEY_DOWN,36,0);step_world();check(!load64(p+HELMET),"insufficient gold");
    move_to(p,0,0,0,0,0);
    let enemy=init_fighter(17,CREEP,2,0,0,0,-2500,0);
    hurt_player(enemy,p,999);
    check(load64(p+GOLD)==30 && load64(p+XP)==40 && !load64(q+XP),"creep bounty");
    gain_xp(p,75,170);
    check(load64(p+LEVEL)==2 && load64(p+POINTS)==1 && load64(p+MAX_HP)==112,"level gain");
    event(e,GUI_KEY_DOWN,30,0);step_world();
    check(skill_rank(p,1)==1 && !load64(p+POINTS),"spend skill point");
    event(e,GUI_KEY_DOWN,36,0);step_world();check(load64(p+HELMET) && load64(p+GOLD)==130,"shop equips gear");
    event(e,GUI_KEY_DOWN,5,0);check(!market_open,"B closes market");
    tap(FIRE,1);check(load64(bolt(0)+DAMAGE)==40,"upgraded fire damage");
    hurt_player(p,q,9999);check(!living(p) && actor_respawn(seat(p))==360,"start respawn");
    steps(359);check(!living(p),"respawn countdown");steps(1);
    check(living(p) && load64(p+LEVEL)==2 && load64(p+HELMET) && skill_rank(p,1)==1,"respawn preserves progress");
    check(lane_waves==1,"creep wave in play");
    setup(MOBA,0);restart(237);
    // Push the centre lane, switching to the blade at close range. No
    // objective-health overrides or simulation assistance on this run.
    while !result && tick<10800 {
        let keys=0;let target=lane_target(p);
        // Fire down a clear lane at the exposed core even when a
        // nearer creep tries to draw the player away.
        if !living(tower(2)) && range2(p,nexus(2))<11200*11200 && see(p,nexus(2)) {target=nexus(2);}
        let d=render_root(range2(p,target));
        if d>11200 {
            keys=SPRINT|1;mouse_x= -load64(p+YAW);mouse_y= -load64(p+PITCH);
        }else {
            face_position(p,game_x(target),game_y(target)+load64(target+32)*2/3,game_z(target));
            // Finish a committed cut. Aim it level, then switch to the
            // pulse rifle and use its area attack outside the blast radius.
            keys=FIRE;
            if d<2400 || actor_frame(0) {choice=8;mouse_y= -load64(p+PITCH);}
            else {
                choice=7;let ammo=load64(bag(p,7)+AMMO);
                if !ammo {keys=RELOAD;}
                else if ammo>=4 && d>4800 {keys=ALT;}
            }
            if d>8600 {keys=keys|1;}
        }
        // A broken lane exposes the player to flying stone as well as
        // enemy shots. Use the same parry and shop inputs as a human.
        if incoming(p) && !actor_frame(0) {keys=BLOCK;choice=0;}
        if !load64(p+HELMET) && load64(p+GOLD)>=price(7) {choice=27;}
        else if load64(p+ROBE)!=PLATE && load64(p+GOLD)>=price(8) {choice=28;}
        game_input_sample(input,keys);step_world();
    }
    check(result==1 && !living(tower(2)) && !living(nexus(2)) && load64(p+LEVEL)>1,"complete Nexus match with player inputs");
}
fn run_game() {
    survival_init();actor_checks();arena_checks();movement_checks();combat_checks();
    simultaneous_checks();weapon_checks();inventory_checks();
    material_checks();fire_checks();interaction_checks();wave_checks();mode_checks();input_checks();extra_modes();dungeon_checks();ctf_checks();ministry_checks();scene_checks();view_checks();sound_checks();path_checks();
    write_number(checks);say(" checks passed including a complete wave and 1,000 enemy paths.\n");return 0;
}
