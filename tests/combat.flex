import "../game/desktop.flex";
import "fixtures.flex";
import "melee.flex";
import "cutting.flex";
import "firebolt.flex";
import "frost.flex";
import "vault.flex";
import "shield.flex";
import "stun.flex";
import "wand-duel.flex";

fn sword_gore_checks() {
    setup(SURVIVAL,0);spawn_in=5000;build_arena();
    let p=self();observed=p;equip(p,8);
    vr_alloc_hands();vr_set_hand_mode(0,2);vr_set_hand_mode(1,2);vr_bow_reset();
    let q=add_mob(0,0,-1650,TROLL);actor_set_health(seat(q),160);
    store64(vr_hand_pos+24,180);store64(vr_hand_pos+32,-200);store64(vr_hand_pos+40,-320);
    store64(vr_hand_basis+72,0);store64(vr_hand_basis+80,0);store64(vr_hand_basis+88,-1000000);
    store64(vr_hand_basis+120,0);store64(vr_hand_basis+128,1000000);store64(vr_hand_basis+136,0);
    vr_sword_poll(p,0);
    store64(vr_hand_pos+40,-380);
    let th=vr_sword_poll(p,0);
    check((th&RELOAD)!=0,"forward VR sword thrust triggers thrust form");
    game_input_sample(input,th);
    let ft=0;
    while ft<8 {
        store64(vr_hand_pos+40,-380-ft*35);
        let hb=vr_sword_poll(p,0);
        game_input_sample(input,hb);step_world();
        ft=ft+1;
    }
    check(health(q)<160 && (load64(q+IMPALE)&65535)>0 && stunned(q)>0 && !load64(q+SEVERED) &&
        !active_mark(q),"VR sword thrust impales and stuns without leaving a slash");
    let pre_rip=health(q);
    store64(vr_hand_pos+40,-560);vr_sword_poll(p,0);
    store64(vr_hand_pos+40,-520);vr_sword_poll(p,0);
    check(health(q)==pre_rip-18 && !load64(q+IMPALE),"pulling blade back rips extra damage from impaled orc");

    // Desktop thrust uses the same non-cutting form.
    vr_clear_hands();setup(SURVIVAL,0);spawn_in=5000;build_arena();
    p=self();observed=p;equip(p,8);set_angles(p,0,-2500);
    q=add_mob(0,0,-1450,TROLL);actor_set_health(seat(q),180);
    tap(RELOAD,8);steps(9);
    check(health(q)<180 && (load64(q+IMPALE)&65535)>0 && !load64(q+SEVERED),"desktop RELOAD thrusts sword into orc");

    cutting_checks();
    let gi=0;
    // World block cutting: wood gashes/splinters/fire, ice melts, rock rebounds cleanly.
    vr_clear_hands();setup(SANDBOX,0);p=self();observed=p;
    game_place(p,0,0,2650);bounds(p);set_angles(p,0,-4000);
    put_cell(0,0,1,WOOD);rebuild();
    make_item(bag(p,8),METHUSELAH);tap(FIRE,8);steps(24);
    let saw_gash=0;gi=0;
    while gi<gash_max {if load64(gash_slot(gi)+72)>0 {saw_gash=1;}gi=gi+1;}
    check(saw_gash && !load8(site(0,0,1)),"sword slashes carve gashes and cut through wood");
    put_cell(0,0,1,ICE);rebuild();steps(28);tap(FIRE,8);steps(24);
    check(load8(site(0,0,1))==WATER,"flaming greatsword melts cut ice blocks");
    put_cell(0,0,1,ROCK);rebuild();gore_reset();steps(28);tap(FIRE,8);steps(20);
    saw_gash=0;gi=0;
    while gi<gash_max {if load64(gash_slot(gi)+72)>0 {saw_gash=1;}gi=gi+1;}
    check(saw_gash && load8(site(0,0,1))==ROCK && actor_recoil(seat(p))>0,"stone blocks rebound sword strikes while carving gashes");

    first_person=1;camera_update();
    check(effects()>0 && game_scene_ok(scene),"block gashes render within budget");
    start_slot=1;vr_clear_hands();holster_reset();first_person=0;observed=0;gore_reset();
}
fn run_game() {
    survival_init();setup(SURVIVAL,0);
    scene=game_scene(world_triangles);local_points=alloc(96);grips=alloc(max_fighters*24);
    frame=alloc(frame_bytes);view=game_view();build_arena();
    sword_gore_checks();
    write_number(checks);say(" sword checks passed.\n");
    shield_checks();wand_checks();wand_duel_checks();ragdoll_checks();rag_corner_checks();rag_prop_checks();
    firebolt_checks();frost_checks();crater_checks();debris_checks();blade_checks();orc_checks();
    pose_checks();shield_pose_checks();vault_checks();
    write_number(checks);say(" combat checks passed.\n");return 0;
}
