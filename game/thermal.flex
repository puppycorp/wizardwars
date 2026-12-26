import "../flexscript/libs/physics/thermal.flex";

// Coolant deposits, warm air and residual meltwater use the same fixed
// units on fighters and in the world. The simulation owns every timer.
global ice_physics=0;
global surfaces=0;
global surface_revision=0;
global frost_steam=0x046ababc;
global frost_shed=0x0474aae3;
global frost_impact=0x04c3edff;
global frost_beat=22;
global jet_life=16;
global floor_sites=71407;
global pool_ice=1;
global grown_ice=2;
fn chill(p) {return thermal_cold(load64(p+CHILL));}
fn iced(p) {return frozen(p) || (ice_physics && chill(p));}
fn chill_pace(p) {
    let n=chill(p);
    if n<250 {return 1000;}
    return as_max(200,1110-n);
}
fn spell_delayed(p) {return load64(p+SPELL_PHASE)>=1000;}
fn coat_progress(p) {
    let n=chill(p);
    let age=as_clamp(tick-load64(p+COLD_HIT),0,7);
    return n-as_max(0,n-load64(p+COLD_FROM))*(7-age)/7;
}
fn pose_charge(p) {
    if ice_physics && frozen(p) && load64(p+ICE_POSE) {return load64(p+ICE_FRAME);}
    return actor_fire_ticks(seat(p));
}
fn chill_tick(p) {
    countdown(p+THAW_GUARD);
    let q=load64(p+CHILL);
    if !q && !load64(p+SPELL_PHASE) {return 0;}
    if tick%6==0 {
        let heat=0;
        if air_live {
            heat=gas_energy(air_gas(room_point(game_x(p),eye(p),game_z(p))))/8;
        }
        // A locked pose lasts at most two seconds. Sustained hot gas
        // can weaken the frozen layer enough to release it sooner.
        let loss=34;
        if frozen(p) {loss=0;}
        let next=thermal_relax(q,loss,heat,56);
        if frozen(p) && heat && thermal_cold(next)<750 {return shatter_ice(p);}
        if heat && thermal_vapor(q,next)>88 {burst(game_x(p),eye(p),game_z(p),frost_steam);}
        store64(p+CHILL,next);
    }
    // A fractional clock slows recovery and sustained casts. A tap or
    // release is always accepted on its original confirmed input tick.
    let phase=0;let cold=chill(p);
    if cold>=500 && !frozen(p) {phase=load64(p+SPELL_PHASE)%1000+cold/2;}
    store64(p+SPELL_PHASE,phase);
}
fn coat_fighter(p,owner,x,y,z,dose) {
    let id=seat(p);let k=species(p);
    if !living(p) || frozen(p) || actor_immunity(id) || load64(p+THAW_GUARD) ||
        k==CORE || k==TOWER || k==KING {return 0;}
    store64(p+COLD_FROM,coat_progress(p));
    let q=thermal_exchange(load64(p+CHILL),-dose,1000,7);
    store64(p+CHILL,q);store64(owner+HIT,9);
    // Keep the first contact in body coordinates while the target moves.
    if chill(p)<=dose || tick-load64(p+COLD_HIT)>36 {
        let yaw=load64(p+YAW);let dx=x-game_x(p);let dz=z-game_z(p);
        let co=render__cos(yaw);let sn=render__sin(yaw);
        game_vector(p+COLD_SPOT,(dx*co+dz*sn)/1000000,y-game_y(p),(dz*co-dx*sn)/1000000);
    }
    store64(p+COLD_HIT,tick);
    if chill(p)>=1000 {return freeze_fighter(p,owner);}
    if dose>=300 || chill(p)%225<dose {sfx_actor(p,SFX_SHARD,240+chill(p)/3,1230-chill(p)/3,3);}
    return 1;
}
fn freeze_pose(p,pose) {
    store64(p+ICE_YAW,load64(p+YAW));store64(p+ICE_PITCH,load64(p+PITCH));
    store64(p+ICE_FRAME,pose);store64(p+ICE_POSE,as_max(1,tick));
    store64(p+ICE_HELD,load64(p+HELD));store64(p+ICE_CAST,load64(p+CAST));
    store64(p+CHILL,thermal_state(1000,0,0));store64(p+SPELL_PHASE,0);
    store64(p+SKATE_X,0);store64(p+SKATE_Z,0);store64(p+FROST_HELD,0);
}
fn warm_fighter(p) {
    if frozen(p) {return shatter_ice(p);}
    if !ice_physics || !chill(p) {return 0;}
    sfx_actor(p,SFX_THAW,465,1100,3);
    store64(p+CHILL,thermal_exchange(load64(p+CHILL),2200,1000,0));
    store64(p+SPELL_PHASE,0);
    burst(game_x(p),eye(p)-160,game_z(p),frost_steam);
    return 1;
}
fn frost_weapon(p,s,held,pressed) {
    if !((held|pressed)&FIRE) || (held|pressed)&ALT || guarding(p) || stunned(p) || load64(s+LOADING) {
        store64(p+FROST_HELD,0);return 0;
    }
    let duration=load64(p+FROST_HELD)+1;
    if held&FIRE {store64(p+FROST_HELD,as_min(12,duration));}
    if load64(s+WAIT) {return 0;}
    let jet=duration>=10;
    if !jet && load64(s+POWER_CD) {return 0;}
    let cost=spell_cost(p,1400);let k=FROST;let v=600;let life=frost_life;let mass=2;
    if jet {cost=spell_cost(p,145);k=FROST_JET;v=750;life=jet_life;mass=1;}
    if !spend(p,cost) {
        if pressed&FIRE || duration==10 {notice(p,"Need more mana");}
        return 0;
    }
    let b=cast(p,k,v,0,mass,life);
    if !b {set_mana(p,mana(p)+cost);return 0;}
    if jet {store64(s+WAIT,4);store64(p+CHANNEL,FROST_JET);}
    else {store64(s+POWER_CD,frost_beat);store64(s+WAIT,9);}
    return b;
}

// Seven layers of destructible pieces, followed by one layer for paving.
// Each record also stores the local contact and the origin of the ice.
// Pools thaw back into water. Accreted cover melts back to wet paving.
fn surface_tag(c,x,y,z,form) {
    return as_clamp(x-cx(c)+512,0,1023)|(as_clamp(z-cz(c)+512,0,1023)<<10)|
        (as_clamp(y-cy(c)+2048,0,8191)<<20)|(form<<33);
}
fn contact_x(c,tag) {return cx(c)+(tag&1023)-512;}
fn contact_z(c,tag) {return cz(c)+((tag>>10)&1023)-512;}
fn contact_y(c,tag) {return cy(c)+((tag>>20)&8191)-2048;}
fn ice_form(c) {
    if !ice_physics || !surfaces {return 0;}
    return thermal_tag(surfaces,index_of(c))>>33;
}
fn frost_level(c) {
    if !ice_physics || !surfaces || !c {return 0;}
    return thermal_cold(thermal_read(surfaces,index_of(c)));
}
fn surface_checksum(h) {
    let n=thermal_count(surfaces);
    h=mix_word(h,n);let i=0;
    while i<n {
        let key=thermal_key(surfaces,i);
        h=mix_word(h,key);h=mix_word(h,thermal_read(surfaces,key));h=mix_word(h,thermal_tag(surfaces,key));
        i=i+1;
    }
    return h;
}
fn forget_surface(c) {
    if surfaces && thermal_read(surfaces,index_of(c)) {
        thermal_write(surfaces,index_of(c),0,0);surface_revision=surface_revision+1;
    }
}
fn freeze_field() {
    if !surfaces {surfaces=require(thermal_layer(floor_sites+10201),"Thermal sites");}
}
fn ice_stage(cold) {
    if cold>=750 {return 3;}
    if cold>=450 {return 2;}
    if cold>=150 {return 1;}
    return 0;
}
fn sheet_top(c,stage) {
    let base=cy(c);
    if !base && rules==DUNGEON {base=ground_y(cx(c),cz(c));}
    return base+115+stage*36;
}
fn ridge_height(level) {
    if level<600 {return 0;}
    // Eight steps share the resolution of the destructible mask. Both
    // the mesh and collision use this height as the deposit builds up.
    return 102+(level-600)/50*111;
}
fn ice_cap(c) {
    let form=ice_form(c);
    if form==pool_ice {return sheet_top(c,ice_stage(frost_level(c)))-cy(c);}
    if form==grown_ice {return ridge_height(frost_level(c));}
    return 1000;
}
// A sheet can form below a player's boots. Check everyone's headroom
// first so a low ceiling cannot trap them or move only part of a group.
fn raise_sheet(c,stage) {
    let top=sheet_top(c,stage);
    let pass=0;
    while pass<2 {
        let i=0;
        while i<max_fighters {
            let p=actor(i);let r=load64(p+24)+500;
            let y=game_y(p);
            if living(p) && y<top && y+load64(p+32)>piece_base(c) &&
                game_abs(game_x(p)-cx(c))<r && game_abs(game_z(p)-cz(c))<r {
                if !pass {
                    if tumbling(p) || y<top-230 ||
                        !clearance(game_x(p),top,game_z(p),load64(p+24),load64(p+32)) {return 0;}
                }else {
                    store64(p+8,top);
                    if load64(p+40)<=0 {store64(p+40,0);store64(p+48,1);}
                }
            }
            i=i+1;
        }
        pass=pass+1;
    }
    return 1;
}
// Populate the same 8^3 cells used for later impacts and collision.
// Two offset crystalline spines share a fractured foot. No random calls
// or renderer geometry participate in the fracture solve.
fn grow_ridge(c,x,z) {
    let slot=fracture_slot(shapes,c);
    if !slot || load64(slot) {return 0;}
    let m=fracture_reserve(shapes,slot);if !m {return 0;}
    bytes_fill(m,0,64);
    let salt=fracture_hash(seed+index_of(c)*5003+tick);
    let a=as_clamp((x-cx(c)+500)/125,2,5);
    let b=as_clamp((z-cz(c)+500)/125,2,5);
    let i=0;let left=0;
    while i<64 {
        let u=i%8;let v=i/8;
        let h=fracture_hash(salt+i*279);
        let d=as_min(dist2(u-a,v-b),dist2(u-7+a,v-7+b)+1);
        let tall=as_clamp(8-d*2+h%3,0,8);
        if dist2(2*u-7,2*v-7)<55+h%24 {tall=as_max(tall,1+(h/133)%3);}
        let j=0;
        while j<tall {
            let at=m+j*8+v;store8(at,load8(at)|(1<<u));j=j+1;
        }
        left=left+tall;i=i+1;
    }
    store64(m+64,left);fracture_faces(m);
    return fit_cut(shapes,c,0);
}
fn surface_store(key,before,q,tag) {
    let floor=key>=floor_sites;
    let c=grid+32+(key%floor_sites)*8;
    let k=load8(c);let form=tag>>33;
    let cold=thermal_cold(q);let stage=ice_stage(cold);
    let x=cx(c);let y=cy(c);let z=cz(c);
    let ax=contact_x(c,tag);let ay=contact_y(c,tag);let az=contact_z(c,tag);
    if thermal_vapor(before,q)>80 {burst(ax,ay+130,az,frost_steam);}
    let prev=thermal_cold(before);
    if !floor && cold>prev {
        // A solid cannot expand inside a body. Further chilling can
        // resume once the obstruction clears.
        if (k==WATER || form==pool_ice) && stage>ice_stage(prev) && !raise_sheet(c,stage) {return 0;}
        if form==grown_ice && ridge_height(cold)>ridge_height(prev) && inside_fighter(x,y,z) {return 0;}
    }
    if !floor && k==WATER && stage {
        put_cell(x/1000,y/1000,z/1000,ICE);tag=surface_tag(c,ax,ay,az,pool_ice);
    }else if !floor && k==ICE {
        if !cold || (form==pool_ice && !stage) || (form==grown_ice && !ridge_height(cold)) {
            if form==grown_ice {
                // Leave retirement to the structural solver. Do not drop
                // chunks from a surface that has turned to liquid.
                retire_shape(shapes,c);store64(c,0);dirty=1;
                thermal_write(surfaces,key,0,0);key=key+floor_sites;
                tag=surface_tag(c,ax,ground_y(x,z),az,0);
            }else {
                put_cell(x/1000,y/1000,z/1000,WATER);
                tag=surface_tag(c,ax,y+145,az,0);
            }
        }else if (form==pool_ice && ice_stage(prev)!=stage) ||
            (form==grown_ice && ridge_height(cold)!=ridge_height(prev)) {dirty=1;}
    }else if floor && !k && cold>prev && ridge_height(cold) && ay<=100 && ay>= -450 && !inside_fighter(x,0,z) {
        if put_cell(x/1000,0,z/1000,ICE) {
            if grow_ridge(c,ax,az) {
                thermal_write(surfaces,key,0,0);key=index_of(c);tag=surface_tag(c,ax,ay,az,grown_ice);
            }else {store64(c,0);piece_count=piece_count-1;}
        }
    }
    let previous=thermal_read(surfaces,key);
    if previous!=q || thermal_tag(surfaces,key)!=tag {
        // Insulation time is invisible. The surface map only changes
        // with phase, amount or contact position.
        if ((previous^q)&1048575) || thermal_tag(surfaces,key)!=tag {surface_revision=surface_revision+1;}
        thermal_write(surfaces,key,q,tag);
    }
}
fn pool_cell(c) {
    return c && (load8(c)==WATER || (load8(c)==ICE && ice_form(c)==pool_ice));
}
// A splash chills adjoining water. Attenuate from the impact, with
// no diagonal conduction across a dry corner. Slush becomes solid when
// its own site is cold enough, even on a different tick than the centre.
fn chill_pool(c,x,y,z,dose) {
    let a=cx(c)/1000;let b=cz(c)/1000;let h=cy(c)/1000;
    let j= -1;
    while j<=1 {
        let i= -1;
        while i<=1 {
            let other=site(a+i,h,b+j);
            if other!=c && pool_cell(other) &&
                (!i || !j || pool_cell(site(a+i,h,b)) || pool_cell(site(a,h,b+j))) {
                let d=dist2(x-cx(other),z-cz(other));
                let transfer=dose*as_max(0,760-d/3400)/1000;
                if transfer {
                    let key=index_of(other);let old=thermal_read(surfaces,key);
                    let q=thermal_exchange(old,-transfer,1000,22);
                    surface_store(key,old,q,surface_tag(other,x,y,z,ice_form(other)));
                }
            }
            i=i+1;
        }
        j=j+1;
    }
}
// Bake a deposit into the struck face. A cold blast can extinguish a
// flame quickly. A stream does so after a few consecutive contacts.
fn chill_surface(c,x,y,z,jet) {
    let floor=0;
    if !c {
        if game_abs(x)>48500 || game_abs(z)>48500 {return 0;}
        c=grid+32+world_cell(x,z)*8;
        if load8(c)!=WATER {
            let base=ground_y(x,z);
            if vault_upstairs {base=as_max(base,vault_tread(x,z,0));}
            if game_abs(y-base)>300 {return 0;}
            floor=1;
        }
    }
    freeze_field();
    let key=index_of(c)+floor*floor_sites;
    let k=load8(c);let mass=1000;
    if !floor && (k==ROCK || k==BRICK || k==PIER || k==DECK) {mass=1250;}
    let old=thermal_read(surfaces,key);let tag=thermal_tag(surfaces,key);
    // Ice placed by a map has no thaw timer. Re-freezing a partially
    // melted seal restores it to that state. Temporary ice keeps its tag.
    if !floor && k==ICE && !old {return 1;}
    let dose=360;if jet {dose=62;}
    if !floor && pool_cell(c) {chill_pool(c,x,y,z,dose);}
    let q=thermal_exchange(old,-dose,mass,22);
    if !floor && k==ICE && !(tag>>33) && thermal_cold(q)==1000 {
        forget_surface(c);return 1;
    }
    // Frozen moisture expands in cracks. Only the transition into heavy
    // frost strains masonry. Holding the jet cannot mine a tower away.
    if !floor && (k==ROCK || k==BRICK) && thermal_cold(old)<750 && thermal_cold(q)>=750 {
        fracture_damage(c,as_min(16,load8(c+1)-1));
        dirty=1;
    }
    if !floor && k==WOOD && thermal_cold(q)>=160 {
        if load8(c+4) {store8(c+4,0);scenery_revision=scenery_revision+1;burst(x,y,z,frost_steam);}
        store8(timber_heat+index_of(c),148);
    }
    if (tag>>33)!=grown_ice {tag=surface_tag(c,x,y,z,tag>>33);}
    surface_store(key,old,q,tag);
    if dirty {rebuild();}
    return 1;
}
fn heat_surface(c,energy) {
    if !ice_physics || !c {return 0;}
    let key=index_of(c);let old=thermal_read(surfaces,key);let tag=thermal_tag(surfaces,key);
    if !old {
        if load8(c)!=ICE {return 0;}
        freeze_field();old=thermal_state(1000,0,0);tag=surface_tag(c,cx(c),cy(c)+500,cz(c),0);
    }
    surface_store(key,old,thermal_exchange(old,energy,1000,0),tag);
    return 1;
}
fn surface_heat(c,tag,floor) {
    if !air_live {return 0;}
    if floor {return gas_energy(air_gas(room_point(cx(c),contact_y(c,tag)+300,cz(c))))/9;}
    let a=room_piece(c);let dy=air_dy(room_air);let dz=air_dz(room_air);
    let hot=gas_energy(air_gas(a));
    hot=as_max(hot,as_max(gas_energy(air_gas(a-32)),gas_energy(air_gas(a+32))));
    hot=as_max(hot,as_max(gas_energy(air_gas(a-dz)),gas_energy(air_gas(a+dz))));
    hot=as_max(hot,as_max(gas_energy(air_gas(a-dy)),gas_energy(air_gas(a+dy))));
    return hot/10;
}
fn surface_step() {
    // Visit backwards because a fully dry site leaves the active list.
    let i=thermal_count(surfaces);
    while i {
        i=i-1;
        let key=thermal_key(surfaces,i);let old=thermal_read(surfaces,key);
        let tag=thermal_tag(surfaces,key);let floor=key>=floor_sites;
        let c=grid+32+(key%floor_sites)*8;
        let loss=18;
        if !floor {
            if load8(c)==ICE {loss=9;}
            else if load8(c)==WOOD || load8(c)==BRIDGE {loss=24;}
            else {loss=14;}
        }
        let q=thermal_relax(old,loss,surface_heat(c,tag,floor),42);
        surface_store(key,old,q,tag);
    }
}
fn underfoot_ice(p) {
    if !ice_physics || !game_grounded(p) {return 0;}
    let i=world_cell(game_x(p),game_z(p));
    if i<0 || i>=10201 {return 0;}
    let y=game_y(p);
    let key=i+floor_sites;
    let n=0;
    if thermal_read(surfaces,key) && game_abs(contact_y(grid+32+i*8,thermal_tag(surfaces,key))-y)<300 {
        n=thermal_cold(thermal_read(surfaces,key));
    }
    let h=as_clamp((y-1)/1000,0,6);let c=grid+32+(i+h*10201)*8;
    if load8(c)==ICE && game_abs(piece_top(c)-y)<260 {return 1000;}
    if load8(c)==WATER && y<330 {return as_max(n,frost_level(c));}
    if load8(c) && game_abs(piece_top(c)-y)<200 {n=as_max(n,frost_level(c));}
    return n;
}

fn brittle_hit(c,amount) {
    let n=frost_level(c);
    if load8(c)==WOOD {return thermal_brittle(amount,n,920);}
    return thermal_brittle(amount,n,1500);
}
fn brittle_cut(c,r) {
    if load8(c)==WOOD || load8(c)==BRIDGE {return thermal_brittle(r,frost_level(c),430);}
    if load8(c)==ROCK || load8(c)==BRICK || load8(c)==DECK {return thermal_brittle(r,frost_level(c),620);}
    return r;
}
fn melt_touch(p,c,x,z) {
    let key=0;let y=ground_y(x,z);
    if !c {
        if game_abs(x)>48500 || game_abs(z)>48500 {return 0;}
        key=floor_sites+world_cell(x,z);
        if !thermal_cold(thermal_read(surfaces,key)) {return 0;}
    }else {
        if load8(c)!=ICE && !frost_level(c) {return 0;}
        x=cx(c);y=cy(c)+480;z=cz(c);
    }
    if !spend(p,spell_cost(p,500)) {return 0;}
    if c {heat_surface(c,1350);}
    else {
        let q=thermal_read(surfaces,key);
        surface_store(key,q,thermal_exchange(q,1350,1000,0),thermal_tag(surfaces,key));
    }
    burst(x,y+100,z,frost_shed);
    if dirty {rebuild();}
    return 1;
}
