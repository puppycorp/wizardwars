import "arena.flex";

// A pickup carries the slot payload, including remaining ammo and cooldown.
// Gear swaps leave the previous wearable at the pickup location.
global loot=0;
global loot_bodies=0;
global loot_max=128;
global start_slot=1;
fn pickup(i) {return loot+i*80;}
fn loot_body(i) {return loot_bodies+i*chunk_size;}
fn sync_loot(i) {
    let q=loot_body(i);let d=pickup(i);
    store64(d+48,game_x(q));store64(d+56,game_z(q));store64(d+64,game_y(q));
}
fn capacity(k) {
    if k==PULSE {return 24;}
    if k==REPLAY {return 12;}
    if k==ARC {return 36;}
    if k==BOMB {return 3;}
    if k==BOW {return 8;}
    if k==CROSSBOW {return 6;}
    return 0;
}
fn make_item(s,k) {
    bytes_fill(s,0,item_bytes);store64(s,k);store64(s+AMMO,capacity(k));
}
fn place_loot(x,z,k) {
    let y=0;
    if rules==DUNGEON {y=ground_y(x,z);}
    return place_loot_at(x,y,z,k);
}
fn place_loot_at(x,y,z,k) {
    let i=0;
    while i<loot_max && load64(pickup(i)) {i=i+1;}
    if i==loot_max {return 0;}
    let s=pickup(i);
    bytes_fill(s,0,80);make_item(s,k);
    let q=loot_body(i);bytes_fill(q,0,chunk_size);
    game_place(q,x,y,z);store64(q+24,137);store64(q+32,760);store64(q+88,6);
    sync_loot(i);return s;
}
fn stock() {
    bytes_fill(loot,0,loot_max*80);bytes_fill(loot_bodies,0,loot_max*chunk_size);
    if arena_id==MINISTRY {
        // North & South Sanctums.
        let side= -1;
        while side<=1 {
            place_loot(6000*side,38000*side,STAFF);
            place_loot(-6000*side,38000*side,KATANA);
            place_loot(11000*side,39000*side,POTION);
            place_loot(-11000*side,39000*side,POTION);
            // Central Rotunda & Sky-Viaducts.
            place_loot(7000*side,7000*side,HELM);
            place_loot(-7000*side,7000*side,TONIC);
            place_loot_at(0,vault_deck_y,21000*side,POTION);
            // West Courtroom & East Mysteries upper galleries.
            place_loot_at(-38000,vault_deck_y,12000*side,BOMB);
            place_loot_at(38000,vault_deck_y,12000*side,TONIC);
            side=side+2;
        }
        // West Wizengamot Courtroom.
        place_loot(-33000,3000,CROSSBOW);
        place_loot_at(-43000,vault_deck_y,0,PLATE);
        // East Department of Mysteries.
        place_loot(33000,-3000,ARC);
        place_loot_at(43000,vault_deck_y,0,PULSE);
        // NW Ministerial Offices.
        place_loot(-20000,-30000,PULSE);
        place_loot_at(-32000,vault_deck_y,-29000,CROSSBOW);
        // SW Auror Detention Vaults.
        place_loot(-32000,30000,PLATE);
        place_loot_at(-32000,vault_deck_y,29000,BOMB);
        // NE Grand Arcane Library.
        place_loot(32000,-30000,ARC);
        place_loot_at(32000,vault_deck_y,-29000,POTION);
        // SE Crystal Conservatory.
        place_loot(19000,27000,HELM);
        place_loot_at(32000,vault_deck_y,29000,TONIC);
        return 1;
    }
    if arena_id==VAULT {
        let side= -1;
        while side<=1 {
            if vault_upstairs {
                place_loot_at(6000*side,vault_deck_y,4900*side,POTION);
                place_loot_at(-6000*side,vault_deck_y,4900*side,HELM);
                place_loot_at(12400*side,vault_deck_y,11000*side,CROSSBOW);
                place_loot_at(-11400*side,vault_deck_y,11000*side,BOMB);
            }else {
                place_loot(5200*side,10000*side,POTION);place_loot(-5200*side,10000*side,HELM);
            }
            let rear=14800;if vault_upstairs {rear=18200;}
            place_loot(3400*side,rear*side,STAFF);place_loot(-3400*side,rear*side,KATANA);
            place_loot(11100*side,12500*side,CROSSBOW);place_loot(-11100*side,12500*side,PULSE);
            place_loot(15100*side,7400*side,BOMB);place_loot(-15100*side,7400*side,PLATE);
            place_loot(10500*side,0,TONIC);place_loot(5700*side,0,ARC);
            side=side+2;
        }
        return 1;
    }
    let i=STAFF;
    while i<=POTION {
        let x=(i-STAFF)%7*2000-6000;
        let z=15000+((i-STAFF)/7)*3000;
        let k=i;if k==15 {k=CROSSBOW;}
        place_loot(x,z,k);place_loot(-x,-z,k);
        i=i+1;
    }
    place_loot(3000,10000,POTION);place_loot(-3000,-10000,POTION);
    place_loot(-3000,10000,HELM);place_loot(3000,-10000,HELM);
}
fn equip(p,n) {
    if n<1 || n>max_slots || !load64(bag(p,n)) {return 0;}
    if n!=load64(p+ACTIVE) {
        store64(p+FROST_HELD,0);
        if actor_fire_ticks(seat(p)) {actor_firebolt(seat(p),0,0,1);}
        cancel_blade(p);stop_tracking(p);store64(p+ACTIVE,n);store64(p+CHARGE,0);
        store64(p+WAND_FLICK,0);store64(p+WAND_FLICK_POWER,0);
        release_grab(p);store64(p+ROPE,0);
    }
    return 1;
}
fn equip_start(p) {
    if start_slot==9 && !load64(bag(p,9)) {make_item(bag(p,9),CROSSBOW);}
    equip(p,start_slot);
}
fn wheel(p,step) {
    let i=0;let n=load64(p+ACTIVE);
    while i<max_slots {
        n=(n-1+step+max_slots)%max_slots+1;
        if equip(p,n) {return 1;}
        i=i+1;
    }
    return 0;
}
fn discard(p) {
    let s=hand(p);
    if load64(s)==BUILD_TOOL || load64(s)<=GRAVITY || load64(s+LOCKED) {notice(p,"Bound to you");return 0;}
    let d=place_loot(game_x(p),game_z(p),load64(s));
    if !d {notice(p,"Ground is full");return 0;}
    store64(loot_body((d-loot)/80)+8,game_y(p));store64(d+64,game_y(p));
    bytes_copy(d,s,item_bytes);store64(d+LOADING,0);
    settle_cuts(p);make_item(s,0);equip(p,1);notice(p,"Dropped");return 1;
}
fn closest_pickup(p) {
    let best=2200*2200;let found=0;let i=0;
    while i<loot_max {
        let d=pickup(i);
        if load64(d) && !load64(d+72) {
            let dx=load64(d+48)-game_x(p);let dz=load64(d+56)-game_z(p);
            let dy=load64(d+64)+400-eye(p);
            let distance=dist2(dx,dz)+dy*dy/2;
            if distance<best && scenery_hit(game_x(p),eye(p),game_z(p),dx,dy,dz)>1000000 {
                found=d;best=distance;
            }
        }
        i=i+1;
    }
    return found;
}
fn aimed_pickup(p,limit) {
    let best=0;let found=0;let i=0;
    while i<loot_max {
        let d=pickup(i);
        if load64(d) && !load64(d+72) {
            let dx=load64(d+48)-game_x(p);let dz=load64(d+56)-game_z(p);
            let dy=load64(d+64)+400-eye(p);
            let along=(dx*load64(p+AIM_X)+dy*load64(p+AIM_Y)+dz*load64(p+AIM_Z))/1000000;
            if along>0 && along<=limit {
                let perp2=dist2(dx,dz)+dy*dy-along*along;
                let r=550+along/4;
                if perp2<r*r && scenery_hit(game_x(p),eye(p),game_z(p),dx,dy,dz)>1000000 {
                    let score=as_max(0,perp2)+along*along/16;
                    if !found || score<best {found=d;best=score;}
                }
            }
        }
        i=i+1;
    }
    return found;
}
fn take(p,d) {
    if !d || !load64(d) || load64(d+72) {return 0;}
    let k=load64(d);let replaced=0;
    if k==POTION {store64(p+BOTTLES,load64(p+BOTTLES)+1);}
    else if k==TONIC {store64(p+MANA_BOOST,600);}
    else if k==PLATE || k==CLOAK {
        replaced=load64(p+ROBE);store64(p+ROBE,k);
    }else if k==HELM {
        if load64(p+HELMET) {notice(p,"Helmet equipped");return 0;}
        store64(p+HELMET,1);
    }else {
        let n=1;
        while n<=max_slots && load64(bag(p,n)) {n=n+1;}
        if n>max_slots {notice(p,"Inventory full");return 0;}
        bytes_copy(bag(p,n),d,item_bytes);equip(p,n);
    }
    forget_object(-1-(d-loot)/80);
    if p==self() {sounds=sounds|512;}
    make_item(d,replaced);notice(p,name_of(k));return 1;
}
fn reload(p) {
    let s=hand(p);let cap=capacity(ability(p));
    if cap && ability(p)!=BOMB && load64(s+AMMO)<cap && !load64(s+LOADING) {
        store64(s+LOADING,72);store64(p+CHARGE,0);
    }
}
fn pull_tick(p,held) {
    if !(held&PICK) || stunned(p) || tumbling(p) {store64(p+PULL_ITEM,0);return 0;}
    let slot=load64(p+PULL_ITEM);
    if slot<1 || slot>loot_max {slot=0;}
    else {
        let cur=pickup(slot-1);
        if !load64(cur) || load64(cur+72) {slot=0;}
    }
    if !slot {
        let d=aimed_pickup(p,8500);
        if !d {d=closest_pickup(p);}
        if d {slot=(d-loot)/80+1;store64(p+PULL_ITEM,slot);}
    }
    if !slot {store64(p+PULL_ITEM,0);return 0;}
    let idx=slot-1;let d=pickup(idx);let body=loot_body(idx);
    let tx=game_x(p)+load64(p+AIM_X)*450/1000000;
    let ty=eye(p)-180+load64(p+AIM_Y)*450/1000000;
    let tz=game_z(p)+load64(p+AIM_Z)*450/1000000;
    let dx=tx-game_x(body);let dy=ty-(game_y(body)+260);let dz=tz-game_z(body);
    let dist=render_root(dist2(dx,dz)+dy*dy);
    if dist>11000 {store64(p+PULL_ITEM,0);return 0;}
    if dist<=1150 {
        if take(p,d) {burst(tx,ty,tz,0x72f0ff);store64(p+PULL_ITEM,0);return 1;}
        store64(p+PULL_ITEM,0);return 0;
    }
    let speed=as_clamp(dist/8+135,145,290);
    let dvx=dx*speed/dist;let dvy=dy*speed/dist+14;let dvz=dz*speed/dist;
    let vx=as_clamp(load64(body+72)+(dvx-load64(body+72))*45/100,-320,320);
    let vy=as_clamp(load64(body+40)+(dvy-load64(body+40))*45/100,-180,200);
    let vz=as_clamp(load64(body+80)+(dvz-load64(body+80))*45/100,-320,320);
    if game_y(body)<=ground_y(game_x(body),game_z(body))+20 && vy<48 {vy=48;}
    store64(body+72,vx);store64(body+40,vy);store64(body+80,vz);
    return 1;
}
fn inventory_tick(p,held,pressed) {
    let n=1;
    let advance=!spell_delayed(p);
    while n<=max_slots {
        let s=bag(p,n);
        if advance {countdown(s+WAIT);countdown(s+POWER_CD);}
        if advance && load64(s+LOADING) {
            countdown(s+LOADING);
            if !load64(s+LOADING) {store64(s+AMMO,capacity(load64(s)));}
        }
        n=n+1;
    }
    if pressed&LOCK {
        if ability(p)>GRAVITY && ability(p)!=BUILD_TOOL {
            store64(hand(p)+LOCKED,!load64(hand(p)+LOCKED));
            if load64(hand(p)+LOCKED) {notice(p,"Item locked");}
            else {notice(p,"Item unlocked");}
        }else {notice(p,"Spell bound");}
    }
    if pressed&DROP {
        if rules==CTF && ctf_carrying(p)>=0 {ctf_drop_flag(p,1);}
        else {discard(p);}
    }
    if pressed&PICK {if take(p,closest_pickup(p)) {store64(p+PULL_ITEM,0);}}
    pull_tick(p,held);
    if pressed&RELOAD {reload(p);}
    if pressed&ELIXIR && load64(p+BOTTLES) && mana(p)<10000 {
        countdown(p+BOTTLES);set_mana(p,mana(p)+4500);
        notice(p,"+45 mana");
    }
}
fn init_fighter(i,kind,side,class,x,y,z,yaw) {
    forget_impact(actor(i));
    // A held object belongs to the old occupant until the grab is released.
    if actor_address(i) {release_grab(actor(i));}
    clear_cuts(i);
    require(actor_spawn(i,kind,side,wave),"Invalid actor spawn");
    let p=actor(i);
    bytes_fill(p,0,fighter_bytes);
    game_place(p,x,y,z);
    store64(p+CLASS,class);
    store64(p+24,320);store64(p+32,1800);
    store64(p+ACTIVE,1);store64(p+BOTTLES,1);
    set_angles(p,yaw,0);
    if kind==WIZARD {
        if tick>0 {sfx_actor(p,SFX_SPAWN,415,1000,3);}
        let n=1;
        while n<=max_slots {
            make_item(bag(p,n),starting_ability(class,n));n=n+1;
        }
    }else {
        store64(p+24,390);store64(p+32,2100);
        if kind==SPIDER {store64(p+32,900);}
        if kind==ZOMBIE {store64(p+32,1750);}
    }
    store64(p+MAX_HP,health(p));bounds(p);return p;
}
// Test the whole footprint at the destination, including head clearance.
fn fits(p,x,y,z,h) {return clearance(x,y,z,load64(p+24),h);}
fn clearance(x,y,z,r,h) {
    let i=0;
    if indoor_arena() && y+h>vault_height {return 0;}
    let ceiling=11500;if arena_id==MINISTRY {ceiling=15500;}
    if game_abs(x)>49100 || game_abs(z)>49100 || y< -max_terrain_depth()*ledge || y>ceiling {return 0;}
    while i<load64(solids) {
        let b=solids+16+i*48;
        if game_overlap(x-r,x+r,b,0) && game_overlap(y,y+h,b,8) && game_overlap(z-r,z+r,b,16) {return 0;}
        i=i+1;
    }
    return 1;
}
fn inside_fighter(x,y,z) {
    let i=0;let low=y;
    if !y {low=ground_y(x,z);}
    while i<max_fighters {
        let p=actor(i);
        let r=load64(p+24)+500;
        if living(p) && game_abs(game_x(p)-x)<r && game_abs(game_z(p)-z)<r &&
           game_y(p)<y+1000 && game_y(p)+load64(p+32)>low {return 1;}
        i=i+1;
    }
    return 0;
}
fn trace(p,length) {
    return scenery_hit(game_x(p),eye(p),game_z(p),load64(p+AIM_X)*length/1000000,
        load64(p+AIM_Y)*length/1000000,load64(p+AIM_Z)*length/1000000)*length/1000000;
}
fn blink(p) {
    let d=as_min(12500,trace(p,15000)-480);
    while d>1100 {
        let x=game_x(p)+load64(p+AIM_X)*d/1000000;
        let z=game_z(p)+load64(p+AIM_Z)*d/1000000;
        let top_y=11000;if arena_id==MINISTRY {top_y=14500;}
        let y=as_clamp(game_y(p)+load64(p+AIM_Y)*d/1000000,footing(x,z,load64(p+24)),top_y);
        if fits(p,x,y,z,load64(p+32)) && !inside_fighter(x,y,z) &&
           scenery_hit(game_x(p),eye(p),game_z(p),x-game_x(p),y-game_y(p),z-game_z(p))>1000000 {
            if !spend(p,spell_cost(p,2400)) {return 0;}
            if rules==CTF && ctf_carrying(p)>=0 {ctf_drop_flag(p,0);notice(p,"Blink dropped the flag");}
            burst(game_x(p),eye(p),game_z(p),0x92eaff);
            game_place(p,x,y,z);bounds(p);burst(x,y+900,z,0x92eaff);
            store64(p+ROPE,0);return 1;
        }
        d=d-400;
    }
    notice(p,"No clear landing");return 0;
}
fn frost_touch(p,melt) {
    let d=trace(p,16000);
    if ice_physics && melt {
        if d>=16000 {return 0;}
        return melt_touch(p,last_cell,game_x(p)+load64(p+AIM_X)*d/1000000,game_z(p)+load64(p+AIM_Z)*d/1000000);
    }
    return ice_terrain(last_cell,game_x(p)+load64(p+AIM_X)*d/1000000,
        game_z(p)+load64(p+AIM_Z)*d/1000000,p,melt);
}
// A travelling bolt is prepaid. Only a touch (Melt or a legacy recording)
// charges the caster here, after the cell has been validated.
fn ice_terrain(hit,x,z,caster,melt) {
    let y=0;
    if hit {
        x=cx(hit);z=cz(hit);y=cy(hit)/1000;
        if load8(hit)!=ICE && !melt {y=y+1;}
    }
    x=(x+50500)/1000-50;z=(z+50500)/1000-50;
    let c=site(x,y,z);
    if indoor_arena() && !inside_vault(x,y,z) {return 0;}
    if !c || game_abs(x)>48 || game_abs(z)>48 || inside_fighter(x*1000,y*1000,z*1000) {return 0;}
    if melt {
        if load8(c)!=ICE || !spend(caster,spell_cost(caster,500)) {return 0;}
        put_cell(x,y,z,WATER);
    }else {
        if (load8(c) && load8(c)!=WATER) || (!load8(c) && piece_count>=8192) ||
            (caster && !spend(caster,spell_cost(caster,1400))) {return 0;}
        put_cell(x,y,z,ICE);
    }
    if caster {burst(x*1000,y*1000+700,z*1000,0x89faff);}
    rebuild();return 1;
}
fn ground_tick() {
    let i=0;
    while i<loot_max {
        let d=pickup(i);
        if load64(d) {
            countdown(d+WAIT);countdown(d+POWER_CD);
            if !load64(d+72) {
                let body=loot_body(i);
                if game_y(body)!=ground_y(game_x(body),game_z(body)) || load64(body+72) || load64(body+80) || load64(body+40) || load64(body+88)<0 {
                    drift(body);sync_loot(i);
                }
            }
        }
        i=i+1;
    }
}
