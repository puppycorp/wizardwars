import "ragdoll.flex";
import "ward.flex";

global shots=0;
global shot_max=128;
global shot_bytes=104;
global FIRE_POWER=96;
global explosions=0;
global explosion_next=0;
global explosion_max=16;
global SOURCE=56;
global KIND=64;
global DAMAGE=72;
global MASS=80;
global BOUNCES=88;
global DISARM=24;
global wand_cost=1100;
global wand_life=68;
global FLAME_JET=25;
global reflected=0;
global shield_ticks=18;
fn bolt(i) {return shots+i*shot_bytes;}
fn explosion(i) {return explosions+i*40;}
fn fire_size(power) {return 180+power*5;}
fn blast_radius(power) {return 2000+power*44;}
fn source_actor(address) {
    let id=actor_resolve(address);
    if id<0 {return 0;}
    return actor(id);
}
fn bolt_owner(b) {return source_actor(load64(b+SOURCE));}
fn bolt_color(k) {
    if k==CAST_FLAME || k==FLAME_JET {return 0xff7629;}
    if k==ARC {return 0x4efffa;}
    if k==DISARM {return 0xf96cff;}
    if k==STAFF {return 0xbb83ff;}
    if k==REPLAY {return 0x8cbeff;}
    if k==CROSSBOW {return 0xffd27a;}
    return 0xffdc77;
}
fn hurt_player(p,source,amount) {
    if rules==DUNGEON && source && team(source)==2 && dungeon_floor>1 {
        amount=amount*(100+as_min(160,(dungeon_floor-1)*10))/100;
    }
    let sender=0;
    if source {sender=actor_address(seat(source));}
    return actor_on_damage(actor_address(seat(p)),sender,amount,tick);
}
fn host_helmet(id) {return load64(actor(id)+HELMET)!=0;}
fn host_plate(id) {return load64(actor(id)+ROBE)==PLATE;}
fn host_tower_alive(side) {return living(tower(side));}
// Health and death have already been committed by the receiving actor.
fn host_hit(id,attacker,killed) {
    let p=actor(id);let source=0;
    if attacker>=0 {source=actor(attacker);}
    store64(p+HIDDEN,0);
    store64(p+HURT,16);
    if p==self() {sounds=sounds|8;}
    if source && hostile(p,source) {
        store64(source+HIT,9);
        if killed {
            store64(source+KILLS,load64(source+KILLS)+1);
            if rules==ESCAPE && mission==2 && species(p)==ZOMBIE &&
                dist2(game_x(p)-rune_x(2),game_z(p)-rune_z(2))<64000000 {
                banished=as_min(5,banished+1);
            }
            if source==self() {sounds=sounds|4;}
        }
    }
    if killed {
        if rules==MOBA {lane_death(p,source);}
        if rules==DUNGEON {dungeon_death(p,source);}
        if !(source && sword(ability(source)) && (rag_brute(p) || species(p)==SPIDER)) {
            burst(game_x(p),eye(p),game_z(p),0xffcf70);
        }
        release_grab(p);
        store64(p+ROPE,0);
    }
    return 1;
}
fn facing(p,dx,dz) {
    return dx*render__sin(load64(p+YAW))-dz*render__cos(load64(p+YAW))>
        render_root(dist2(dx,dz))*320000;
}
fn guard_input(p,held,pressed) {
    let k=ability(p);
    let can=k==STAFF || k==KATANA;
    let active=(held&BLOCK) || (can && held&ALT);
    let edge=(pressed&BLOCK) || (can && pressed&ALT);
    actor_on_guard(seat(p),edge,active,k==WARD && (held&ALT),k==WARD && (held&FIRE));
}
fn guard_hit(p,dx,dz,force,reflectable,redirect) {
    let percent=100;
    if ability(p)==WARD {percent=spell_cost(p,100);}
    let outcome=actor_on_impact(seat(p),facing(p,dx,dz),force,reflectable,redirect,percent);
    if outcome==2 {
        reflected=reflected+1;
        if p==self() || range2(p,self())<324000000 {sounds=sounds|32;}
        notice(p,"Reflected");
    }else if outcome==1 {
        if p==self() || range2(p,self())<225000000 {sounds=sounds|128;}
    }else if outcome<0 {notice(p,"Shield broken");return 0;}
    return outcome;
}
// Melee and area attacks have no projectile contact point.
fn defend(p,dx,dz,force,reflectable) {
    let outcome=guard_hit(p,dx,dz,force,reflectable,0);
    if outcome==1 {burst(game_x(p),eye(p),game_z(p),0x6ceeff);}
    return outcome;
}
// The mana fee uses the magnitude of the impulse before rounding recoil.
fn shield_impulse(mass,x,y,z) {return render_root(mass*mass*(dist2(x,z)+y*y));}
// J = m * (v_in - v_out). Round symmetrically to the controller's mm/tick
// after scaling by the mass ratio. Reversing a shot gives twice the impulse
// of stopping it. For an aimed return the lateral and vertical terms matter.
fn shield_velocity(momentum) {
    if momentum<0 {return -((-momentum+wizard_mass/2)/wizard_mass);}
    return (momentum+wizard_mass/2)/wizard_mass;
}
fn shield_recoil(p,mass,dx,dy,dz,paid) {
    let x=shield_velocity(mass*dx);let y=shield_velocity(mass*dy);let z=shield_velocity(mass*dz);
    // Leave position, walls, footing and gravity to the next movement step.
    store64(p+VX,load64(p+VX)+x);
    store64(p+40,load64(p+40)+y);
    store64(p+VZ,load64(p+VZ)+z);
    // Layer the landing thump under the guard chime on heavy impacts.
    if dist2(x,z)+y*y>=60*60 && range2(p,self())<400000000 {sounds=sounds|65536;}
    let push=p+SHIELD_PUSH;
    if load64(p+SHIELD_FLASH)==shield_ticks {
        x=x+game_x(push);y=y+game_y(push);z=z+game_z(push);
        paid=paid+load64(p+SHIELD_PAID);
    }
    game_vector(push,x,y,z);store64(p+SHIELD_PAID,paid);store64(p+SHIELD_FLASH,shield_ticks);
}
fn launch(p,k,speed,amount,mass,life,dx,dy,dz) {
    let i=0;
    while i<shot_max && load64(bolt(i)) {i=i+1;}
    if i==shot_max {return 0;}
    let b=bolt(i);
    if k==CAST_FLAME || k==FLAME_JET {amount=amount*(100+15*skill_rank(p,1))/100;}
    store64(b,life);store64(b+8,game_x(p));store64(b+16,eye(p));store64(b+24,game_z(p));
    store64(b+32,dx*speed/1000000);store64(b+40,dy*speed/1000000);store64(b+48,dz*speed/1000000);
    store64(b+SOURCE,actor_address(seat(p)));store64(b+KIND,k);store64(b+DAMAGE,amount);
    store64(b+MASS,mass);store64(b+BOUNCES,0);store64(b+FIRE_POWER,0);
    store64(p+CAST,12);
    if p==self() || range2(p,self())<625000000 {
        if k==STAFF {sounds=sounds|16384;}
        else if k==CAST_FLAME || k==DISARM {sounds=sounds|256;}
        else {sounds=sounds|1;}
    }
    return b;
}
fn cast(p,k,speed,amount,mass,life) {
    return launch(p,k,speed,amount,mass,life,load64(p+AIM_X),load64(p+AIM_Y),load64(p+AIM_Z));
}
fn area(p,x,y,z,r,amount,hot,exclude) {
    let i=0;
    while i<max_fighters {
        let q=actor(i);
        if q!=exclude && living(q) && hostile(p,q) {
            let dx=game_x(q)-x;let dz=game_z(q)-z;let dy=eye(q)-y;
            let d=render_root(dist2(dx,dz)+dy*dy);
            if d<r && scenery_hit(x,y,z,dx,dy,dz)>1000000 && !defend(q,-dx,-dz,amount*28,0) {
                hurt_player(q,p,as_max(1,amount*(r-d)/r));
            }
        }
        i=i+1;
    }
    i=0;
    while i<piece_count {
        let c=piece(i);let dy=cy(c)+500-y;
        if dist2(cx(c)-x,cz(c)-z)+dy*dy<r*r {
            strike_cell(c,amount,hot,cx(c)-x,cz(c)-z);
        }
        i=i+1;
    }
    burst(x,y,z,0xff963a);
}
fn fire_explosion(owner,x,y,z,power,target) {
    let radius=blast_radius(power);
    area(owner,x,y,z,radius,22+power*3/5,1,target);
    carve_ground(x,y-fire_size(power),z,power);
    let flash=explosion(explosion_next);
    explosion_next=(explosion_next+1)%explosion_max;
    game_vector(flash,x,y,z);store64(flash+24,tick);store64(flash+32,radius);
    if range2(self(),flash)<900000000 {
        sounds=sounds|8192;
        if power>=45 {sounds=sounds|64;}
    }
}
fn fire_weapon(p,s,held,pressed) {
    let alt=(held|pressed)&ALT;
    let id=seat(p);let before=actor_fire_ticks(id);
    let power=actor_firebolt(id,held&FIRE,pressed&FIRE,alt || (pressed&BLOCK) || load64(s+WAIT));
    if guarding(p) || stunned(p) || load64(s+WAIT) {return 0;}
    if alt {
        if spend(p,125) {
            cast(p,FLAME_JET,540,8,1,14);store64(s+WAIT,3);store64(p+CHANNEL,CAST_FLAME);
        }
    }else if power>=0 {
        let b=cast(p,CAST_FLAME,435,35+power*5/9,4+power/15,125);
        if !b {set_mana(p,mana(p)+fire_cost(power));return 0;}
        store64(b+FIRE_POWER,power);
        store64(b+16,as_max(eye(p),game_y(p)+fire_size(power)+20));
        store64(s+WAIT,27);store64(p+HIDDEN,0);
        if power>=45 && range2(p,self())<625000000 {sounds=sounds|64;}
    }else if power== -2 && pressed&FIRE {notice(p,"Need 14 mana");}
    else if p==self() && actor_fire_ticks(id)==fire_limit() && before<fire_limit() {sounds=sounds|512;}
}
fn guard_bolt(b,q,u,h,frontal) {
    let dx=load64(b+32);let dy=load64(b+40);let dz=load64(b+48);
    let mass=load64(b+MASS);
    let can_return=frontal && load64(b+BOUNCES)<5 && parrying(q);
    let rx=0;let ry=0;let rz=0;let redirect=0;
    if can_return {
        let speed=render_root(dist2(dx,dz)+dy*dy);
        let out=ward_sample+24;
        ward_return(q,out,speed,u);
        rx=game_x(out);ry=game_y(out);rz=game_z(out);
        redirect=shield_impulse(mass,dx-rx,dy-ry,dz-rz);
    }
    let before=mana(q);
    let defense=guard_hit(q,-dx,-dz,shield_impulse(mass,dx,dy,dz),can_return,redirect);
    if defense {
        if defense==2 {
            store64(b+SOURCE,actor_address(seat(q)));store64(b+BOUNCES,load64(b+BOUNCES)+1);
            game_vector(b+32,rx,ry,rz);store64(b,as_max(load64(b),32));
            dx=dx-rx;dy=dy-ry;dz=dz-rz;
        }
        store64(q+WARD_U,u);store64(q+WARD_H,h);
        shield_recoil(q,mass,dx,dy,dz,before-mana(q));
    }
    return defense;
}
// Keep the centre of a returned orb at the time of contact. The spark
// and the ripple start on the surface, one core radius away.
fn catch_ward(b,p,t,radius) {
    let x=load64(b+8)+load64(b+32)*t/1000000;
    let y=load64(b+16)+load64(b+40)*t/1000000;
    let z=load64(b+24)+load64(b+48)*t/1000000;
    ward_point(p,x,y,z,radius);
    let u=game_x(ward_sample);let h=game_y(ward_sample);let f=game_z(ward_sample);
    let outcome=guard_bolt(b,p,u,h,1);
    if !outcome {return 0;}
    let color=0x016ceeff;
    if outcome==2 {game_vector(b+8,x,y,z);color=0x01fff29d;}
    else {store64(b,0);}
    let sn=render__sin(load64(p+YAW));let cs=render__cos(load64(p+YAW));
    burst(game_x(p)+(u*cs+f*sn)/1000000,ward_height(p)+h,game_z(p)+(u*sn-f*cs)/1000000,color);
    return 1;
}
fn apply_hit(b,q,owner) {
    let k=load64(b+KIND);
    let dx=load64(b+32);let dy=load64(b+40);let dz=load64(b+48);
    // The full dome can still absorb an attack that missed the front.
    if guarding(q)==2 && guard_bolt(b,q,0,0,0) {return 1;}
    let damaged=hurt_player(q,owner,load64(b+DAMAGE));
    if k==STAFF && damaged && living(q) {wand_impact(q,dx,dy,dz);}
    if k==DISARM {discard(q);}
    if k==ARC {
        store64(q+ARC_HEAT,load64(q+ARC_HEAT)+26);
        if load64(q+ARC_HEAT)>=100 {
            store64(q+ARC_HEAT,0);
            area(owner,game_x(q),eye(q),game_z(q),3400,74,0,0);
        }
    }
    return 0;
}
fn fly(b) {
    let x=load64(b+8);let y=load64(b+16);let z=load64(b+24);
    let dx=load64(b+32);let dy=load64(b+40);let dz=load64(b+48);
    let owner=bolt_owner(b);let k=load64(b+KIND);
    if !owner {store64(b,0);return 0;}
    // Keep tap timing. The hot core expands to the full visible radius
    // as the charge grows and is swept against walls and fighters alike.
    let radius=0;if k==CAST_FLAME {radius=load64(b+FIRE_POWER)*7;}
    let t=scenery_radius(x,y,z,dx,dy,dz,radius);let c=last_cell;
    let target=0;let cover=t;let scan=1;
    while scan {
        let i=0;let first=cover;let panel=0;
        while i<max_fighters {
            let p=actor(i);
            if living(p) && hostile(p,owner) {
                if guarding(p)==1 || (parrying(p) && load64(b+BOUNCES)<5) {
                    let at=ward_contact(p,x,y,z,dx,dy,dz,radius);
                    if at<first {first=at;panel=p;}
                }
                let at=contact_radius(x,y,z,dx,dy,dz,p+BOX,radius);
                if at<t {t=at;target=p;c=0;}
            }
            i=i+1;
        }
        scan=0;
        if panel && first<=t {
            if catch_ward(b,panel,first,radius) {return 0;}
            // A broken ward is now inactive. Trace the same tick through
            // it, without turning a missed body into a free damage hit.
            scan=1;
        }
    }
    if t<=1000000 || load64(b)==1 {
        t=as_min(1000000,t);
        let back=as_max(0,t-8000);
        x=x+dx*back/1000000;y=y+dy*back/1000000;z=z+dz*back/1000000;
        if target && apply_hit(b,target,owner) {burst(x,y,z,0x016ceeff);store64(b,0);return 0;}
        if c {strike_cell(c,load64(b+DAMAGE)*2,k==CAST_FLAME || k==FLAME_JET,dx,dz);}
        if k==CAST_FLAME {fire_explosion(owner,x,y,z,load64(b+FIRE_POWER),target);}
        if k==BOMB {
            area(owner,x,y,z,4200,85,1,target);
            // Fragmentation grenades break the floor on contact.
            // A direct hit up on an actor bursts above the paving.
            if !target && !c && y-ground_y(x,z)<100 {carve_ground(x,y,z,26);}
        }
        if t<1000000 {burst(x,y,z,bolt_color(k));}
        store64(b,0);
    }else if y+dy>60000 || game_abs(x+dx)>60000 || game_abs(z+dz)>60000 {
        store64(b,0);
    }else {
        countdown(b);
        store64(b+8,x+dx);store64(b+16,y+dy);store64(b+24,z+dz);
        if k==BOMB {store64(b+40,dy-8);}
    }
}
fn host_strike(id,strike) {
    let p=actor(id);
    if strike==2 {area(p,game_x(p),eye(p),game_z(p),7700,164,1,0);}
    else {sweep_blade(p);}
}
fn weapon(p,held,pressed) {
    let s=hand(p);let k=load64(s);
    if k==CAST_FLAME {return fire_weapon(p,s,held,pressed);}
    if sword(k) || k==SPEAR {
        let start=0;
        if (pressed&BLOCK) || (k==KATANA && pressed&ALT) {start= -1;}
        else if !guarding(p) && !load64(s+WAIT) && !load64(s+LOADING) {
            let input_bits=held|pressed;
            if k==METHUSELAH && input_bits&ALT && !load64(s+POWER_CD) {
                store64(p+SEA_TIME,95);game_vector(p+SEA_X,game_x(p),game_y(p),game_z(p));
                require(actor_send_strike(actor_address(seat(p)),2),"Duplicate flame strike");
                store64(s+POWER_CD,1800);store64(p+CAST,28);sounds=sounds|1;
            }else if sword(k) && ((input_bits&RELOAD) || (k==METHUSELAH && input_bits&THIRD)) {start=6;}
            else if k==KATANA && input_bits&THIRD {start=3;}
            else if input_bits&FIRE {
                start=1;
                if k==METHUSELAH {start=4;}
                if k==SPEAR {start=5;}
            }
        }
        if vr_blade_direct(p) {
            if start==1 {store64(s+WAIT,14);}
            else if start==6 {store64(s+WAIT,16);}
            else if start>0 {store64(s+WAIT,24);}
        }else {
            if start==1 {store64(s+WAIT,23);}
            else if start==6 {store64(s+WAIT,30);}
            else if start>0 {store64(s+WAIT,49);}
        }
        advance_blade(p,start);
        return 0;
    }
    if k==GRAV_GUN || k==GRAVITY {gravity_tick(p,held,pressed);return 0;}
    if load64(s+WAIT) || load64(s+LOADING) || guarding(p) {return 0;}
    let primary=(held|pressed)&FIRE;let alt=(held|pressed)&ALT;let third=(held|pressed)&THIRD;
    if k==BLINK && pressed&FIRE {
        if blink(p) {store64(s+WAIT,80);sounds=sounds|4;}
    }else if k==FROST && (primary || alt) {
        if change_state(p,alt) {store64(s+WAIT,20);sounds=sounds|4;}
    }else if k==STAFF && (primary || third) {
        let effect=STAFF;if third {effect=DISARM;}
        if spend(p,wand_cost) {cast(p,effect,610,15,2,wand_life);store64(s+WAIT,70);}
    }else if k==BOW {
        if primary && load64(s+AMMO) {store64(p+CHARGE,as_min(60,load64(p+CHARGE)+1));}
        else if load64(p+CHARGE) {
            let charge=load64(p+CHARGE);
            cast(p,k,530+charge*11,25+charge,2,100);
            store64(p+CHARGE,0);countdown(s+AMMO);store64(s+WAIT,16);
        }
    }else if k==CROSSBOW {
        let ammo=load64(s+AMMO);
        let charge=load64(p+CHARGE);
        if alt {
            if !ammo {
                if pressed&ALT {notice(p,"Reload with R");}
            }else if charge<60 {
                let next=as_min(60,charge+1);
                store64(p+CHARGE,next);
                if p==self() && (next==15 || next==30 || next==45 || next==60) {
                    sounds=sounds|512;
                    if next==60 {notice(p,"Crossbow wound");}
                }
            }
        }
        if pressed&FIRE {
            if !ammo {notice(p,"Reload with R");}
            else if load64(p+CHARGE)<60 {notice(p,"Wind up first");}
            else {
                cast(p,CROSSBOW,1450,95,2,110);
                store64(p+CHARGE,0);countdown(s+AMMO);store64(s+WAIT,18);
            }
        }
    }else if capacity(k) && (primary || alt) {
        let ammo=load64(s+AMMO);
        if !ammo {notice(p,"Reload with R");return 0;}
        if k==PULSE && alt {
            if ammo<4 {notice(p,"Reload with R");return 0;}
            cast(p,BOMB,490,70,6,78);store64(s+AMMO,ammo-4);store64(s+WAIT,54);return 1;
        }
        if k==REPLAY && alt {
            if !load64(p+RECORDED) {notice(p,"Mark with primary");return 0;}
            let dx=load64(p+LAST_X)-game_x(p);let dy=load64(p+LAST_Y)-eye(p);let dz=load64(p+LAST_Z)-game_z(p);
            let d=as_max(1,render_root(dist2(dx,dz)+dy*dy));
            launch(p,k,1200,29,1,88,dx*1000000/d,dy*1000000/d,dz*1000000/d);
        }else if primary {
            if k==REPLAY {
                let d=trace(p,48000);let i=0;
                while i<max_fighters {
                    let q=actor(i);
                    if living(q) && hostile(p,q) {
                        let t=contact(game_x(p),eye(p),game_z(p),load64(p+AIM_X)*48/1000,
                            load64(p+AIM_Y)*48/1000,load64(p+AIM_Z)*48/1000,q+BOX);
                        d=as_min(d,t*48/1000);
                    }
                    i=i+1;
                }
                store64(p+LAST_X,game_x(p)+load64(p+AIM_X)*d/1000000);
                store64(p+LAST_Y,eye(p)+load64(p+AIM_Y)*d/1000000);
                store64(p+LAST_Z,game_z(p)+load64(p+AIM_Z)*d/1000000);
                store64(p+RECORDED,1);cast(p,k,1200,29,1,88);
            }else if k==ARC {cast(p,k,780,7,1,70);}
            else if k==BOMB {cast(p,k,510,70,6,74);}
            else {cast(p,k,1500,14,1,80);}
        }else {return 0;}
        countdown(s+AMMO);store64(s+WAIT,6);
        if k==REPLAY {store64(s+WAIT,13);}
        if k==BOMB {
            store64(s+WAIT,48);
            if !load64(s+AMMO) {make_item(s,0);equip(p,1);}
        }
    }
}

// Resolve a thrown object or heavy falling piece once, along its swept
// segment. The guard pays for momentum and a brief grace interval keeps a
// single collapsing column from dealing a full hit for every fragment.
fn impact(body,x,y,z,rx,ry,rz) {
    let dx=game_x(body)-x;let dy=game_y(body)-y;let dz=game_z(body)-z;
    let source=0;let mass=material_mass(load64(body+56));
    if load64(body+IMPACT_TIME) && load64(body+THROWN_BY) {
        source=source_actor(load64(body+THROWN_BY));
    }
    let speed=render_root(dist2(dx,dz)+dy*dy);
    if speed<80 || (!source && (!load64(body+56) || load64(body+THROWN_BY))) {return 0;}
    let force=speed*mass;let damage=as_clamp(force/33,6,56);
    if !source {
        force=force*load64(body+24)/170;
        // Pebbles may scatter across the lane, but only substantial
        // flying debris can wound someone or drain their ward.
        if force<420 {return 0;}
        damage=as_clamp(force/90,4,23);
    }
    let i=0;let target=0;let best=1000001;
    while i<max_fighters {
        let q=actor(i);
        if living(q) && (!source || hostile(source,q)) {
            let at=contact_radius(x,y+load64(body+32)/2,z,dx,dy,dz,q+BOX,load64(body+24));
            // No instant second hit from paving born inside a blast victim.
            if (source || at>0) && at<best {best=at;target=q;}
        }
        i=i+1;
    }
    if !target {return 0;}
    store64(body+IMPACT_TIME,0);store64(body+THROWN_BY,-1);
    if !source {
        if tick<load64(target+DEBRIS_UNTIL) {return 1;}
        store64(target+DEBRIS_UNTIL,tick+19);
    }
    if actor_immunity(seat(target)) {return 1;}
    let impulse=shield_impulse(mass,dx-rx,dy-ry,dz-rz);let before=mana(target);
    if guard_hit(target,-dx,-dz,impulse,0,0) {
        ward_point(target,x+dx*best/1000000,y+load64(body+32)/2+dy*best/1000000,
            z+dz*best/1000000,load64(body+24));
        store64(target+WARD_U,game_x(ward_sample));store64(target+WARD_H,game_y(ward_sample));
        shield_recoil(target,mass,dx-rx,dy-ry,dz-rz,before-mana(target));
        burst(x+dx*best/1000000,y+load64(body+32)/2+dy*best/1000000,z+dz*best/1000000,0x016ceeff);
    }else if hurt_player(target,source,damage) {
        if source {actor_protect(seat(target),15);}
        if species(target)==WIZARD && force>550 {
            store64(target+VX,load64(target+VX)+dx*damage/32);
            store64(target+VZ,load64(target+VZ)+dz*damage/32);
        }
        if !source {notice(target,"Hit by debris");}
        burst(game_x(body),game_y(body)+load64(body+32)/2,game_z(body),0xffd49b);
    }
    return 1;
}
fn fire_hazard(c) {
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if living(p) && game_abs(game_x(p)-cx(c))<1160 && game_abs(game_z(p)-cz(c))<1160 &&
            eye(p)>cy(c)-150 && game_y(p)<=cy(c)+1280 && !actor_immunity(i) {
            hurt_player(p,0,6);actor_protect(i,15);
        }
        i=i+1;
    }
}
