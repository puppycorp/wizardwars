// Comprehensive Capture the Flag checks: rosters, spawns, LoS pickup,
// capture rules, own-flag-away gating, toss/catch, Blink/Flight/Veil/Frost/
// Wand Stun/Disarm/kill flag drops, auto-return, Vault bridge collapse
// dropping a flag, win/OT rules, respawn, leaver bot takeover, CLI and menu.
fn ctf_setup(arena,size) {
    arena_id=arena;rules=CTF;humans=size;local_id=0;build=0;
    party_builds=0;
    let i=0;
    while i<size {party_builds=party_builds|((i%3)<<(2*i));i=i+1;}
    mode=PLAY;bytes_fill(commands,0,max_players*40);
    restart(235);
}
fn ctf_idle_step(n) {
    let k=0;
    while k<n {
        let i=0;
        while i<humans {write_command(command(i),0,0,0,0,0);i=i+1;}
        step_pair();
        k=k+1;
    }
}
fn ctf_clear_others(keep_a,keep_b) {
    let i=0;let n=ctf_roster();
    while i<n {
        if i!=keep_a && i!=keep_b {
            let side=team(actor(i));
            move_to(actor(i),side*8000,0,ctf_spawn_z(side),0,0);
        }
        i=i+1;
    }
}
fn ctf_checks() {
    // 1. Rosters, alternating teams, bot backfill and clear spawns in Courtyard and Vault.
    let ai=0;
    while ai<=1 {
        let arena=COURTYARD;if ai {arena=VAULT;}
        let si=0;
        while si<5 {
            let count=1;
            if si==1 {count=2;}
            else if si==2 {count=6;}
            else if si==3 {count=8;}
            else if si==4 {count=10;}
            ctf_setup(arena,count);
            let want=6;
            if count==8 {want=8;}
            if count==10 {want=10;}
            check(ctf_roster()==want,"CTF bot backfill size");
            let i=0;
            while i<want {
                let p=actor(i);
                check(living(p) && team(p)==(i%2+1),"CTF alternating teams");
                check(clearance(game_x(p),game_y(p),game_z(p),load64(p+24),load64(p+32)),"CTF clear spawn");
                i=i+1;
            }
            check(load64(flag_at(0)+FLAG_STATE)==FLAG_HOME && load64(flag_at(0)+FLAG_Z)==ctf_base_z(1),
                "Blue flag starts home on pedestal");
            check(load64(flag_at(1)+FLAG_STATE)==FLAG_HOME && load64(flag_at(1)+FLAG_Z)==ctf_base_z(2),
                "Red flag starts home on pedestal");
            si=si+1;
        }
        ai=ai+1;
    }

    // 2. Pickup blocked through intact Vault wall, succeeds with clear LoS,
    //    capture blocked when own flag is away, succeeds once own flag returns.
    ctf_setup(VAULT,6);
    let p0=actor(0);let p1=actor(1);let p2=actor(2);let p3=actor(3);
    ctf_clear_others(0,1);
    let bz1=ctf_base_z(1);let bz2=ctf_base_z(2);
    // Place p0 just behind the intact north brick screen at z=-5 while red flag is moved behind it at z=-6.
    // Wait: test actual pedestal pickup blocked by wall by building a brick between p0 and the flag.
    put_cell(0,0,-16,BRICK);put_cell(0,1,-16,BRICK);put_cell(0,2,-16,BRICK);rebuild();
    move_to(p0,0,0,-15200,0,0);
    ctf_idle_step(1);
    check(ctf_carrying(p0)== -1 && load64(flag_at(1)+FLAG_STATE)==FLAG_HOME,"wall blocks flag pickup");
    // Open the brick and pick up cleanly.
    store8(site(0,0,-16)+1,0);store8(site(0,1,-16)+1,0);store8(site(0,2,-16)+1,0);rebuild();
    move_to(p0,0,0,bz2+600,0,0);
    ctf_idle_step(1);
    check(ctf_carrying(p0)==1 && load64(flag_at(1)+FLAG_STATE)==FLAG_CARRIED,"clear LoS picks up red flag");
    // Own flag taken by p1 -> capture must stay blocked.
    move_to(p1,0,0,bz1-600,180000,0);
    ctf_idle_step(1);
    check(ctf_carrying(p1)==0,"enemy picks up blue flag");
    move_to(p0,0,0,bz1,0,0);
    ctf_idle_step(1);
    check(score_a==0 && ctf_carrying(p0)==1,"cannot capture while own flag is away");
    // Return blue flag by moving carrier clear of p0, eliminating p1, and having p2 touch dropped flag.
    move_to(p1,0,0,10000,180000,0);
    hurt_player(p1,p0,500);ctf_idle_step(1);
    check(ctf_carrying(p1)== -1 && load64(flag_at(0)+FLAG_STATE)==FLAG_DROPPED,"killing carrier drops flag");
    move_to(p2,load64(flag_at(0)+FLAG_X),load64(flag_at(0)+FLAG_Y),load64(flag_at(0)+FLAG_Z),0,0);
    ctf_idle_step(1);
    check(load64(flag_at(0)+FLAG_STATE)==FLAG_HOME,"teammate touch returns dropped flag");
    // Now p0 is still at blue base with red flag -> scores immediately while brick removal persists!
    ctf_idle_step(1);
    check(score_a==1 && ctf_carrying(p0)== -1 && load64(flag_at(1)+FLAG_STATE)==FLAG_HOME,"capture scores and resets flag");
    check(!load8(site(0,0,-16)),"arena destruction persists after capture");

    // 3. Toss with G (DROP) grants self-grace and forward arc; ally can catch.
    ctf_setup(COURTYARD,6);
    p0=actor(0);p2=actor(2);
    bz1=ctf_base_z(1);bz2=ctf_base_z(2);
    ctf_clear_others(0,2);
    move_to(p0,0,0,bz2,0,0);
    ctf_idle_step(1);
    check(ctf_carrying(p0)==1,"courtyard pickup before toss");
    set_angles(p0,0,0);
    write_command(command(0),0,DROP,0,0,0);
    write_command(command(2),0,0,0,0,0);
    step_pair();
    check(ctf_carrying(p0)== -1 && load64(flag_at(1)+FLAG_STATE)==FLAG_DROPPED &&
        load64(flag_at(1)+FLAG_GRACE)>0 && load64(flag_at(1)+FLAG_GRACE_SEAT)==0,"G tosses flag with self-grace");
    let tx0=load64(flag_at(1)+FLAG_Z);
    ctf_idle_step(1);
    check(load64(flag_at(1)+FLAG_Z)<tx0 && ctf_carrying(p0)== -1,"tossed flag flies forward and respects grace");
    move_to(p2,load64(flag_at(1)+FLAG_X),0,load64(flag_at(1)+FLAG_Z),0,0);
    ctf_idle_step(1);
    check(ctf_carrying(p2)==1,"ally catches tossed flag");

    // 4. Blink drops flag, Flight drops flag, Veil cannot hide carrier.
    move_to(p0,8000,0,ctf_spawn_z(1),0,0);
    equip(p2,3);set_mana(p2,10000);
    write_command(command(2),0,FIRE,0,0,3);
    step_pair();
    check(ctf_carrying(p2)== -1 && load64(flag_at(1)+FLAG_STATE)==FLAG_DROPPED,"Blink drops the flag");
    // Re-pick with p1? Wait p1 is enemy; pick with p0 (blue) after clearing grace.
    ctf_idle_step(20);
    ctf_setup(COURTYARD,6);
    p1=actor(1); // Tempest: slot 4 = Flight, slot 5 = Veil
    check(load64(bag(p1,4))==FLIGHT && load64(bag(p1,5))==VEIL,"p1 has Flight and Veil");
    bz1=ctf_base_z(1);
    ctf_clear_others(0,1);
    move_to(p1,0,0,bz1,180000,0);
    ctf_idle_step(1);
    check(ctf_carrying(p1)==0,"Tempest picks up blue flag");
    // Veil cannot conceal carrier.
    write_command(command(1),FIRE,FIRE,0,0,5);
    step_pair();
    check(!load64(p1+HIDDEN) && ctf_carrying(p1)==0,"Veil cannot hide flag carrier");
    // Flight drops flag.
    write_command(command(1),FIRE,FIRE,0,0,4);
    step_pair();
    check(ctf_carrying(p1)== -1 && load64(flag_at(0)+FLAG_STATE)==FLAG_DROPPED,"Flight drops the flag");

    // 5. Frost, Wand Stun, Wand Disarm drop the flag; untouched flag auto-returns after 900 ticks.
    ctf_setup(COURTYARD,6);
    p0=actor(0);p1=actor(1);bz2=ctf_base_z(2);
    ctf_clear_others(0,3);
    move_to(actor(3),0,0,bz2+3700,0,0);
    move_to(p0,0,0,bz2,0,0);ctf_idle_step(1);
    let hits=0;
    while hits<2 {
        write_command(command(3),0,FIRE,0,0,4);step_pair();ctf_idle_step(21);
        hits=hits+1;
        check(chill(p0)==360*hits && ctf_carrying(p0)==1,"partial Frost leaves the flag in the carrier's hands");
    }
    write_command(command(3),0,FIRE,0,0,4);step_pair();ctf_idle_step(7);
    check(frozen(p0) && ctf_carrying(p0)== -1 && load64(flag_at(1)+FLAG_STATE)==FLAG_DROPPED,
        "the third Frost bolt freezes the carrier and drops the flag");
    ctf_clear_others(0,1);
    move_to(p0,8000,0,ctf_spawn_z(1),0,0);
    ctf_idle_step(ctf_return_ticks+2);
    check(load64(flag_at(1)+FLAG_STATE)==FLAG_HOME,"dropped flag auto-returns after 15 s");
    move_to(p0,0,0,bz2,0,0);ctf_idle_step(1);
    check(ctf_carrying(p0)==1 && wand_impact(p0,0,0,610) && ctf_carrying(p0)== -1,"Wand stun drops flag");
    move_to(p0,8000,0,ctf_spawn_z(1),0,0);
    ctf_idle_step(ctf_return_ticks+2);
    check(load64(flag_at(1)+FLAG_STATE)==FLAG_HOME,"stun-dropped flag auto-returns");
    move_to(p0,0,0,bz2,0,0);ctf_idle_step(1);
    check(ctf_carrying(p0)==1,"pickup before disarm");
    move_to(p1,0,0,bz2-3000,180000,0);
    set_angles(p1,180000,0);
    write_command(command(1),0,RELOAD,0,0,6);
    step_pair();
    ctf_idle_step(12);
    check(ctf_carrying(p0)== -1 && load64(flag_at(1)+FLAG_STATE)==FLAG_DROPPED,"Wand disarm drops flag");

    // 6. Vault bridge collapse drops a resting flag into the hall below.
    ctf_setup(VAULT,6);
    p0=actor(0);p3=actor(3);
    ctf_clear_others(0,3);
    move_to(p0,0,0,ctf_base_z(2),0,0);ctf_idle_step(1);
    check(ctf_carrying(p0)==1,"pickup before bridge drop");
    move_to(p0,2000,vault_deck_y,0,0,0);
    check(ctf_drop_flag(p0,0),"drop flag onto upper bridge");
    move_to(p0,8000,0,ctf_spawn_z(1),0,0);
    check(ctf_carrying(p0)== -1 && load64(flag_at(1)+FLAG_Y)>=vault_deck_y,"flag rests on upper bridge");
    ctf_idle_step(45);
    let fy_bridge=load64(flag_at(1)+FLAG_Y);
    check(fy_bridge==vault_deck_y,"dropped flag settles on bridge deck");
    pillar_hit(pillar(0),3000,1500,1000,100);
    ctf_idle_step(65);
    check(!load8(site(2,3,0)) && load64(flag_at(1)+FLAG_Y)==0,"bridge collapse drops flag to hall floor");
    move_to(p3,load64(flag_at(1)+FLAG_X),0,load64(flag_at(1)+FLAG_Z),0,0);
    ctf_idle_step(1);
    check(load64(flag_at(1)+FLAG_STATE)==FLAG_HOME,"fallen flag can still be returned from hall");

    // 7. Three captures win; 5:00 tie triggers Overtime and sudden-death capture wins.
    ctf_setup(COURTYARD,6);
    p0=actor(0);bz1=ctf_base_z(1);bz2=ctf_base_z(2);
    ctf_clear_others(0,1);
    let cap=0;
    while cap<3 {
        move_to(p0,0,0,bz2,0,0);ctf_idle_step(1);
        move_to(p0,0,0,bz1,0,0);ctf_idle_step(1);
        cap=cap+1;
    }
    check(score_a==3 && result==1,"third capture wins CTF");

    ctf_setup(COURTYARD,6);
    p0=actor(0);bz1=ctf_base_z(1);bz2=ctf_base_z(2);
    ctf_clear_others(0,1);
    score_a=1;score_b=1;tick=ctf_limit-1;
    ctf_idle_step(1);
    check(!result && ctf_banner_kind==5,"tie at 5:00 enters sudden-death overtime");
    move_to(p0,0,0,bz2,0,0);ctf_idle_step(1);
    move_to(p0,0,0,bz1,0,0);ctf_idle_step(1);
    check(score_a==2 && result==1,"overtime capture wins immediately");

    // 8. Respawn timer (270 ticks) restores health/mana and preserves KILLS;
    //    leave_turn converts departed human to bot without ending match.
    ctf_setup(VAULT,2);
    p0=actor(0);p1=actor(1);
    store64(p0+KILLS,4);set_mana(p0,100);
    hurt_player(p0,p1,500);
    check(!living(p0) && actor_respawn(0)==270,"CTF sets 270-tick respawn");
    ctf_idle_step(269);
    check(!living(p0),"still waiting before respawn tick");
    ctf_idle_step(1);
    check(living(p0) && health(p0)==load64(p0+MAX_HP) && mana(p0)==10000 && load64(p0+KILLS)==4,
        "respawn restores vitals and preserves kills");
    leave_turn(1);
    check(!player_present(1) && living(actor(1)) && !result,"leaver becomes bot in CTF");

    // 9. CLI parser and menu V + 5 + M selection.
    check(parse_rules("ctf")==CTF,"parse ctf mode argument");
    let e=alloc(128);bytes_fill(e,0,128);
    setup(DUEL,0);mode=MENU;clock=game_clock(60,8);arena_id=COURTYARD;
    event(e,GUI_KEY_DOWN,25,0);event(e,GUI_KEY_DOWN,34,0);
    check(rules==CTF && mode==MENU,"V + 5 selects CTF in menu");
    event(e,GUI_KEY_DOWN,16,0);
    check(arena_id==VAULT && valid_arena(CTF,VAULT),"M switches CTF to The Vault");
    arena_id=COURTYARD;
}
