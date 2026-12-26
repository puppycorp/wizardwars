import "campaign.flex";
import "lane.flex";
import "king.flex";
import "dungeon.flex";
import "ctf.flex";

global commands=0;
global duel_pause=108;
fn command(i) {return commands+i*40;}
fn write_command(c,held,pressed,yaw,pitch,n) {
    store64(c,held);store64(c+8,pressed);store64(c+16,yaw);store64(c+24,pitch);store64(c+32,n);
}
fn clear_input() {
    game_input_clear(input);mouse_x=0;mouse_y=0;choice=0;
    guide_active=0;guide_down=0;guide_focus=0;
}
fn sample_into(c) {
    write_command(c,game_input_held(input),game_input_pressed(input),
        as_clamp(mouse_x,-360000,360000),as_clamp(mouse_y,-180000,180000),choice);
    mouse_x=0;mouse_y=0;choice=0;
}
fn sample_command() {sample_into(command(local_id));}
fn survival_init() {
    require(max_fighters==actor_roles(WIZARD,TROLL,SPIDER,ZOMBIE,CORE,TOWER,CREEP,KING),"Actor capacity mismatch");
    actor_keys(SPRINT,JUMP,FIRE,BLOCK,RELOAD);
    arena_init();blade_init();ragdoll_init();gore_init();
    input=game_input();commands=alloc(max_players*40);
    fighters=alloc(max_fighters*fighter_bytes);
    loot=alloc(loot_max*80);loot_bodies=alloc(loot_max*chunk_size);
    tethers=alloc(max_fighters*cord_bytes);endpoint_tmp=alloc(40);
    shots=alloc(shot_max*shot_bytes);explosions=alloc(explosion_max*explosion_bytes);
    ward_sample=alloc(48);
    extra_routes=alloc(7*2*10201*8);route_goals=alloc(7*16);
    ctf_init();
}
fn enter_arena(i,class) {
    let side=1;let x=0;let z=9000;let yaw=0;
    if rules==DUEL || rules==ROYALE {side=i+1;}
    if rules==DUEL {
        if arena_id==MINISTRY {z=37000;}
        else if vault_upstairs {z=15000;}
        if i==1 {z= -z;yaw=180000;}
    }
    if arena_id==MINISTRY && rules==SANDBOX {z=36000;}
    else if vault_upstairs && rules==SANDBOX {z=14500;}
    if rules==ESCAPE {z=37500;}
    if rules==SURVIVAL {z=0;if arena_id==MINISTRY {z=11000;}}
    let y=0;
    if rules==ROYALE {
        yaw=i*45000;
        let radius=32000;
        if arena_id==VAULT {radius=14000;}
        if arena_id==MINISTRY {radius=34000;}
        x= -render__sin(yaw)*radius/1000000;z=render__cos(yaw)*radius/1000000;
        if arena_id==MINISTRY {
            let try_y=0;
            if i%2 {try_y=vault_deck_y;}
            if try_y && piece_floor(site((x+50500)/1000-50,3,(z+50500)/1000-50)) && clearance(x,try_y,z,320,1800) {
                y=try_y;
            }else {
                let d=0;let found=0;
                while d<16000 && !found {
                    let s= -1;
                    while s<=1 && !found {
                        let tx=x+d*s;let tz=z;
                        if game_abs(tx)<vault_bound-1200 && game_abs(tz)<vault_depth-1200 &&
                            !load8(occupied+world_cell(tx,tz)) && clearance(tx,0,tz,320,1800) {
                            x=tx;z=tz;found=1;
                        }
                        let tx2=x;let tz2=z+d*s;
                        if !found && game_abs(tx2)<vault_bound-1200 && game_abs(tz2)<vault_depth-1200 &&
                            !load8(occupied+world_cell(tx2,tz2)) && clearance(tx2,0,tz2,320,1800) {
                            x=tx2;z=tz2;found=1;
                        }
                        s=s+2;
                    }
                    d=d+1000;
                }
            }
        }else {
            while load8(occupied+world_cell(x,z)) && game_abs(z)<45000 {z=z+1000;}
            if vault_upstairs && i%2 {y=vault_deck_y;}
        }
    }else if humans>1 && rules!=DUEL {
        // Two centred ranks within the clear spawn lane.
        let columns=as_min(4,humans-i/4*4);
        x=(2*(i%4)-columns+1)*1200;z=z+i/4*2400;
    }
    let p=init_fighter(i,WIZARD,side,class,x,y,z,yaw);
    if i<humans {
        if rules==SANDBOX {
            make_item(bag(p,10),BUILD_TOOL);store64(bag(p,10)+LOCKED,1);store64(p+BLOCK_TYPE,WOOD);
        }
        equip_start(p);
    }else {
        let delay=72+random(24);
        actor_prepare_bot(i,delay,4+4*random(2));
    }
    walk_world(p,0,0,0,6);bounds(p);return p;
}
fn reset_round() {
    sfx_clear();clear_impacts();round_wait=0;round_tick=0;winner=0;
    actors_reset(rules==SANDBOX,rules==ROYALE,rules==MOBA,rules==DUNGEON,rules==CTF);
    bytes_fill(fighters,0,max_fighters*fighter_bytes);
    bytes_fill(tethers,0,max_fighters*cord_bytes);
    bytes_fill(shots,0,shot_max*shot_bytes);
    bytes_fill(explosions,0,explosion_max*explosion_bytes);explosion_next=0;
    gore_reset();
    if rules==DUNGEON {dungeon_start();return 1;}
    arena_generate(seed);
    if rules!=MOBA && rules!=RAID {stock();}
    else {bytes_fill(loot,0,loot_max*80);bytes_fill(loot_bodies,0,loot_max*chunk_size);}
    if rules==ESCAPE {escape_sites();}
    if rules==CAMPAIGN {campaign_start();}
    if rules==RAID {king_court();}
    mod_arena();
    if dirty {rebuild();}
    if rules==MOBA {lane_start();return 1;}
    if rules==RAID {king_start();return 1;}
    if rules==CTF {ctf_start();return 1;}
    let player=0;
    while player<humans {enter_arena(player,player_build(player));player=player+1;}
    if rules==DUEL && humans==1 {enter_arena(1,(build+round_no)%3);}
    if rules==ROYALE {
        let i=humans;
        while i<8 {enter_arena(i,(i+1)%3);i=i+1;}
    }
    alive=enemies_left();
    if rules==ROYALE {alive=8;}
}
fn restart(value) {
    require(humans>=1 && humans<=player_limit(rules) && local_id>=0 && local_id<humans,"Invalid player seats");
    loose_enabled=!replay_playing || game_replay_protocol(replay_player)==protocol;
    // The host needs the same joint samples as players when ice breaks.
    if loose_enabled {init_impacts();}
    precise_hits=loose_enabled || game_replay_protocol(replay_player)==protocol_finishers;
    ice_physics=precise_hits || game_replay_protocol(replay_player)==protocol_ice;
    fire_physics=ice_physics || game_replay_protocol(replay_player)==protocol_fire;
    let current=fire_physics || game_replay_protocol(replay_player)==protocol_ctf ||
        game_replay_protocol(replay_player)==protocol_pillars;
    detail_enabled=current || game_replay_protocol(replay_player)==protocol_first_cuts;
    vault_supports=indoor_arena() && current;
    // The first Vault recording used the same arena ID on a single level.
    vault_upstairs=(arena_id==MINISTRY) || (arena_id==VAULT && (!replay_playing || game_replay_protocol(replay_player)!=protocol_flat_vault));
    vault_bound=17500;vault_depth=17500;vault_height=6000;vault_stair_x=6000;vault_stair_top=6500;stair_flights=4;route_cells=10201;
    if arena_id==VAULT && vault_upstairs {vault_height=9000;vault_depth=19500;route_cells=2*10201;}
    if arena_id==MINISTRY {
        vault_bound=47500;vault_depth=47500;vault_height=16000;
        vault_stair_x=13000;vault_stair_top=24500;
        vault_stair_x2=27000;vault_stair_top2=8500;
        stair_flights=8;route_cells=2*10201;
    }
    seed=value;clear_input();bytes_fill(commands,0,max_players*40);departed=0;
    bytes_fill(hand_commands,0,max_players*hand_bytes);
    bytes_fill(tracking,0,max_players*tracking_bytes);
    hand_ready=0;hand_sent=0;
    tick=0;round_no=1;score_a=0;score_b=0;result=0;
    chapter=0;regent=0;lane_waves=0;market_open=0;
    mission=0;banished=0;capture_ticks=0;ring=49000;reflected=0;
    if rules==ROYALE && arena_id==VAULT {ring=24500;}
    if rules==ROYALE && arena_id==MINISTRY {ring=66000;}
    wave=1;quota=wave_size(wave);spawned=0;spawn_in=120;
    if rules==ESCAPE {spawn_in=15;}
    intermission=0;reset_round();
}
fn host_begin(id) {
    let p=actor(id);
    if frozen(p)==1 {release_ice(p,0);}
    if ice_physics {chill_tick(p);}
    if load64(p+CUT_RECOVERY) && (actor_stun(id)<=1 || tumbling(p)) {store64(p+CUT_RECOVERY,0);}
    if tumbling(p) || frozen(p) {
        if load64(p+LEV_OWNER) {
            let cid=actor_resolve(load64(p+LEV_OWNER));
            if cid>=0 && load64(actor(cid)+LEV_TARGET)==actor_address(seat(p)) {
                store64(actor(cid)+LEV_TARGET,0);
            }
            store64(p+LEV_OWNER,0);
        }
        store64(p+LEVITATING,0);store64(p+LEV_DIST,0);store64(p+FLUNG,0);
    }else {
        countdown(p+LEVITATING);
        if !load64(p+LEVITATING) && load64(p+LEV_OWNER) {
            let cid=actor_resolve(load64(p+LEV_OWNER));
            if cid>=0 && load64(actor(cid)+LEV_TARGET)==actor_address(seat(p)) {
                store64(actor(cid)+LEV_TARGET,0);
            }
            store64(p+LEV_OWNER,0);store64(p+LEV_DIST,0);store64(p+FLUNG,90);
        }
    }
    if load64(p+LEV_TARGET) {
        let tid=actor_resolve(load64(p+LEV_TARGET));
        if tid<0 || !living(actor(tid)) || !load64(actor(tid)+LEVITATING) ||
            load64(actor(tid)+LEV_OWNER)!=actor_address(seat(p)) {
            store64(p+LEV_TARGET,0);
        }
    }
    countdown(p+SEA_TIME);countdown(p+HIT);countdown(p+HURT);countdown(p+CAST);
    countdown(p+WAND_FLICK);countdown(p+WAND_FLICK_CD);
    if !load64(p+WAND_FLICK) {store64(p+WAND_FLICK_POWER,0);}
    countdown(p+DASH_CD);countdown(p+TOAST);countdown(p+FLUNG);
    countdown(p+SHIELD_FLASH);
    countdown(p+MANA_BOOST);
    if tick%6==0 {countdown(p+ARC_HEAT);}
    store64(p+CHANNEL,0);
    return load64(p+MANA_BOOST)!=0;
}
// The sandbox tool places on the actual struck face, including side walls.
fn construct(p,pressed) {
    if pressed&THIRD {
        store64(p+BLOCK_TYPE,load64(p+BLOCK_TYPE)%4+1);
    }
    if !(pressed&(FIRE|ALT)) {return 0;}
    let d=trace(p,12000);
    if pressed&ALT {
        if last_cell {
            store8(last_cell+1,0);rebuild();return 1;
        }
        return 0;
    }
    d=as_min(d-30,6300);
    let x=(game_x(p)+load64(p+AIM_X)*d/1000000+50500)/1000-50;
    let z=(game_z(p)+load64(p+AIM_Z)*d/1000000+50500)/1000-50;
    let y=as_max(0,eye(p)+load64(p+AIM_Y)*d/1000000)/1000;
    if !last_cell {y=0;}
    let c=site(x,y,z);
    if c && (!load8(c) || load8(c)==WATER) && !inside_fighter(x*1000,y*1000,z*1000) {
        if !put_cell(x,y,z,load64(p+BLOCK_TYPE)) {return 0;}
        rebuild();
        return 1;
    }
    return 0;
}
fn host_action(id,held,pressed,n) {
    let p=actor(id);
    if ice_physics && (!(held&FIRE) || stunned(p)) {store64(p+FROST_HELD,0);}
    if tumbling(p) {inventory_tick(p,0,0);return 0;}
    if frozen(p) {
        inventory_tick(p,0,0);
        walk_world(p,0,0,0,6);bounds(p);
        return 0;
    }
    if stunned(p) {
        release_grab(p);
        cancel_blade(p);store64(p+CHARGE,0);
        store64(p+WAND_FLICK,0);store64(p+WAND_FLICK_POWER,0);
    }
    if (rules==MOBA || rules==DUNGEON) && n>=21 {market(p,n-20);n=0;}
    let spell_btn=0;
    if n==11 {wheel(p,-1);}
    else if n==12 {wheel(p,1);}
    else if n==13 {spell_btn=1;}
    else if n {equip(p,n);}
    inventory_tick(p,held,pressed);
    guard_input(p,held,pressed);
    let x=game_x(p);let y=eye(p);let z=game_z(p);
    move_player(p,held,pressed);
    if vr_blade_direct(p) {move_grip(p,game_x(p)-x,eye(p)-y,game_z(p)-z);}
    if ability(p)==BUILD_TOOL && rules==SANDBOX {construct(p,pressed);}
    else {weapon(p,held,pressed,spell_btn);}
    store64(p+HELD,held);
}
fn steer(p,held,dx,dy) {
    let yaw=load64(p+YAW)+dx;
    if held&TURN_LEFT {yaw=yaw-2400;}
    if held&TURN_RIGHT {yaw=yaw+2400;}
    set_angles(p,yaw,load64(p+PITCH)+dy);
}
fn host_look(id,held,dx,dy) {return steer(actor(id),held,dx,dy);}
fn host_chase(id) {return chase(actor(id),id);}
fn incoming(p) {
    let i=0;
    while i<shot_max {
        let b=bolt(i);
        let owner=0;
        if load64(b) {owner=bolt_owner(b);}
        if owner && hostile(p,owner) {
            let dx=load64(b+8)-game_x(p);let dz=load64(b+24)-game_z(p);
            if dist2(dx,dz)<5200*5200 && facing(p,dx,dz) &&
                contact(load64(b+8),load64(b+16),load64(b+24),load64(b+32)*8,
                    load64(b+40)*8,load64(b+48)*8,p+BOX)<=1000000 {return 1;}
        }
        i=i+1;
    }
    return 0;
}
// Queries use seat IDs. The physics pointers and fixed-point trigonometry
// stay on this side of the SetaScript boundary.
fn host_target(id,lane) {
    let p=actor(id);
    if lane {return seat(lane_target(p));}
    let q=nearest_enemy(p,8);
    if !q {return -1;}
    return seat(q);
}
fn host_distance(id,target) {
    let a=actor(id);let b=actor(target);let d=range2(a,b);
    // A close horizontal target can still be a floor out of sword reach.
    if vault_upstairs {let dy=game_y(a)-game_y(b);d=d+dy*dy;}
    return as_max(1,render_root(d));
}
fn host_visible(id,target) {return see(actor(id),actor(target));}
// With no sightline, use the same flood as the survival enemies. A new
// opening invalidates the path as soon as the fracture grid is rebuilt.
fn host_vault_path(id,target) {
    if !indoor_arena() {return -1;}
    let p=actor(id);let q=actor(target);
    // Keep moving through the doorway until a firebolt clears the jamb.
    if scenery_radius(game_x(p),eye(p),game_z(p),game_x(q)-game_x(p),
        eye(q)-eye(p),game_z(q)-game_z(p),220)>1000000 {return -1;}
    let path=route_to(target);
    let here=path_cell(p);
    let next=load64(path+here*8);
    if !next || next==here {return -1;}
    next=next%10201;here=here%10201;
    let dx=cell_x(next)-game_x(p);let dz=cell_z(next)-game_z(p);
    if game_abs(next-here)==1 && game_abs(dz)>95 {dx=0;}
    if game_abs(next-here)==101 && game_abs(dx)>95 {dz=0;}
    let heading=angle_toward(dx,-dz);
    turn_to(p,heading,0,12000);
    return game_abs(angle_delta(heading,load64(p+YAW)))<17000;
}
fn host_incoming(id) {return incoming(actor(id));}
fn host_empty(id) {return !load64(bag(actor(id),7)+AMMO);}
fn host_aim(id,target,d,phase,spread,lane) {
    let p=actor(id);let q=actor(target);
    let heading=angle_toward(game_x(q)-game_x(p),game_z(p)-game_z(q));
    let err=render__sin(phase*2100%360000)*spread/1000000;
    let y=eye(q)-eye(p)-340;let speed=3900;
    if lane {y=game_y(q)+load64(q+32)*2/3-eye(p);speed=6500;}
    if rules==DUNGEON && id>=humans && !see(p,q) {
        let here=world_cell(game_x(p),game_z(p));
        let path=route;if target>0 {path=extra_routes+(target-1)*route_cells*8;}
        let next=load64(path+here*8);
        if next && next!=here {
            let wx=cell_x(next)-game_x(p);let wz=cell_z(next)-game_z(p);
            if game_abs(next-here)==1 && game_abs(wz)>95 {wx=0;}
            if game_abs(next-here)==101 && game_abs(wx)>95 {wz=0;}
            turn_to(p,angle_toward(wx,-wz),0,6500);
            return 0;
        }
    }
    if bot_slot(id,d)==8 {
        y=game_y(q)-game_y(p);
        if load64(q+32)<1100 {y=y-180;}
    }
    if vault_upstairs {d=as_max(1,render_root(range2(p,q)));}
    turn_to(p,heading+err,angle_toward(y,d),speed);
    return game_abs(angle_delta(heading,load64(p+YAW)))<5800;
}
fn host_face_center(id) {
    let p=actor(id);let safe=as_max(0,ring-2500);
    if dist2(game_x(p),game_z(p))<=safe*safe {return 0;}
    set_angles(p,angle_toward(-game_x(p),game_z(p)),0);return 1;
}
fn duel_rules() {
    let a=health(actor(0));let b=health(actor(1));
    if a && b && round_tick<5400 {return 0;}
    if a>b {score_a=score_a+1;winner=1;}
    else if b>a {score_b=score_b+1;winner=2;}
    else {winner= -1;}
    if score_a>=duel_score() || score_b>=duel_score() {result=winner;}
    else {round_wait=duel_pause;}
    sounds=sounds|16;
}
fn royale_rules() {
    ring=as_max(0,49000-as_max(0,tick-120)*12);
    if arena_id==VAULT {ring=as_max(0,24500-as_max(0,tick-120)*6);}
    if arena_id==MINISTRY {ring=as_max(0,66000-as_max(0,tick-120)*11);}
    let left=0;let last= -1;let i=0;
    while i<8 {
        let p=actor(i);
        if living(p) && tick%20==0 && dist2(game_x(p),game_z(p))>=ring*ring {
            if frozen(p) {shatter_ice(p);}
            hurt_player(p,0,12);
        }
        if living(p) {left=left+1;last=team(p);}
        i=i+1;
    }
    alive=left;
    if left<=1 {result=last;}
}
// Apply a departure on exactly the same tick on every machine. Leave a
// wizard for the AI in team and free-for-all battles. Co-op cannot revive
// an empty seat. A duel ends immediately by forfeit, even between rounds.
fn leave_turn(id) {
    if !player_present(id) {return 0;}
    stop_tracking(actor(id));store64(hand_command(id),0);
    departed=departed|(1<<id);
    let p=actor(id);
    release_grab(p);store64(p+ROPE,0);bytes_fill(cord(p),0,cord_bytes);
    actor_firebolt(id,0,0,1);
    if rules==MOBA || rules==ROYALE || rules==CTF {actor_prepare_bot(id,12,4);}
    else {set_health(p,0);}
    return 1;
}
fn step_pair() {
    if result {return 0;}
    tick=tick+1;
    if rules==DUEL && departed {
        result=1;winner=1;
        if departed&1 {result=2;winner=2;score_b=duel_score();}
        else {score_a=duel_score();}
        round_wait=0;
    }else if round_wait {
        round_wait=round_wait-1;
        if !round_wait {round_no=round_no+1;reset_round();}
    }else {
        round_tick=round_tick+1;
        let i=0;
        while i<humans {
            if player_present(i) && living(actor(i)) {
                let c=command(i);let held=load64(c);let pressed=load64(c+8);
                if humans>1 || load64(hand_command(i)) || load64(hand_state(i)+T_MODE)==HAND_MOUSE {
                    let keys=hand_keys(i);let p=actor(i);
                    if vr_blade_direct(p) && ability(p)!=STAFF {
                        // Reconstruct sword gestures from the accepted poses on
                        // every peer. Buttons cannot substitute a second swing.
                        let mask=(FIRE|THIRD|RELOAD)^ -1;
                        held=(held&mask)|keys;pressed=(pressed&mask)|(keys&(load64(p+HELD)^ -1));
                    }
                }
                require(actor_send_input(actor_address(i),held,pressed,load64(c+16),
                    load64(c+24),load64(c+32)),"Invalid or duplicate player input");
            }
            i=i+1;
        }
        let waves=alive && (rules==SURVIVAL || rules==ESCAPE || rules==CAMPAIGN || rules==DUNGEON);
        require(actors_tick(humans,departed,round_tick,waves),"Missing actor input");
        i=0;
        while i<32 {countdown(spark(i));i=i+1;}
        i=0;
        while i<shot_max {
            if load64(bolt(i)) {fly(bolt(i));}
            i=i+1;
        }
        tension_tick();world_materials();ground_tick();gore_tick();
        alive=enemies_left();
        if rules==DUEL {duel_rules();}
        else if rules==ROYALE {royale_rules();}
        else if rules==MOBA {lane_rules();}
        else if rules==RAID {king_rules();}
        else if rules==DUNGEON {dungeon_rules();}
        else if rules==CTF {ctf_rules();}
        else if !living_ally() {result= -1;}
        else if rules==SURVIVAL {wave_rules();}
        else if rules==ESCAPE {escape_rules();}
        else if rules==CAMPAIGN {campaign_rules();}
    }
    // Committed falls may shed ice here. Those pieces join the next turn.
    step_impacts();
    if replay_rec && !replay_playing {replay_record_tick();}
    return 1;
}
fn step_world() {
    sample_command();
    if humans==1 {next_hand_input(hand_command(0));}
    return step_pair();
}
