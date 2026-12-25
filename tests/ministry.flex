// Verification for The Ministry: sculpted 9-wing two-storey palace (95m x 95m x 16m).

fn ministry_break_pillar(idx) {
    let m=pillar(idx);
    let foot=fracture_member_site(m,0);
    pillar_hit(m,cx(foot),cy(foot)+500,cz(foot),200);
    check(!fracture_reserve_left(m) && fracture_deadline(m)>=0,"Ministry pillar armed for collapse");
    let wait=0;
    while fracture_deadline(m)!= -2 && wait<45 {
        tick=tick+1;pillar_tick();
        if dirty {rebuild();}
        wait=wait+1;
    }
    check(fracture_deadline(m)== -2,"Ministry pillar released");
}

fn ministry_reachable(goal_idx,label) {
    check(load64(route+goal_idx*8)!=0,label);
}

fn ministry_checks() {
    arena_id=MINISTRY;
    // 1. Structural integrity, capacity, non-rectangular perimeter, 8 staircases and 16 pillars.
    setup(DUEL,0);
    check(indoor_arena() && vault_upstairs && vault_supports && pillar_count==16 && stair_flights==8,
        "Ministry initializes two-storey arena with 16 pillars and 8 staircases");
    check(vault_bound==47500 && vault_depth==47500 && vault_height==16000,
        "Ministry uses 95m x 95m x 16m bounds");
    check(piece_count>3000 && piece_count<8192,"Ministry piece count fits capacity");
    check(!slab_count,"No Ministry tile falls on initial rebuild");

    // Sculpted non-rectangular perimeter checks.
    check(!ministry_inside(45,45) && !ministry_inside(42,30) && !ministry_inside(30,42),
        "Ministry exterior corner voids carved out");
    check(load8(occupied+cell(45,45))==1 && ministry_inside(46,0) && ministry_inside(0,46),
        "Exterior voids marked occupied while apses stay open");

    // Four inner staircases at x=±13000, z=±(24500..32500) and four outer at x=±27000, z=±(8500..16500).
    let sx= -13000;
    while sx<=13000 {
        check(vault_tread(sx,32000,320)==500 && vault_tread(sx,24500,320)==4000,
            "South inner Ministry staircase climbs to 4m");
        check(vault_tread(sx,-32000,320)==500 && vault_tread(sx,-24500,320)==4000,
            "North inner Ministry staircase climbs to 4m");
        sx=sx+26000;
    }
    sx= -27000;
    while sx<=27000 {
        check(vault_tread(sx,16000,320)==500 && vault_tread(sx,8500,320)==4000,
            "South outer Ministry staircase climbs to 4m");
        check(vault_tread(sx,-16000,320)==500 && vault_tread(sx,-8500,320)==4000,
            "North outer Ministry staircase climbs to 4m");
        sx=sx+54000;
    }

    // Full BFS reachability across all 9 ground rooms and upper decks.
    navigate_to(cell(0,37));
    ministry_reachable(cell(0,7),"Zone 0 Central Rotunda reachable");
    ministry_reachable(cell(-33,3),"Zone 1 West Courtroom Duel Pit reachable");
    ministry_reachable(cell(33,-3),"Zone 2 East Mysteries Time-Room reachable");
    ministry_reachable(cell(-20,-30),"Zone 3 NW Audit Chamber reachable");
    ministry_reachable(cell(-32,30),"Zone 4 SW Auror Strongroom reachable");
    ministry_reachable(cell(32,-30),"Zone 5 NE Arcane Library reachable");
    ministry_reachable(cell(19,27),"Zone 6 SE Crystal Conservatory reachable");
    ministry_reachable(cell(0,-37),"Zone 7 North Sanctum reachable");
    ministry_reachable(cell(0,37),"Zone 8 South Sanctum reachable");
    ministry_reachable(10201+cell(9,9),"Upper Octagonal Ring reachable");
    ministry_reachable(10201+cell(0,21),"South Sky-Viaduct reachable");
    ministry_reachable(10201+cell(0,-21),"North Sky-Viaduct reachable");
    ministry_reachable(10201+cell(-38,12),"West Courtroom upper gallery reachable");
    ministry_reachable(10201+cell(-43,0),"West Judge's Balcony reachable");
    ministry_reachable(10201+cell(38,12),"East Mysteries upper loft reachable");
    ministry_reachable(10201+cell(43,0),"East Observatory Balcony reachable");
    ministry_reachable(10201+cell(-32,-29),"NW Executive Suite reachable");
    ministry_reachable(10201+cell(-32,29),"SW Warden's Bastion reachable");
    ministry_reachable(10201+cell(32,-29),"NE Restricted Library Loft reachable");
    ministry_reachable(10201+cell(32,29),"SE Hanging Garden Terrace reachable");

    // Landmarks & Duel spawns.
    check(load8(site(0,0,0))==ROCK && load8(site(0,2,0))==ROCK && load8(site(3,0,0))==WATER,
        "Grand central Fountain plinth and 9x9 basin present");
    check(load8(site(33,0,0))==ROCK && load8(site(33,1,0))==ROCK,
        "East Mysteries Astrolabe pedestal present");
    check(clearance(game_x(actor(0)),game_y(actor(0)),game_z(actor(0)),320,1800) &&
        clearance(game_x(actor(1)),game_y(actor(1)),game_z(actor(1)),320,1800),
        "Ministry Duel spawns clear");

    // Every stocked loot pickup must have clear headroom and body clearance.
    let li=0;let loot_seen=0;
    while li<loot_max {
        let d=pickup(li);
        if load64(d) {
            loot_seen=loot_seen+1;
            check(clearance(load64(d+48),load64(d+64),load64(d+56),200,1200),
                "Ministry loot pickup clear of walls and pillars");
        }
        li=li+1;
    }
    check(loot_seen>=20,"Ministry stocks loot across all wings");

    // 2. Collapse East half of South Sky-Viaduct without dropping West half or North Viaduct.
    ministry_break_pillar(0);
    let east_slabs=slab_count;
    check(east_slabs>=30,"Breaking Ministry pillar 0 drops East half of South Viaduct");
    check(!load8(site(5,3,21)) && load8(site(-5,3,21))==BRIDGE && load8(site(5,3,-21))==BRIDGE,
        "West half and North Viaduct survive East pier collapse");
    ministry_break_pillar(1);
    check(slab_count>east_slabs && !load8(site(-5,3,21)) && load8(site(5,3,-21))==BRIDGE,
        "Breaking pillar 1 drops rest of South Viaduct while North stands");

    // 3. Collapse West Courtroom Gallery (pillar 4) independently.
    setup(DUEL,0);
    ministry_break_pillar(4);
    check(slab_count>=25 && !load8(site(-38,3,-12)) && load8(site(-38,3,12))==DECK,
        "Breaking pillar 4 drops NW Courtroom Gallery independently");

    // 4. Collapse East Mysteries Loft (pillar 6) independently.
    setup(DUEL,0);
    ministry_break_pillar(6);
    check(slab_count>=25 && !load8(site(38,3,-12)) && load8(site(38,3,12))==DECK,
        "Breaking pillar 6 drops NE Mysteries Loft independently");

    // 5. Collapse all four outer corner suites & their upper walls independently.
    setup(DUEL,0);
    ministry_break_pillar(8);
    check(slab_count>=25 && !load8(site(-32,3,-29)) && !load8(site(-26,4,-28)) && load8(site(-32,3,29))==DECK,
        "Breaking pillar 8 drops NW Executive Suite and walls independently");

    setup(DUEL,0);
    ministry_break_pillar(10);
    check(slab_count>=25 && !load8(site(-32,3,29)) && !load8(site(-26,4,28)) && load8(site(32,3,29))==DECK,
        "Breaking pillar 10 drops SW Warden's Bastion and walls independently");

    setup(DUEL,0);
    ministry_break_pillar(12);
    check(slab_count>=25 && !load8(site(32,3,-29)) && !load8(site(26,4,-30)) && load8(site(32,3,29))==DECK,
        "Breaking pillar 12 drops NE Restricted Library Loft and walls independently");

    setup(DUEL,0);
    ministry_break_pillar(14);
    check(slab_count>=25 && !load8(site(32,3,29)) && !load8(site(26,4,29)) && load8(site(-32,3,-29))==DECK,
        "Breaking pillar 14 drops SE Hanging Garden Terrace and walls independently");

    // 6. All 16 pillars release cleanly and collapse a major section.
    let i=0;
    while i<16 {
        setup(DUEL,0);
        ministry_break_pillar(i);
        check(slab_count>=25,"Every Ministry pillar collapses a major section");
        i=i+1;
    }

    // 7. All supported modes initialize cleanly on 9-wing Ministry.
    rules=SURVIVAL;humans=1;restart(235);
    check(clearance(game_x(self()),game_y(self()),game_z(self()),320,1800),"Ministry Survival spawn clear");
    rules=SANDBOX;humans=1;restart(235);
    check(clearance(game_x(self()),game_y(self()),game_z(self()),320,1800),"Ministry Sandbox spawn clear");
    rules=ROYALE;humans=1;restart(235);
    check(ring==66000,"Ministry Battle Royale ring initialized");
    i=0;
    while i<8 {
        let p=actor(i);
        check(clearance(game_x(p),game_y(p),game_z(p),320,1800),"Ministry Royale spawn clear");
        i=i+1;
    }
    rules=CTF;humans=1;restart(235);
    check(ctf_base_z(1)==42000 && ctf_base_z(2)== -42000,"Ministry CTF 84m flag span");
    check(load64(flag_at(0)+FLAG_STATE)==FLAG_HOME && load64(flag_at(1)+FLAG_STATE)==FLAG_HOME,
        "Ministry CTF flags start home");
    let runner=actor(0);
    game_place(runner,0,ground_y(0,-42000),-42000);bounds(runner);
    step_pair();
    check(ctf_carrying(runner)==1,"Ministry CTF pickup works across 84m span");
    arena_id=COURTYARD;setup(DUEL,0);
}
