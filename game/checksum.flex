import "match.flex";

fn mix_word(h,n) {
    return ((h^(n&4294967295)^((n>>32)&4294967295))*16777619)&4294967295;
}
fn mix_record(h,p,bytes) {
    let end=p+bytes;
    while p<end {h=mix_word(h,load64(p));p=p+8;}
    return h;
}
// Addresses identify local lifetimes. Compare their resolved seats so peers
// that have previously played different matches can still join the same game.
fn mix_bodies(h,base,count) {
    let end=base+count*chunk_size;let next=base+THROWN_BY;
    while next<end {
        let owner=load64(next);
        if owner>0 {
            h=mix_record(h,base,next-base);
            let seat_id=actor_resolve(owner);
            if seat_id<0 {h=mix_word(h,-1);}else {h=mix_word(h,seat_id+1);}
            base=next+8;
        }
        next=next+chunk_size;
    }
    return mix_record(h,base,end-base);
}
// Only frozen falls produce future props. Hash their pre-break pose and
// the resulting bodies, excluding render interpolation and local addresses.
fn mix_loose(h) {
    let i=0;
    while i<max_fighters {
        let p=actor(i);let c=reaction(p);
        if load64(c+KO_BORN) && load64(c+KO_SPELL)==FROST && !fall_break(c) {
            h=mix_word(h,i);h=mix_record(h,c,32);
            h=mix_record(h,c+KO_VX,16);h=mix_record(h,c+KO_BODY,56);
            h=mix_word(h,load64(c+KO_DIRECT));
            h=mix_record(h,fall_rig(p),game_ragdoll_state_bytes());
        }
        i=i+1;
    }
    if ice_next!=severed_max || severed_next {h=mix_word(h,ice_next*256+severed_next);}
    i=0;
    while i<loose_max {
        let s=severed_piece(i);
        if load64(s+120) {
            h=mix_word(h,i);
            h=mix_bodies(h,s,1);
            h=mix_word(h,load64(s+120));h=mix_word(h,load64(s+S_PROFILE));
            h=mix_word(h,actor_resolve(load64(s+S_OWNER)));
            h=mix_record(h,s+S_AXIS,24);
            h=mix_record(h,s+S_YAW,severed_bytes-S_YAW);
        }
        i=i+1;
    }
    return h;
}
// The first HP word exists for every seat.
// Occupied seats include the body, actor attributes and inventory in full.
fn mix_fighter(h,id) {
    let hp=actor_hp(id);let side=actor_team(id);
    h=mix_word(h,hp);
    if !side {return h;}
    let p=actor(id);
    h=mix_record(h,p,56);h=mix_word(h,hp);h=mix_word(h,actor_mana(id));
    h=mix_word(h,load64(p+YAW));h=mix_word(h,load64(p+PITCH));
    h=mix_word(h,side);h=mix_word(h,actor_kind(id));h=mix_word(h,load64(p+ACTIVE));
    h=mix_word(h,actor_stun(id));h=mix_word(h,actor_guard(id));
    if actor_frozen(id) {h=mix_word(h,actor_frozen(id));}
    // Include both samples, rig, impulse scale and clock. The transient
    // physics arena is rebuilt from these words and the world each tick.
    if actor_tumble(id) {h=mix_record(h,ragdoll(id),game_ragdoll_state_bytes());}
    h=mix_word(h,actor_parry(id));h=mix_word(h,actor_recovery(id));
    h=mix_record(h,p+STANCE,WALK+8-STANCE);h=mix_word(h,actor_frame(id));
    h=mix_word(h,actor_windup(id));h=mix_word(h,actor_form(id));
    if species(p)==TROLL || species(p)==KING {h=mix_word(h,actor_heavy(id));}
    h=mix_record(h,p+CHANNEL,CHARGE+8-CHANNEL);h=mix_word(h,actor_strike(id));
    h=mix_word(h,actor_fire_ticks(id));
    if vr_blade_direct(p) {
        // The next confirmed gesture depends on the last wrist, tip and
        // cooldown. Exclude the local actor address and display history.
        h=mix_record(h,hand_state(id)+T_KIND,T_COUNT-T_KIND);
    }
    if actor_frame(id) {
        h=mix_word(h,actor_recoil(id));h=mix_word(h,actor_rollback(id));
        h=mix_word(h,actor_hits_a(id));h=mix_word(h,actor_hits_b(id));
        // The next sweep uses the previous edge orientation and any
        // unfinished strokes. As with projectiles, hash resolved seats.
        h=mix_record(h,blade_at(id,0),blade_stride);
        let target=0;
        while target<max_fighters {
            let track=cut_track(id,target);
            if load64(track) {
                h=mix_word(h,target);h=mix_word(h,load64(track));
                h=mix_word(h,actor_resolve(load64(track+C_TARGET)));
                h=mix_record(h,track+C_POINT,C_LAST-C_POINT);
                if load64(track+C_END) {h=mix_word(h,load64(track+C_END));}
            }
            if tick && load64(track+C_LAST)==tick && actor_resolve(load64(track+C_TARGET))==target {
                let r=rig_sample(target,tick);
                h=mix_word(h,target);h=mix_word(h,load64(r));
                // HIT_JOINT is only a skin attachment for a cosmetic mark.
                let i=0;
                while i<load64(r) {
                    let link=r+8+i*hit_link_bytes;let clip=link+HIT_CLIP;
                    h=mix_record(h,link,HIT_JOINT);
                    if game_x(clip) || game_y(clip) || game_z(clip) {h=mix_record(h,clip,24);}
                    i=i+1;
                }
            }
            target=target+1;
        }
    }
    h=mix_record(h,p+DASH_CD,MESSAGE-DASH_CD);
    h=mix_word(h,actor_immunity(id));h=mix_record(h,p+BOTTLES,LEV_OWNER-BOTTLES);
    let lo=load64(p+LEV_OWNER);
    if lo>0 {let s=actor_resolve(lo);if s<0 {lo= -1;}else {lo=s+1;}}
    let lt=load64(p+LEV_TARGET);
    if lt>0 {let s=actor_resolve(lt);if s<0 {lt= -1;}else {lt=s+1;}}
    h=mix_word(h,lo);h=mix_word(h,lt);
    h=mix_record(h,p+CAST,BLOCK_TYPE+8-CAST);
    if load64(p+LEV_DIST) {h=mix_word(h,load64(p+LEV_DIST));}
    if load64(p+FLUNG) {h=mix_word(h,load64(p+FLUNG));}
    h=mix_word(h,actor_trigger(id));h=mix_word(h,actor_combo(id));
    h=mix_word(h,actor_sidestep(id));h=mix_word(h,actor_reaction(id));
    h=mix_record(h,p+DESCENDING,GOLD+8-DESCENDING);h=mix_word(h,actor_respawn(id));
    h=mix_record(h,p+RANK,CHILL-RANK);
    if ice_physics && (load64(p+CHILL) || load64(p+FROST_HELD) || load64(p+THAW_GUARD) ||
            load64(p+SKATE_X) || load64(p+SKATE_Z) || load64(p+SPELL_PHASE)) {
        h=mix_record(h,p+CHILL,COLD_HIT-CHILL);
    }
    return h;
}
// Hash simulation data in seat/grid order. A toast's string pointer, the
// viewer, rendering caches, input queue and audio state are local only.
fn checksum() {
    let h=mix_word(2166136261,tick);h=mix_word(h,random_state);
    // Browser rooms compare this initial digest before sending any turns.
    if !tick {h=mix_word(h,protocol);}
    h=mix_word(h,match_code(rules,arena_id));h=mix_word(h,round_no);h=mix_word(h,round_wait);
    h=mix_word(h,score_a);h=mix_word(h,score_b);h=mix_word(h,result);
    h=mix_word(h,chapter);h=mix_word(h,lane_waves);
    h=mix_word(h,wave);h=mix_word(h,spawned);h=mix_word(h,spawn_in);
    h=mix_word(h,mission);h=mix_word(h,banished);h=mix_word(h,capture_ticks);h=mix_word(h,ring);
    if rules==RAID {
        h=mix_word(h,king_fall);h=mix_word(h,king_hits);
        h=mix_record(h,king_marks,humans*24);
    }
    if rules==DUNGEON {
        h=mix_word(h,dungeon_floor);h=mix_word(h,dungeon_biome);
        h=mix_word(h,dungeon_layout);h=mix_word(h,dungeon_boss);
        h=mix_word(h,dungeon_reserve);
        h=mix_word(h,dungeon_cleared);h=mix_word(h,dungeon_gate_z);
        h=mix_word(h,dungeon_gate_ticks);h=mix_word(h,dungeon_banner);
        h=mix_word(h,dungeon_total_kills);h=mix_word(h,dungeon_enraged_adds);
        h=mix_word(h,dungeon_bound);
        if dungeon_boss==2 {
            h=mix_word(h,king_fall);h=mix_word(h,king_hits);
            h=mix_record(h,king_marks,humans*24);
        }
    }
    if rules==CTF {h=mix_ctf(h);}
    let i=0;
    while i<max_fighters {h=mix_fighter(h,i);i=i+1;}
    i=0;
    while i<piece_count {
        let c=piece(i);h=mix_word(h,index_of(c));h=mix_word(h,load64(c));
        if fire_physics && load8(timber_heat+index_of(c)) {h=mix_word(h,load8(timber_heat+index_of(c)));}
        let mask=fracture_shape(shapes,c);
        if mask {h=mix_record(h,mask,64);}
        i=i+1;
    }
    i=0;
    while i<shot_max {
        let b=bolt(i);
        if load64(b) {
            h=mix_word(h,i);h=mix_record(h,b,SOURCE);h=mix_word(h,actor_resolve(load64(b+SOURCE)));
            h=mix_record(h,b+KIND,shot_bytes-KIND);
        }
        i=i+1;
    }
    if air_live {h=room_checksum(h);}
    if ice_physics && thermal_count(surfaces) {h=surface_checksum(h);}
    if crater_cells {h=mix_record(h,terrain,10208);}
    if torn_steps {h=mix_stairs(h);}
    if vault_supports {h=mix_pillars(h);}
    i=0;
    while i<paver_count {
        let id=load64(pavers+i*8);h=mix_word(h,id);h=mix_record(h,paver_mask(id),64);i=i+1;
    }
    // The next free slot affects the order of the next blast even when
    // all currently visible stones have the same pose.
    h=mix_word(h,rubble_next);h=mix_word(h,dirty);
    h=mix_bodies(h,rubble,128);
    // At the result no more grabs are legal and only the local fall clock runs.
    if loose_enabled && !result {h=mix_loose(h);}
    h=mix_record(h,tethers,humans*cord_bytes);
    h=mix_bodies(h,loot_bodies,loot_max);
    return mix_record(h,loot,loot_max*80);
}
