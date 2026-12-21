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
    collapse_checks();
    setup(DUEL,0);move_to(p,11500,4000,11400,0,0);steps(240);
    check(game_grounded(q) && game_y(q)==vault_deck_y && game_z(q)>0,"wizard chases across the gallery");
    setup(SURVIVAL,0);spawn_in=5000;
    let spider=add_mob(0,0,0,SPIDER);move_to(p,0,vault_deck_y,0,0,0);
    steps(600);
    check(game_y(spider)==vault_deck_y && health(p)<100,"a spider directly underneath takes the stairs and attacks");
}
fn collapse_checks() {
    versus(0);let p=self();let q=actor(1);
    move_to(p,3000,0,3800,0,0);move_to(q,2700,4000,0,0,0);
    let i=0;let left=512;
    while i<3 {
        tap(FIRE,1);steps(33);i=i+1;
        let m=fracture_shape(shapes,site(3,1,1));
        check(m && fracture_remaining(m)<left && fracture_reserve_left(pillar(0))==100-i*25 &&
            fracture_reserve_left(pillar(1))==100 && !loose_count && game_y(q)==4000,
            "each hit gouges one post and leaves the bridge standing");
        left=fracture_remaining(m);
    }
    tap(FIRE,1);steps(18);
    let due=fracture_deadline(pillar(0));
    check(due>tick && loose_count==12 && !slab_count && game_y(q)==4000 && floor_danger(q),
        "twelve bridge tiles warn the wizard before the post fails");
    steps(due-tick-1);
    check(load8(site(3,1,1)) && load8(site(3,3,0)) && !slab_count,"solid until the release tick");
    steps(1);
    check(!load8(site(3,1,1)) && load8(site(-3,1,-1)) && !load8(site(1,3,0)) &&
        load8(site(-1,3,0)) && slab_count==12 && !loose_count,"the first post releases only its unsupported span");
    steps(18);check(game_y(q)>0 && game_y(q)<4000 && slab_count,"floor and rider fall together");
    steps(53);check(game_grounded(q) && !game_y(q) && !slab_count && rubble_next,"debris breaks on landing");
    move_to(p,-3000,0,-3800,180000,0);
    run_action(FIRE,1,60);run_action(0,0,42);
    check(fracture_reserve_left(pillar(1))==50 && load8(site(-3,3,0)),"one charge cannot topple the post");
    run_action(FIRE,1,60);run_action(0,0,54);
    let z= -1;
    while z<=1 {
        let x= -4;
        while x<=4 {check(!load8(site(x,3,z)),"the second post drops the entire bridge");x=x+1;}
        check(load8(site(5,3,z)) && load8(site(-5,3,z)),"bridge joints leave the balconies intact");
        z=z+1;
    }
    navigate_to(10201+cell(6,0));
    check(load64(route+(10201+cell(-6,0))*8) && !load64(route+(10201+cell(0,0))*8),
        "bots reroute around the hole via the balconies");
    versus(0);move_to(p,13000,0,16800,0,0);move_to(q,12600,4000,12100,0,0);
    let loot=place_loot_at(14000,4000,12000,POTION);
    i=0;
    while i<5 {
        tap(FIRE,1);steps(33);i=i+1;
        check(fracture_reserve_left(pillar(2))==150-i*25 && !loose_count && game_y(q)==4000,
            "the stone pillar carries its balcony through five bolts");
    }
    tap(FIRE,1);steps(20);
    check(fracture_deadline(pillar(2))>tick && loose_count==30 && floor_danger(q) && !floor_danger(p),
        "the warning covers the floor over the column and spares the court");
    steps(36);
    check(slab_count==41 && game_y(q)<4000 && !load8(site(13,1,11)) &&
        !load8(site(14,3,13)) && !load8(site(11,6,9)) && load8(site(9,3,11)) &&
        load8(site(-13,1,11)) && load8(site(14,3,-13)) && load8(site(0,3,0)),
        "one column drops its gallery with the upper wall, sparing the other wings");
    steps(54);
    check(!slab_count && game_grounded(q) && !game_y(q) && !load64(loot+64),"wizard and loot land in the hall");
    reset_round();
    check(!loose_count && !slab_count && fracture_reserve_left(pillar(2))==150 &&
        load8(site(14,3,13)) && load8(site(11,6,9)),"round reset replaces pillar, gallery and wall");
    move_to(p,13000,0,16800,0,0);move_to(q,14000,0,8650,0,0);
    i=0;
    while i<3 {run_action(FIRE,1,60);run_action(0,0,35);i=i+1;}
    check(loose_count && floor_danger(q),"a charged hit warns anyone below too");
    let before=health(q);
    steps(67);
    check(health(q)<before && health(q)>=before-46 && !slab_count,"falling masonry wounds a player under the gallery");
    // Drop all six together. A second failure during the warning changes
    // which floor is safe. Every panel must live through the initial burst.
    reset_round();move_to(q,0,4000,0,0,0);
    i=2;
    while i<6 {
        let m=pillar(i);let c=fracture_member_site(m,0);
        pillar_hit(m,cx(c),1500,cz(c),150);i=i+1;
    }
    steps(9);
    check(loose_count==120 && !floor_danger(q) && !slab_count,"all four corners leave the bridge safe");
    pillar_hit(pillar(0),3000,1500,1000,100);pillar_hit(pillar(1),-3000,1500,-1000,100);
    steps(26);
    check(loose_count==147 && floor_danger(q) && !slab_count && game_y(q)==4000,
        "overlapping warnings include the whole bridge without moving the survivor");
    steps(1);
    check(slab_count==191 && !loose_count && !load8(site(0,3,0)) && load8(site(-5,3,0)),
        "simultaneous release preserves every section outside the small fragment pool");
    steps(65);
    check(!slab_count && game_grounded(q) && !game_y(q),"a full collapse settles");
    reset_round();move_to(p,3000,0,3800,0,0);
    make_item(bag(p,1),GRAVITY);tap(FIRE,1);
    check(fracture_reserve_left(pillar(0))==68 && !load64(p+GRAB) && load64(p+TOAST) &&
        load8(site(3,1,1))==PIER,"gravity strains the post without stealing a course");
    reset_round();move_to(p,3000,0,3800,0,0);
    make_item(bag(p,6),STAFF);equip(p,6);tap(0,13);steps(9);
    check(fracture_reserve_left(pillar(0))==68 && !load64(p+GRAB) && load64(p+TOAST) &&
        load8(site(3,1,1))==PIER,"levitation strains the post without stealing a course");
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
    let near=site(0,1,5);let far=site(0,1,-5);
    let port=fracture_shape(shapes,near);
    check(piece_count==count && port && fracture_remaining(port)>60 && fracture_remaining(port)<400 &&
        scenery_hit(0,eye(p),6600,0,0,-3000)>1000000 && load8(occupied+cell(0,5)) &&
        !see(p,q) && rubble_next,"tap bores a firing port and leaves a sill");
    check(scenery_hit(435,1120,6600,0,0,-3000)<=1000000 && last_cell==near &&
        scenery_radius(0,eye(p),6600,0,0,-3000,405)<=1000000 && last_cell==near,
        "an intact corner and the lip still stop glancing shots and large fireballs");
    let outline=mix_record(0,port,64);
    tap(FIRE,1);steps(50);
    check(see(p,q) && fracture_shape(shapes,far) && piece_count==count && mix_record(0,port,64)==outline &&
        mix_record(0,fracture_shape(shapes,far),64)!=outline,"second spell crosses the original port and tears a different outline");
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
    check(piece_count==count && !see(p,q) && !rubble_next && !fracture_shape(shapes,near),
        "next round restores the wall and clears debris");
    breach_checks();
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

fn breach_checks() {
    versus(0);let p=self();let q=actor(1);
    // Hit the mortar joint. The opening must straddle the original metre
    // boundary and grow on one side when the next bolt hits the edge.
    move_to(p,500,0,9500,0,0);tap(FIRE,1);steps(39);
    let a=site(0,1,5);let b=site(1,1,5);
    let ma=fracture_shape(shapes,a);let mb=fracture_shape(shapes,b);
    check(ma && mb && scenery_hit(500,1500,6500,0,0,-3000)>1000000 &&
        scenery_hit(0,1500,6500,0,0,-3000)<=1000000 && last_cell==a,"one cut crosses the joint");
    let right=mix_record(0,mb,64);let left=fracture_remaining(ma);let state=checksum();
    store8(ma,load8(ma)^4);check(checksum()!=state,"the exact cut is in peer checksums");store8(ma,load8(ma)^4);
    move_to(p,-130,0,9500,0,0);tap(FIRE,1);steps(39);
    check(fracture_remaining(ma)<left && mix_record(0,mb,64)==right &&
        scenery_hit(500,1500,6500,0,0,-3000)>1000000 && scenery_hit(-130,1500,6500,0,0,-3000)>1000000,
        "hitting the left lip widens the hole without regenerating the right");
    // Exhaust the shared budget with the existing wall, then hit the
    // paving elsewhere. Only the newly hit stone may break off whole.
    let limit=detail_budget;detail_budget=detail_used;
    carve_ground(0,0,12500,0);rebuild();
    check(detail_used==detail_budget && !paver_count && ground_y(0,12500)== -ledge &&
        fracture_shape(shapes,b)==mb && mix_record(0,mb,64)==right,
        "running out of detail preserves prior cuts and a collision floor");
    detail_budget=limit;
    put_cell(0,1,5,ROCK);rebuild();
    check(!fracture_shape(shapes,a) && scenery_hit(-130,1500,6500,0,0,-3000)<=1000000 && last_cell==a,
        "a replacement has no stale damage");
    versus(0);move_to(p,6000,4000,1500,0,-45000);tap(FIRE,1);steps(35);
    check(fracture_shape(shapes,site(5,3,0)) && fracture_shape(shapes,site(7,3,0)) &&
        scenery_hit(6000,5100,0,0,-2600,0)>1000000 && scenery_hit(5100,5100,0,0,-2600,0)<=1000000,
        "balcony keeps load-bearing, individually clipped edges");
    versus(0);move_to(p,0,0,9000,0,-45000);tap(FIRE,1);steps(38);
    check(paver_count && ground_y(0,7500)<0 && !ground_y(550,7500),"a floor seam breaks at the aim point");
    run_action(1,0,23);check(game_z(p)<7000,"walk out of the chipped paving");
    reset_round();check(!paver_count && !crater_cells && !ground_y(0,7500),"a fresh round repairs the floor");
    versus(0);move_to(p,6000,0,16600,0,0);tap(FIRE,1);steps(44);
    check(torn_steps && vault_tread(6000,11300,80)<1400 && vault_tread(5200,11300,80)==1750 &&
        load8(occupied+cell(6,12)) && !load8(occupied+cell(5,12)),"a broken tread redirects traffic to the surviving side");
    move_to(p,5000,0,15600,0,0);run_action(1,0,100);
    check(game_y(p)==4000 && game_grounded(p),"climb the intact edge of a shot stair");
    reset_round();check(!torn_steps && !detail_used && vault_tread(6000,11300,80)==1750,"stairs reset");
    // A dense crossfire exercises the spatial lookup against the full
    // collision list, including contact ties on the edge of two sites.
    let i=0;
    while i<10 {
        blast_pieces(i*1150-5500,1375,5500,2000,1,0,0,-435,0);
        carve_ground(350*i,0,9000,i*4);i=i+1;
    }
    rebuild();
    i=0;
    while i<160 {
        let x=(i*3729)%18000-9000;let z=2500+(i*529)%11000;
        let y=500+(i*811)%4000;let dx=i*21-2100;let dz= -2400-i*14;
        let radius=i%7*51;
        let at=scenery_radius(x,y,z,dx,-2150,dz,radius);let c=last_cell;
        detail_enabled=0;
        let full=scenery_radius(x,y,z,dx,-2150,dz,radius);
        detail_enabled=1;
        check(at==full && last_cell==c,"indexed contact agrees with full scan including owner");
        i=i+1;
    }
}
