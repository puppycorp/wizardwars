// Verify Dungeon floor layouts, connectivity, depth scaling, bosses,
// Dungeon Shrine progression, co-op revivals and multi-floor descent.
fn dungeon_clear_foes() {
    let i=humans;
    while i<max_fighters {
        if living(actor(i)) {set_health(actor(i),0);}
        i=i+1;
    }
    dungeon_reserve=0;alive=enemies_left();
}
fn dungeon_checks() {
    // Verify 20 seeds across 8-player layouts: relief, support, bounds, loot and reachability.
    rules=DUNGEON;humans=8;local_id=0;party_builds=0;mode=PLAY;
    let s=1;
    while s<=20 {
        restart(s);
        check(piece_count>=40 && piece_count<=1400,"dungeon obstacle budget");
        let min_y=0;let ci=0;
        while ci<10201 {
            let cy= -ledge*load8(terrain+ci);
            if cy<min_y {min_y=cy;}
            ci=ci+1;
        }
        check(crater_cells>100 && min_y<= -675,"dungeon floor has multi-elevation relief");
        let i=0;
        while i<piece_count {
            check(load8(piece(i)+3)>0,"dungeon structure supported");
            i=i+1;
        }
        i=0;
        while i<8 {
            let p=actor(i);
            check(fits(p,game_x(p),game_y(p),game_z(p),1800),"clear dungeon co-op spawn");
            i=i+1;
        }
        i=0;
        while i<loot_max {
            let d=pickup(i);
            if load64(d) {
                let lx=load64(d+48);let lz=load64(d+56);
                check(!load8(occupied+world_cell(lx,lz)) && !(dungeon_biome==2 && ground_y(lx,lz)<= -7*ledge),
                    "accessible dungeon pickup");
            }
            i=i+1;
        }
        navigate(0,dungeon_gate_z);
        i=0;
        while i<max_fighters {
            let q=actor(i);
            if living(q) {
                check(load64(route+world_cell(game_x(q),game_z(q))*8)>0,"reachable dungeon chamber");
            }
            i=i+1;
        }
        let hash=checksum();restart(s);check(hash==checksum(),"deterministic dungeon floor");
        s=s+1;
    }

    // Verify all 6 normal archetypes cycle without repeats + textured Boss Floors 3 & 6 + magma & cliff BFS.
    restart(7);
    let seen=0;let prev_layout= -1;let f=1;
    while f<=8 {
        if dungeon_boss==0 {
            check(dungeon_layout>=0 && dungeon_layout<6,"normal floor selects valid archetype");
            check(dungeon_layout!=prev_layout,"consecutive normal floors do not repeat");
            seen=seen|(1<<dungeon_layout);
            prev_layout=dungeon_layout;
        }else if dungeon_boss==1 {
            check(dungeon_layout==6 && crater_cells>80,"boss 1 uses tiered Crypt Regent arena");
        }else {
            check(dungeon_layout==7 && crater_cells>100,"boss 2 uses tiered Hollow Throne arena");
        }
        navigate(0,dungeon_gate_z);
        let cz= -24;
        while cz<=24 {
            let cx= -24;
            while cx<=24 {
                let cell=world_cell(cx*1000,cz*1000);
                let d=load8(terrain+cell);
                if !load8(occupied+cell) && !(dungeon_biome==2 && d>=7) {
                    check(load64(route+cell*8)>0,"all walkable non-magma tiles reach gate");
                }
                cx=cx+2;
            }
            cz=cz+2;
        }
        dungeon_descend();
        f=f+1;
    }
    check(seen==63,"six normal dungeon archetypes appear before repeating");

    // Verify Sunken Nave BFS routes around sheer 3-ledge cliff wall instead of climbing straight up.
    let nave_s=1;let nave_found=0;
    while nave_s<=30 && !nave_found {
        restart(nave_s);
        if dungeon_layout==0 {nave_found=1;}
        nave_s=nave_s+1;
    }
    check(nave_found,"found Sunken Nave seed");
    navigate(12000,0);
    let pit_wall=world_cell(11000,0);
    let high_ledge=world_cell(12000,0);
    check(load64(route+pit_wall*8)!=high_ledge,"BFS never routes straight up a 3-ledge sheer cliff");

    // Verify Abyssal Keep depth-7 magma pits burn fighters standing in magma.
    setup(DUNGEON,0);restart(42);
    dungeon_descend();dungeon_descend();dungeon_descend();dungeon_descend();dungeon_descend();
    check(dungeon_floor==6 && dungeon_biome==2,"floor 6 enters Abyssal Keep");
    let mz= -25;let magma_found=0;
    while mz<=25 && !magma_found {
        let mx= -25;
        while mx<=25 && !magma_found {
            let cell=world_cell(mx*1000,mz*1000);
            if load8(terrain+cell)>=7 && !load8(occupied+cell) {
                magma_found=1;
                let hp_before=health(self());
                actor_protect(0,0);
                move_to(self(),mx*1000,-7*ledge,mz*1000,0,0);
                step_world();
                check(health(self())<hp_before,"Abyssal Keep depth-7 magma burns explorer");
            }
            mx=mx+1;
        }
        mz=mz+1;
    }
    check(magma_found,"Abyssal Keep floor has accessible magma test cell");

    // Verify depth scaling across floors 1..12, biomes, Obelisks, Regents and Hollow King.
    setup(DUNGEON,0);restart(42);
    let f1_total=alive+dungeon_reserve;
    let f1_hp=0;
    let i=humans;
    while i<max_fighters && !f1_hp {
        if living(actor(i)) && species(actor(i))!=TOWER {f1_hp=load64(actor(i)+MAX_HP);}
        i=i+1;
    }
    check(dungeon_floor==1 && dungeon_biome==0 && dungeon_boss==0 && f1_total==9,"floor 1 sunken crypt");
    let before=health(self());
    hurt_player(self(),actor(humans),10);
    let dmg1=before-health(self());

    dungeon_descend();
    let f2_total=alive+dungeon_reserve;
    let has_mage=0;
    i=humans;
    while i<max_fighters {
        if living(actor(i)) && species(actor(i))==WIZARD {has_mage=1;}
        i=i+1;
    }
    check(dungeon_floor==2 && f2_total>f1_total && has_mage && actor_immunity(0)==90,
        "floor 2 scales enemy count, adds enemy mages and grants descent immunity");
    actor_protect(0,0);set_health(self(),100);before=health(self());
    hurt_player(self(),actor(humans),10);
    check(before-health(self())>dmg1,"deeper floors deal stronger enemy damage");

    dungeon_descend();
    check(dungeon_floor==3 && dungeon_boss==1 && load64(actor(humans)+BOSS)==1 && living(actor(humans)),
        "floor 3 spawns the Crypt Regent");

    dungeon_descend();
    let has_tower=0;
    i=humans;
    while i<max_fighters {
        if living(actor(i)) && species(actor(i))==TOWER {has_tower=1;}
        i=i+1;
    }
    check(dungeon_floor==4 && dungeon_biome==1 && dungeon_boss==0 && has_tower,
        "floor 4 enters Frozen Catacombs with an Arcane Obelisk");

    dungeon_descend();
    dungeon_descend();
    check(dungeon_floor==6 && dungeon_biome==2 && dungeon_boss==2 && has_king() &&
        species(sovereign())==KING && health(sovereign())>3000,"floor 6 spawns the Hollow King");
    set_health(sovereign(),0);
    while !dungeon_cleared && tick<400 {step_world();}
    check(!result && dungeon_cleared && !dungeon_boss && king_fall==162,
        "defeating dungeon Hollow King unseals the descent gate");
    i=0;while i<humans {move_to(actor(i),0,ground_y(0,dungeon_gate_z),dungeon_gate_z,0,0);i=i+1;}
    steps(85);
    check(dungeon_floor==7 && dungeon_biome==2 && !dungeon_cleared,"descent after boss vault reaches floor 7");

    // Verify co-op XP, gold, Shrine upgrades, revival on clear, and leaver handling.
    rules=DUNGEON;humans=3;local_id=0;party_builds=0|(1<<2)|(2<<4);restart(77);
    let p0=actor(0);let p1=actor(1);let p2=actor(2);
    let foe=actor(humans);
    hurt_player(foe,p0,9999);
    check(load64(p0+GOLD)>25 && load64(p1+GOLD)>25 && load64(p0+XP)>load64(p1+XP),
        "dungeon kills share gold and XP with finisher bonus");
    gain_xp(p0,100,150);
    let e=gui_event();
    event(e,GUI_KEY_DOWN,5,0);check(market_open,"B opens Dungeon Shrine");
    event(e,GUI_KEY_DOWN,30,0);step_world();
    check(skill_rank(p0,1)==1 && !load64(p0+POINTS),"shrine upgrades spell");
    set_health(p0,50);
    let gold_before=load64(p0+GOLD);
    choice=29;step_world();
    check(health(p0)==90 && load64(p0+GOLD)==gold_before-40,"shrine Mend heals +40 HP");
    choice=27;step_world();
    check(load64(p0+HELMET) && load64(p0+GOLD)==gold_before-110,"shrine sells helmet");
    event(e,GUI_KEY_DOWN,5,0);check(!market_open,"B closes Dungeon Shrine");

    // Kill p1 (connected) and disconnect p2 (departed), then clear floor.
    set_health(p1,0);leave_turn(2);
    dungeon_clear_foes();step_world();
    check(dungeon_cleared && living(p1) && !living(p2) && !result,
        "clearing floor revives connected allies and skips leavers");
    let saved_kills=load64(p0+KILLS);let saved_gold=load64(p0+GOLD);
    let saved_lvl=load64(p0+LEVEL);let saved_bottles=load64(p0+BOTTLES);
    move_to(p0,0,ground_y(0,dungeon_gate_z),dungeon_gate_z,0,0);
    move_to(p1,0,ground_y(0,dungeon_gate_z),dungeon_gate_z,0,0);
    steps(85);
    check(dungeon_floor==2 && living(p0) && living(p1) && !living(p2) &&
        load64(p0+KILLS)==saved_kills && load64(p0+GOLD)==saved_gold &&
        load64(p0+LEVEL)==saved_lvl && skill_rank(p0,1)==1 &&
        load64(p0+HELMET) && load64(p0+BOTTLES)==saved_bottles+1,
        "descending preserves gear, upgrades, stats and grants a flask");

    // Full party wipe ends the dungeon run while preserving reached floor.
    set_health(p0,0);set_health(p1,0);step_world();
    check(result== -1 && dungeon_floor==2,"full party wipe ends run at current floor");

    // Verify CLI parser and menu selection for Dungeon mode.
    check(parse_rules("dungeon")==DUNGEON,"parse dungeon mode argument");
    setup(DUEL,0);mode=MENU;clock=game_clock(60,8);
    event(e,GUI_KEY_DOWN,25,0);event(e,GUI_KEY_DOWN,33,0);
    check(rules==DUNGEON && mode==MENU,"V + 4 selects Dungeon in menu");
}
