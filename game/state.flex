import "../flexscript/libs/game.flex";
import "../flexscript/lib/bytes.flex";
import "../flexscript/libs/game/fracture-mesh.flex";
import "sound-events.flex";

// Simulation units are millimetres, millidegrees and 60 Hz ticks.
// Keep world state independent of the observing player, including the RNG.
global DUEL=0;
global SURVIVAL=1;
global SANDBOX=2;
global ROYALE=3;
global ESCAPE=4;
global CAMPAIGN=5;
global MOBA=6;
global RAID=7;
global DUNGEON=8;
global CTF=9;
global COURTYARD=0;
global VAULT=1;
global MINISTRY=2;
global arena_id=0;
global vault_bound=17500;
global vault_depth=17500;
global vault_height=6000;
global vault_upstairs=0;
global detail_enabled=1;
global vault_supports=0;
global vault_deck_y=4000;
global vault_deck_thickness=450;
global vault_steps=16;
global stair_flights=4;
global vault_stair_x=6000;
global vault_stair_top=6500;
global vault_stair_x2=34000;
global vault_stair_top2=4500;
global vault_stair_run=500;
global dungeon_bound=27500;
global dungeon_floor=1;
global rules=0;
global build=0;
// Human seats stay fixed for a match, even if a player leaves. Packed
// two-bit build choices are independent of this machine's menu selection.
global party_builds=0;
global max_players=10;
global departed=0;
global humans=1;
global local_id=0;
global tick=0;
global seed=0;
global random_state=0;
global sounds=0;
global wave=1;
global quota=10;
global spawned=0;
global spawn_in=120;
global intermission=0;
global mission=0;
global banished=0;
global ring=49000;
global result=0;
global score_a=0;
global score_b=0;
global round_wait=0;
global round_no=1;
global input=0;
global mouse_x=0;
global mouse_y=0;
global choice=0;
global SPRINT=16;
global JUMP=32;
global FIRE=64;
global ALT=128;
global THIRD=256;
global TURN_LEFT=512;
global TURN_RIGHT=1024;
global BLOCK=2048;
global CROUCH=4096;
global PRONE=8192;
global RELOAD=16384;
global DROP=32768;
global PICK=65536;
global LOCK=131072;
global DASH=262144;
global ELIXIR=524288;
global CAST_FLAME=1;
global WARD=2;
global BLINK=3;
global FLIGHT=4;
global VEIL=5;
global FROST=6;
global LASSO=7;
global GRAVITY=8;
global STAFF=9;
global PULSE=10;
global KATANA=11;
global REPLAY=12;
global ARC=13;
global METHUSELAH=14;
global SPEAR=16;
global BOW=17;
global BOMB=18;
global TONIC=19;
global CLOAK=20;
global PLATE=21;
global HELM=22;
global POTION=23;
global BUILD_TOOL=26;
global CROSSBOW=27;
global WAND_BOLT=28;
global LEVITATE=29;
global FROST_JET=30;
global WOOD=1;
global ROCK=2;
global ICE=3;
global WATER=4;
global BRICK=5;
global DECK=6;
global BRIDGE=7;
global PIER=8;
global WIZARD=0;
global TROLL=1;
global SPIDER=2;
global ZOMBIE=3;
global CORE=4;
global TOWER=5;
global CREEP=6;
global KING=7;

// Each actor has a Flexscript body starting with a 56-byte engine character.
// Leave the gaps in the original record layout for the LAN checksum. Vitals,
// allegiance and defenses live exclusively in SetaScript, indexed by seat.
global fighters=0;
global max_fighters=72;
global fighter_bytes=1416;
global YAW=72;
global PITCH=80;
// Contact point on the moving ward, used only to draw the ripple.
global WARD_U=88;
global WARD_H=96;
global ACTIVE=104;
global STANCE=144;
global HIDDEN=152;
global ROBE=160;
global HELMET=168;
global MANA_BOOST=176;
global KILLS=184;
global HIT=192;
global HURT=200;
global WALK=208;
// Visual response only. The controller velocities drive shield recoil.
global SHIELD_PUSH=216;
global CHANNEL=240;
global HELD=248;
global CHARGE=256;
global SHIELD_FLASH=264;
global DASH_CD=272;
global ARC_HEAT=280;
global AIM_X=288;
global AIM_Y=296;
global AIM_Z=304;
global LAST_X=312;
global LAST_Y=320;
global LAST_Z=328;
global RECORDED=336;
global GRAB=344;
global ROPE=352;
global ANCHOR_X=360;
global ANCHOR_Y=368;
global ANCHOR_Z=376;
global LENGTH=384;
global VX=392;
global VZ=400;
global DIRECT=408;
global TOAST=416;
global MESSAGE=424;
global SHIELD_PAID=432;
global BOTTLES=440;
global CLASS=448;
global LEVITATING=456;
global LEV_OWNER=464;
global LEV_TARGET=472;
global CAST=480;
global BOX=488;
global BAG=544;
global item_bytes=48;
global AMMO=8;
global LOCKED=16;
global WAIT=24;
global LOADING=32;
global POWER_CD=40;
global max_slots=10;
global round_tick=0;
global alive=0;
global winner=0;
global capture_ticks=0;
global AI_TARGET=1024;
global CUT_RECOVERY=1032;
global WAND_FLICK=1040;
global WAND_FLICK_CD=1048;
global WAND_FLICK_POWER=1056;
global BLOCK_TYPE=1064;
global LEV_DIST=1072;
global FLUNG=1080;
global SEA_TIME=1112;
global SEA_X=1120;
global SEA_Y=1128;
global SEA_Z=1136;
global MAX_HP=1144;
global XP=1152;
global LEVEL=1160;
global POINTS=1168;
global GOLD=1176;
global RANK=1192;
global BOSS=1232;
global STRAFE=1240;
global DEBRIS_UNTIL=1248;
global PULL_ITEM=1256;
global SEVERED=1264;
global IMPALE=1272;
// Protocol 25 adds thermal state after the original body. Keep it with
// the movement snapshot, including the two components of residual glide.
global CHILL=1280;
global FROST_HELD=1288;
global THAW_GUARD=1296;
global SKATE_X=1304;
global SKATE_Z=1312;
global SPELL_PHASE=1320;
global COLD_HIT=1328;
global COLD_SPOT=1336;
global ICE_YAW=1360;
global ICE_PITCH=1368;
global ICE_POSE=1376;
global ICE_HELD=1384;
global ICE_CAST=1392;
global ICE_FRAME=1400;
global COLD_FROM=1408;
// Protocol 26 uses articulated targets for wizards and lethal finishers.
// Previous replay generations keep their original hitboxes and damage.
global precise_hits=0;
global loose_enabled=0;
global SEVER_HEAD=1;
global SEVER_LARM=2;
global SEVER_RARM=4;
fn indoor_arena() {return arena_id==VAULT || arena_id==MINISTRY;}
fn arena_name(id) {
    if id==VAULT {return "The Vault";}
    if id==MINISTRY {return "The Ministry";}
    return "Courtyard";
}
fn valid_arena(mode,id) {
    return mode>=DUEL && mode<=CTF && (id==COURTYARD || ((id==VAULT || id==MINISTRY) && (mode<=ROYALE || mode==CTF)));
}
// The low byte stays the original mode. Old courtyard recordings and
// rosters use a zero high byte and keep their exact simulation checksum.
fn match_code(mode,id) {return mode|(id<<8);}
fn player_limit(id) {
    if id==DUEL {return 2;}
    if id==MOBA || id==CTF {return max_players;}
    // Keep room for 64 monsters, or the remaining Battle Royale bots.
    return 8;
}
fn player_build(i) {
    if humans==1 {return build;}
    return (party_builds>>(2*i))&3;
}
fn player_present(i) {return i>=0 && i<humans && !(departed&(1<<i));}
fn actor(i) {return fighters+i*fighter_bytes;}
fn self() {return actor(local_id);}
fn seat(p) {return (p-fighters)/fighter_bytes;}
fn bag(p,n) {return p+BAG+(n-1)*item_bytes;}
fn hand(p) {return bag(p,load64(p+ACTIVE));}
fn ability(p) {return load64(hand(p));}
fn living(p) {return health(p)>0;}
fn health(p) {return actor_hp(seat(p));}
fn set_health(p,hp) {
    if ice_physics && hp<=0 {bytes_fill(p+CHILL,0,fighter_bytes-CHILL);}
    return actor_set_health(seat(p),hp);
}
fn mana(p) {return actor_mana(seat(p));}
fn set_mana(p,value) {return actor_set_mana(seat(p),value);}
fn team(p) {return actor_team(seat(p));}
fn species(p) {return actor_kind(seat(p));}
fn frozen(p) {return actor_frozen(seat(p));}
fn stunned(p) {return as_max(actor_stun(seat(p)),frozen(p));}
fn tumbling(p) {return actor_tumble(seat(p));}
fn stun(p,ticks) {return actor_on_stun(actor_address(seat(p)),ticks);}
fn guarding(p) {return actor_guard(seat(p));}
fn parrying(p) {return actor_parry(seat(p));}
fn parry_cooldown(p) {return actor_recovery(seat(p));}
fn hostile(a,b) {return team(a)!=team(b);}
fn eye(p) {
    if tumbling(p) {return load64(p+BOX+32)-as_min(200,(load64(p+BOX+32)-load64(p+BOX+8))/3);}
    return game_y(p)+load64(p+32)-200;
}
fn dist2(x,z) {return x*x+z*z;}
fn range2(a,b) {return dist2(game_x(a)-game_x(b),game_z(a)-game_z(b));}
fn countdown(addr) {if load64(addr)>0 {store64(addr,load64(addr)-1);}}
fn random(limit) {
    random_state=(random_state*1664525+1013904223)&4294967295;
    return (random_state*limit)>>32;
}
fn skill_rank(p,n) {
    if (rules!=MOBA && rules!=DUNGEON) || n<1 || n>5 {return 0;}
    return load64(p+RANK+(n-1)*8);
}
fn spell_cost(p,cost) {return cost*(100-12*skill_rank(p,load64(p+ACTIVE)))/100;}
fn spend(p,cost) {return actor_spend(seat(p),cost);}
fn notice(p,text) {store64(p+MESSAGE,text);store64(p+TOAST,80);}
fn set_angles(p,yaw,pitch) {
    yaw=yaw%360000;pitch=as_clamp(pitch,-82000,82000);
    store64(p+YAW,yaw);store64(p+PITCH,pitch);
    store64(p+AIM_X,render__sin(yaw)*render__cos(pitch)/1000000);
    store64(p+AIM_Y,render__sin(pitch));
    store64(p+AIM_Z,-render__cos(yaw)*render__cos(pitch)/1000000);
}
fn bounds(p) {
    let r=load64(p+24)+70;let b=p+BOX;
    store64(b,game_x(p)-r);store64(b+8,game_y(p));store64(b+16,game_z(p)-r);
    store64(b+24,game_x(p)+r);store64(b+32,game_y(p)+load64(p+32));store64(b+40,game_z(p)+r);
}
fn mode_name(id) {
    if id==SURVIVAL {return "SURVIVAL";}
    if id==SANDBOX {return "SANDBOX";}
    if id==ROYALE {return "BATTLE ROYALE";}
    if id==ESCAPE {return "ZOMBIE ESCAPE";}
    if id==CAMPAIGN {return "CAMPAIGN";}
    if id==MOBA {return "NEXUS 5v5";}
    if id==RAID {return "BOSS HUNT";}
    if id==DUNGEON {return "DUNGEON";}
    if id==CTF {return "CAPTURE THE FLAG";}
    return "DUEL";
}
fn build_name(id) {
    if id==1 {return "TEMPEST";}
    if id==2 {return "WEAVER";}
    return "EMBER";
}
fn name_of(k) {
    if k==BUILD_TOOL {return "Build";}
    if k==CAST_FLAME {return "Fire";}
    if k==WARD {return "Shield";}
    if k==BLINK {return "Blink";}
    if k==FLIGHT {return "Flight";}
    if k==VEIL {return "Veil";}
    if k==FROST {return "Frost";}
    if k==LASSO {return "Lasso";}
    if k==GRAVITY {return "Gravity";}
    if k==STAFF {return "Wand";}
    if k==PULSE {return "Pulse";}
    if k==KATANA {return "Katana";}
    if k==REPLAY {return "Replay";}
    if k==ARC {return "Arc";}
    if k==METHUSELAH {return "Methuselah";}
    if k==SPEAR {return "Spear";}
    if k==BOW {return "Bow";}
    if k==CROSSBOW {return "Crossbow";}
    if k==BOMB {return "Grenade";}
    if k==TONIC {return "Mana tonic";}
    if k==CLOAK {return "Stillcloak";}
    if k==PLATE {return "Armour";}
    if k==HELM {return "Helmet";}
    if k==POTION {return "Mana flask";}
    return "-";
}
// Angle from the +Z axis, measured in millidegrees. Call with (dx,-dz)
// for a game heading. Binary search avoids floating-point drift on peers.
fn angle_toward(dx,front) {
    if !dx && !front {return 0;}
    let low= -180000;let high=0;
    if dx>=0 {low=0;high=180000;}
    while high-low>1 {
        let a=(low+high)/2;
        if dx*render__cos(a)>front*render__sin(a) {low=a;}else {high=a;}
    }
    return high;
}
fn angle_delta(desired,current) {return (desired-current+900000)%360000-180000;}
fn turn_to(p,yaw,pitch,speed) {
    let y=load64(p+YAW);let t=load64(p+PITCH);
    set_angles(p,y+as_clamp(angle_delta(yaw,y),-speed,speed),t+as_clamp(pitch-t,-speed,speed));
}
