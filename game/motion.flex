import "tether.flex";

// A pull can loosen a load-bearing member, but cannot take a course
// out of it while the rest of the shaft is still supporting the floor.
fn pry_cell(p,c) {
    let m=pillar_at(c);
    if m {
        let dx=game_x(p)-cx(c);let dz=game_z(p)-cz(c);
        let d=as_max(1,as_max(game_abs(dx),game_abs(dz)));
        pillar_hit(m,cx(c)+dx*500/d,cy(c)+500,cz(c)+dz*500/d,32);
        if fracture_reserve_left(m) {notice(p,"Pillar damaged");}
        else {notice(p,"Pillar giving way!");}
        rebuild();return 0;
    }
    pulled_cell=c;
    affect_cell(c,400,0);rebuild();
    let id=pulled_chunk;pulled_cell=0;pulled_chunk=0;
    return id;
}
fn find_grab(p) {
    let chosen=sighted_object(p,12000);
    if !chosen && last_cell && load8(last_cell)!=WATER {
        let c=last_cell;let price=material_mass(load8(c))*240;
        if !spend(p,spell_cost(p,price)) {return 0;}
        chosen=pry_cell(p,c);
    }
    if chosen {
        store64(p+GRAB,chosen);store64(grab_owner(chosen),seat(p)+1);
    }
    return chosen;
}
// Force-based levitation mana cost: opposes gravity (6 mm/tick^2) and penalizes
// fighting the body's current velocity vector by an extra 50% on that component.
fn levitate_cost_for(mass,cvx,cvy,cvz,dvx,dvy,dvz,div) {
    let fx=dvx-cvx;let fy=dvy-(cvy-6);let fz=dvz-cvz;
    let f=render_root(fx*fx+fy*fy+fz*fz);
    let spd=render_root(cvx*cvx+cvy*cvy+cvz*cvz);
    if spd>0 {
        let dot=fx*cvx+fy*cvy+fz*cvz;
        if dot<0 {f=f+(-dot)/spd/2;}
    }
    return as_max(1,mass*f/div);
}
fn gravity_tick(p,held,pressed) {
    let wand=ability(p)==STAFF;
    let id=load64(p+GRAB);
    if !wand && !id && pressed&FIRE {id=find_grab(p);}
    if !id {return 0;}
    if load64(grab_owner(id))!=seat(p)+1 {store64(p+GRAB,0);if wand {store64(p+LEV_DIST,0);}return 0;}
    let mass=grab_mass(id);let body=object_body(id);
    if !wand && pressed&ALT {
        let vx=load64(p+AIM_X)*290/1000000;
        let vy=load64(p+AIM_Y)*230/1000000+35;
        let vz=load64(p+AIM_Z)*290/1000000;
        let cost=levitate_cost_for(mass*12,load64(body+72),load64(body+40),load64(body+80),vx,vy,vz,12);
        if spend(p,spell_cost(p,cost)) {
            store64(body+72,vx);store64(body+40,vy);store64(body+80,vz);
            store64(body+88,6);store64(body+THROWN_BY,actor_address(seat(p)));store64(body+IMPACT_TIME,40);
            release_grab(p);return 1;
        }
    }
    if !wand && pressed&THIRD && spend(p,spell_cost(p,150*mass)) {
        store64(body+88,-3);store64(body+IMPACT_TIME,0);release_grab(p);return 1;
    }
    let spd=render_root(dist2(load64(body+72),load64(body+80))+load64(body+40)*load64(body+40));
    if guarding(p) || (!wand && !(held&FIRE)) {
        if spd>=80 {
            store64(body+88,6);
            store64(body+THROWN_BY,actor_address(seat(p)));
            store64(body+IMPACT_TIME,40);
        }
        release_grab(p);if wand {store64(p+LEV_DIST,0);}return 0;
    }
    let ax=load64(p+AIM_X);let ay=load64(p+AIM_Y);let az=load64(p+AIM_Z);
    if vr_blade_direct(p) {
        let b=tracked_blade(p);
        ax=game_x(b+B_AXIS);ay=game_y(b+B_AXIS);az=game_z(b+B_AXIS);
    }
    // Approach the aim point over several ticks. Sweep the entire body so
    // snapping the camera across a corner cannot pull it through a wall.
    let d=as_min(3700,as_max(0,trace(p,4000)-320));
    let lift=0;
    if wand {
        let ld=load64(p+LEV_DIST);if ld<2400 {ld=4400;}
        d=as_min(ld,as_max(0,trace(p,ld+320)-320));lift=500;
    }
    let dx=game_x(p)+ax*d/1000000-game_x(body);
    let dz=game_z(p)+az*d/1000000-game_z(body);
    let dy=as_clamp(eye(p)+ay*d/1000000+lift-load64(body+32)/2,0,11000)-game_y(body);
    let distance=render_root(dist2(dx,dz)+dy*dy);
    let scale=as_max(1100,distance);
    dx=dx*440/scale;dy=dy*440/scale;dz=dz*440/scale;
    let cost=levitate_cost_for(mass*12,load64(body+72),load64(body+40),load64(body+80),dx,dy,dz,60);
    if distance>16500 || !spend(p,spell_cost(p,cost)) {
        if spd>=80 {
            store64(body+88,6);
            store64(body+THROWN_BY,actor_address(seat(p)));
            store64(body+IMPACT_TIME,40);
        }
        release_grab(p);if wand {store64(p+LEV_DIST,0);}
        if distance<=16500 {notice(p,"Out of mana");}
        return 0;
    }
    store64(body+72,game_sweep(body,solids,0,dx));
    store64(body+80,game_sweep(body,solids,16,dz));
    store64(body+40,game_sweep(body,solids,8,dy));
    let grav=6;if wand {grav= -3;}
    store64(body+88,grav);store64(body+IMPACT_TIME,0);store64(body+THROWN_BY,-1);
    if id<0 {sync_loot(-id-1);}
    let ch=GRAVITY;if wand {ch=LEVITATE;}
    store64(p+CHANNEL,ch);
    return 1;
}
fn move_player(p,held,pressed) {return move_body(p,held,pressed,0);}
// A predicting client moves a scratch body against confirmed terrain.
// Mana, tethers, visibility, effects and inventories only change in a turn.
fn move_body(p,held,pressed,preview) {
    let stance=load64(p+STANCE);
    if pressed&PRONE {if stance==2 {stance=0;}else {stance=2;}}
    if stance!=2 {stance=(held&CROUCH)!=0;}
    let h=1800;
    if stance==1 {h=1220;}
    if stance==2 {h=660;}
    if h<=load64(p+32) || fits(p,game_x(p),game_y(p),game_z(p),h) {
        store64(p+32,h);store64(p+STANCE,stance);
    }else {stance=load64(p+STANCE);}
    let forward=((held&1)!=0)-((held&2)!=0);
    let right=((held&8)!=0)-((held&4)!=0);
    let sn=render__sin(load64(p+YAW));let cs=render__cos(load64(p+YAW));
    let speed=105;
    if held&SPRINT {speed=178;}
    if load64(p+LEV_TARGET) || (ability(p)==STAFF && load64(p+GRAB)) {speed=80;}
    if stance==1 {speed=65;}
    if stance==2 {speed=34;}
    let c=site((game_x(p)+50500)/1000-50,0,(game_z(p)+50500)/1000-50);
    let wy=0;
    if rules==DUNGEON {wy=ground_y(game_x(p),game_z(p));}
    if c && load8(c)==WATER && game_y(p)<wy+330 && frost_level(c)<150 {speed=speed/2;}
    if ice_physics {speed=speed*chill_pace(p)/1000;}
    if forward && right {speed=speed*707/1000;}
    let dx=(sn*forward+cs*right)*speed/1000000;
    let dz=(sn*right-cs*forward)*speed/1000000;
    if ice_physics {
        let slick=underfoot_ice(p);
        dx=thermal_glide(load64(p+SKATE_X),dx,slick);
        dz=thermal_glide(load64(p+SKATE_Z),dz,slick);
    }
    if pressed&DASH && !load64(p+DASH_CD) && ((preview && mana(self())>=1200) || (!preview && spend(p,1200))) {
        if !forward && !right {dx=sn/9000;dz=-cs/9000;}
        let d=as_max(1,render_root(dist2(dx,dz)));
        store64(p+VX,dx*450/d);store64(p+VZ,dz*450/d);
        store64(p+DASH_CD,75);
        if !preview {burst(game_x(p),game_y(p)+500,game_z(p),0x6cbfff);}
    }
    let flying=ability(p)==FLIGHT && (held&(FIRE|ALT)) &&
        ((preview && mana(self())>=spell_cost(p,56)) || (!preview && spend(p,spell_cost(p,56))));
    if flying {
        if !preview && rules==CTF && ctf_carrying(p)>=0 {ctf_drop_flag(p,0);notice(p,"Flight dropped the flag");}
        store64(p+CHANNEL,FLIGHT);
        dx=dx+load64(p+AIM_X)/5200;dz=dz+load64(p+AIM_Z)/5200;
        let lift=load64(p+AIM_Y)/5000+42;
        if held&ALT {lift=-150;}
        store64(p+40,lift);
    }
    if !preview && ability(p)==LASSO {lasso(p,held,pressed);}
    let jump=0;
    if pressed&JUMP && stance!=2 {jump=137;}
    let lev_held=0;
    let vx=as_clamp(load64(p+VX),-490,490);let vz=as_clamp(load64(p+VZ),-490,490);
    if load64(p+LEVITATING) {
        let cid=actor_resolve(load64(p+LEV_OWNER));let caster=0;
        if cid>=0 {caster=actor(cid);}
        let des_vx=0;let des_vz=0;let des_vy=0;let pdist=0;
        if caster {
            let ax=load64(caster+AIM_X);let ay=load64(caster+AIM_Y);let az=load64(caster+AIM_Z);
            if vr_blade_direct(caster) {
                let b=tracked_blade(caster);
                ax=game_x(b+B_AXIS);ay=game_y(b+B_AXIS);az=game_z(b+B_AXIS);
            }
            let ldist=load64(p+LEV_DIST);if ldist<2400 {ldist=4400;}
            let tx=as_clamp(game_x(caster)+ax*ldist/1000000,-49000,49000);
            let tz=as_clamp(game_z(caster)+az*ldist/1000000,-49000,49000);
            let bob=render__sin((tick*6000+seat(p)*47000)%360000)/8000;
            let ty=as_clamp(eye(caster)+ay*ldist/1000000+800+bob,ground_y(tx,tz)+400,10500);
            let pdx=tx-game_x(p);let pdy=ty-game_y(p);let pdz=tz-game_z(p);
            pdist=render_root(dist2(pdx,pdz)+pdy*pdy);
            let tvx=as_clamp(pdx/8,-320,320);let tvz=as_clamp(pdz/8,-320,320);
            let tvy=as_clamp(pdy/10,-160,160);
            des_vx=vx+as_clamp(tvx-vx,-60,60);
            des_vz=vz+as_clamp(tvz-vz,-60,60);
            des_vy=load64(p+40)+as_clamp(tvy-load64(p+40),-50,50);
        }
        let kept=1;
        if !preview {
            let upkeep=levitate_cost_for(63,vx+dx/4,load64(p+40),vz+dz/4,des_vx+dx/5,des_vy,des_vz+dz/5,24);
            if !caster || !living(caster) || stunned(caster) || tumbling(caster) || guarding(caster) || pdist>16500 || !spend(caster,upkeep) {
                store64(p+LEVITATING,0);store64(p+LEV_OWNER,0);store64(p+LEV_DIST,0);store64(p+FLUNG,90);kept=0;
                if caster && load64(caster+LEV_TARGET)==actor_address(seat(p)) {
                    store64(caster+LEV_TARGET,0);
                    if living(caster) && !stunned(caster) && !tumbling(caster) && !guarding(caster) && pdist<=16500 {
                        notice(caster,"Out of mana");
                    }
                }
            }else {store64(caster+CHANNEL,LEVITATE);}
        }
        if kept && caster {
            lev_held=1;
            vx=des_vx;vz=des_vz;store64(p+40,des_vy+6);
            dx=dx/5;dz=dz/5;jump=0;
        }
    }
    let ox=game_x(p);let oz=game_z(p);
    walk_world(p,dx+vx,dz+vz,jump,6);
    if ice_physics {
        // A wall stops a slide. A knockback impulse retains its separate
        // controller velocity and must never be counted a second time.
        let mx=game_x(p)-ox;let mz=game_z(p)-oz;
        store64(p+SKATE_X,as_clamp(mx-vx,as_min(0,dx),as_max(0,dx)));
        store64(p+SKATE_Z,as_clamp(mz-vz,as_min(0,dz),as_max(0,dz)));
    }
    if lev_held {
        let sax=game_x(p)-ox-dx;if game_abs(sax)<game_abs(vx)/2 {vx=sax;}
        let saz=game_z(p)-oz-dz;if game_abs(saz)<game_abs(vz)/2 {vz=saz;}
    }
    if game_y(p)>11000 {store64(p+8,11000);store64(p+40,0);}
    let drag=85;
    if load64(p+ROPE) || load64(p+FLUNG) {drag=98;}
    if lev_held {drag=100;}
    if load64(p+FLUNG) && game_grounded(p) && load64(p+40)<=0 {store64(p+FLUNG,0);drag=85;}
    store64(p+VX,vx*drag/100);store64(p+VZ,vz*drag/100);
    let phase=load64(p+WALK);
    if game_grounded(p) && (dx || dz) {store64(p+WALK,(phase+speed*80)%360000);}
    if preview {return 1;}
    let moving=dx || dz || vx || vz || !game_grounded(p);
    let hidden=load64(p+ROBE)==CLOAK && !moving && !(held&(FIRE|ALT|THIRD)) && !load64(p+HURT);
    if ability(p)==VEIL && held&FIRE && spend(p,spell_cost(p,15+render_root(dist2(dx+vx,dz+vz))/4)) {
        hidden=1;store64(p+CHANNEL,VEIL);
    }
    if rules==CTF && ctf_carrying(p)>=0 {hidden=0;}
    store64(p+HIDDEN,hidden);
    if phase/180000!=load64(p+WALK)/180000 && (game_x(p)!=ox || game_z(p)!=oz) {
        if sfx_enabled {
            if !stance && !hidden {
                let volume=195;if held&SPRINT {volume=330;}
                let pace=1040;
                if vault_upstairs && game_y(p)>0 {pace=820;volume=volume+90;}
                sfx_emit(SFX_FOOT,game_x(p),game_y(p)+90,game_z(p),volume,pace,2,seat(p));
            }
        }else if vault_upstairs {sounds=sounds|vault_footstep(p);}
    }
    bounds(p);
}
