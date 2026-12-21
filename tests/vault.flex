fn vault_floor_checks() {
    let p=self();let q=actor(1);let count=piece_count;
    check(vault_upstairs && !rubble_next && game_z(p)==15000 && game_z(q)== -15000,
        "both floors start supported, stairs visible from either court");
    check(scenery_hit(3000,3310,3000,0,0,-2000)<=1000000 && last_cell==site(3,2,1),
        "the solid cap of the post reaches the bridge beams");
    let w=width;let h=height;
    width=390;height=844;camera_update();
    check(project(-5000,3500,7500,width,height) && projected_x>0 &&
        project(5000,3500,7500,width,height) && projected_x<width,"both stairs fit the portrait spawn view");
    width=w;height=h;
    navigate(0,0);
    let i=0;let upper=0;
    while i<route_cells {
        if !load8(occupied+i) {
            check(load64(route+i*8),"every walkable square connects to the central hall");
            if i>=10201 {upper=upper+1;}
        }
        i=i+1;
    }
    check(upper>=400,"the upper route includes the side rooms and bridge");
    i=0;let items=0;
    while i<loot_max {
        let b=loot_body(i);
        if load64(pickup(i)) {
            check(clearance(game_x(b),game_y(b),game_z(b),137,760),"loot spawns in clear space");
            if game_y(b)==vault_deck_y {items=items+1;}
        }
        i=i+1;
    }
    check(items==8,"loot on every balcony");
    let end= -1;
    while end<=1 {
        let side= -1;let yaw=0;if end<0 {yaw=180000;}
        while side<=1 {
            move_to(p,side*6000,0,end*15600,yaw,0);
            let last=view_eye(p);let step=0;
            while step<100 {
                run_action(1,0,1);
                let rise=view_eye(p)-last;
                check(rise>=0 && rise<=55,"camera climbs continuously between stair treads");
                last=view_eye(p);step=step+1;
            }
            check(game_y(p)==vault_deck_y && game_grounded(p) && game_abs(game_z(p))<6000,
                "walk upstairs without jumping");
            set_angles(p,180000-yaw,0);run_action(1,0,100);
            check(!game_y(p) && game_grounded(p) && game_abs(game_z(p))>15000,"walk back downstairs");
            side=side+2;
        }
        end=end+2;
    }
    versus(0);
    move_to(p,0,0,2000,0,0);move_to(q,-3000,4000,0,0,0);
    store64(q+WALK,178000);sounds=0;move_player(q,8,0);
    check(sounds&(1<<28),"a footfall on the left carries through the gallery");
    set_angles(p,180000,0);
    check(vault_footstep(q)==1<<30,"turning to face the other way reverses the sound");
    store64(q+WALK,178000);sounds=0;move_player(q,8|CROUCH,0);
    check(!sounds,"crouching keeps footsteps quiet");
    versus(0);
    move_to(p,0,0,2000,0,46000);move_to(q,0,vault_deck_y,0,0,0);
    check(!see(p,q) && !load8(occupied+10201+cell(0,0)),"the intact bridge blocks sight between levels");
    check(host_distance(0,1)>4000 && bot_slot(0,host_distance(0,1))!=8,"a wizard above the bot is out of sword reach");
    let drop=place_loot_at(0,vault_deck_y,0,POTION);
    tap(FIRE,1);steps(14);
    check(!load8(site(0,3,0)) && load8(occupied+10201+cell(0,0)) && !load8(occupied+cell(0,0)) &&
        !game_grounded(q) && game_y(q)<vault_deck_y && game_y(q)>2000,"fire from below drops the target through a new hole");
    steps(45);
    check(game_grounded(q) && !game_y(q) && !load64(drop+64) && see(p,q),"both wizard and loot land in the hall");
    versus(0);
    move_to(p,6000,0,2000,0,46000);move_to(q,6000,vault_deck_y,0,0,0);
    check(load8(site(6,3,0))==DECK,"gallery is intact before the shot");
    tap(FIRE,1);steps(59);
    check(!load8(site(6,3,0)) && !game_y(q) && game_grounded(q) && load8(site(0,3,0))==BRIDGE,
        "a hole in a side gallery drops a wizard without breaking the central bridge");
    versus(0);
    move_to(p,6000,vault_deck_y,1500,0,-45000);tap(FIRE,1);steps(14);
    check(!load8(site(6,3,0)) && game_grounded(p),"shoot through the balcony from above");
    reset_round();
    check(piece_count==count && load8(site(0,3,0))==BRIDGE,"a new round restores the bridge");
    move_to(p,3000,0,3800,0,0);tap(FIRE,1);steps(30);
    check(!load8(site(3,1,1)) && load8(site(-3,1,-1)) && !load8(site(1,3,0)) &&
        load8(site(-1,3,0)) && rubble_next,"the first broken support tears out part of the span");
    move_to(p,-3000,0,-3800,180000,0);tap(FIRE,1);steps(30);
    let z= -1;
    while z<=1 {
        let x= -2;
        while x<=2 {check(!load8(site(x,3,z)),"the second support drops the middle five metres");x=x+1;}
        z=z+1;
    }
    navigate_to(10201+cell(6,0));
    check(load64(route+(10201+cell(-6,0))*8) && !load64(route+(10201+cell(0,0))*8),
        "bots reroute around the hole via the balconies");
    setup(DUEL,0);move_to(p,11500,4000,11400,0,0);steps(240);
    check(game_grounded(q) && game_y(q)==vault_deck_y && game_z(q)>0,"wizard chases across the gallery");
    setup(SURVIVAL,0);spawn_in=5000;
    let spider=add_mob(0,0,0,SPIDER);move_to(p,0,vault_deck_y,0,0,0);
    steps(600);
    check(game_y(spider)==vault_deck_y && health(p)<100,"a spider directly underneath takes the stairs and attacks");
}
fn vault_checks() {
    arena_id=VAULT;versus(0);
    vault_floor_checks();versus(0);
    let p=self();let q=actor(1);let count=piece_count;
    check(!see(p,q) && load8(site(0,1,5))==BRICK && load8(site(0,1,-5))==BRICK,
        "both spawn courts are screened");
    check(!clearance(0,7800,0,320,1700) && !clearance(vault_bound,0,0,320,1700) &&
        !put_cell(6,1,10,WOOD) && !put_cell(18,0,0,WOOD),"the stairs and walls enclose play and building");
    check(scenery_hit(0,1500,10000,0,10000,0)<=1000000 && !last_cell,"shots stop at the permanent roof");
    check(scenery_hit(16000,1500,0,5000,0,0)<=1000000 && !last_cell,"shots stop at the perimeter");
    let side= -1;
    while side<=1 {
        check(direct_path(side*4000,9000,0,-18000) && direct_path(side*16000,14000,0,-28000),
            "open gate and outside route connect both ends");
        side=side+2;
    }
    tap(FIRE,1);steps(29);
    check(piece_count==count-1 && !load8(site(0,1,5)) && load8(site(0,0,5)) && load8(site(0,2,5)) &&
        load8(occupied+cell(0,5)) && !see(p,q) && rubble_next,"tap opens a single window and leaves a sill");
    tap(FIRE,1);steps(50);
    check(see(p,q) && !load8(site(0,1,-5)) && piece_count==count-2,"second spell goes through the first hole");
    tap(FIRE,1);steps(75);
    check(health(q)==65,"third spell hits the other player through both windows");
    run_action(1,0,112);
    check(game_z(p)>5500,"a low sill still stops a walking player");
    versus(0);run_action(FIRE,1,60);run_action(0,0,30);
    check(!load8(occupied+cell(0,5)) && !load8(site(0,0,5)) && !load8(site(0,1,5)) &&
        load8(site(2,1,5)) && !crater_cells,"one-second charge turns a screen into a doorway");
    navigate(0,0);
    check(load64(route+cell(0,6)*8)==cell(0,5),"pathfinding uses the new opening");
    run_action(1,0,112);check(game_z(p)<4000,"walk through a charged breach");
    reset_round();
    check(piece_count==count && !see(p,q) && !rubble_next,"next round restores the wall and clears debris");
    setup(DUEL,0);steps(320);
    check(health(p)<100,"solo bot takes a doorway and lands a hit");
    let id=SURVIVAL;
    while id<=ROYALE {
        humans=8;rules=id;party_builds=0;restart(235);
        let i=0;
        while i<8 {
            let a=actor(i);
            check(clearance(game_x(a),game_y(a),game_z(a),load64(a+24),load64(a+32)),"maximum roster spawns clear");
            if id==ROYALE {check(game_y(a)==i%2*vault_deck_y,"royale alternates spawn levels");}
            i=i+1;
        }
        if id==SURVIVAL {
            let mob=spawn_enemy();
            check(mob && !game_y(mob) && clearance(game_x(mob),0,game_z(mob),390,2200),
                "enemies enter on the floor inside the arena");
        }
        if id==ROYALE {check(ring==24500,"ring fits the smaller room");}
        id=id+1;
    }
    arena_id=COURTYARD;setup(DUEL,0);
}
