import "ragdoll.flex";
import "impacts.flex";
import "ward.flex";

global shots=0;
global shot_max=128;
global shot_bytes=104;
global FIRE_POWER=96;
global explosions=0;
global explosion_next=0;
global explosion_max=16;
global explosion_bytes=48;
global SOURCE=56;
global KIND=64;
global DAMAGE=72;
global MASS=80;
global BOUNCES=88;
global DISARM=24;
global wand_cost=1100;
global wand_life=68;
global wand_bolt_cost=450;
global wand_bolt_speed=1100;
global wand_bolt_life=52;
global levitate_cost=600;
global levitate_speed=700;
global levitate_life=68;
global levitate_duration=150;
global frost_life=72;
global frost_cooldown=180;
global frost_shatter=0x027dedff;
global FLAME_JET=25;
global reflected=0;
global shield_ticks=18;
fn bolt(i) {return shots+i*shot_bytes;}
fn explosion(i) {return explosions+i*explosion_bytes;}
fn fire_size(power) {return 180+power*5;}
fn blast_radius(power) {return 2000+power*44;}
fn source_actor(address) {
    let id=actor_resolve(address);
    if id<0 {return 0;}
    return actor(id);
}
fn bolt_owner(b) {return source_actor(load64(b+SOURCE));}
fn hot_shot(k) {return k==CAST_FLAME || k==FLAME_JET || k==BOMB;}
fn bolt_color(k) {
    if k==CAST_FLAME || k==FLAME_JET {return 0xff7629;}
    if k==FROST || k==FROST_JET {return 0x7dedff;}
    if k==ARC {return 0x4efffa;}
    if k==PULSE {return 0xff2e3b;}
    if k==DISARM {return 0xf96cff;}
    if k==STAFF {return 0xbb83ff;}
    if k==WAND_BOLT {return 0x72d8ff;}
    if k==LEVITATE {return 0x52ffb8;}
    if k==REPLAY {return 0x8cbeff;}
    if k==CROSSBOW {return 0xffd27a;}
    return 0xffdc77;
}
fn hurt_player(p,source,amount) {
    return hurt_from(p,source,amount,0,0,0,0);
}
fn hurt_from(p,source,amount,spell,dx,dy,dz) {
    if rules==DUNGEON && source && team(source)==2 && dungeon_floor>1 {
        amount=amount*(100+as_min(160,(dungeon_floor-1)*10))/100;
    }
    let sender=0;
    if source {sender=actor_address(seat(source));}
    return actor_damage_from(actor_address(seat(p)),sender,amount,tick,spell,dx,dy,dz);
}
fn host_helmet(id) {return load64(actor(id)+HELMET)!=0;}
fn host_plate(id) {return load64(actor(id)+ROBE)==PLATE;}
fn host_tower_alive(side) {return living(tower(side));}
// Health and death have already been committed by the receiving actor.
fn host_damage(id,attacker,killed,lost,falling,iced,spell,dx,dy,dz) {
    let p=actor(id);
    if impacts {record_impact(p,attacker,killed,lost,falling,iced,spell,dx,dy,dz);}
    if killed {sfx_actor(p,SFX_KO,1240,970,6);}
    else {sfx_actor(p,SFX_HIT,as_min(895,340+lost*13),as_max(810,1090-lost*6),4);}
    return host_hit(id,attacker,killed);
}
fn host_hit(id,attacker,killed) {
    let p=actor(id);let source=0;
    if attacker>=0 {source=actor(attacker);}
    store64(p+HIDDEN,0);
    store64(p+HURT,16);
    if p==self() {sfx_fallback(8);}
    if source && hostile(p,source) {
        store64(source+HIT,9);
        if killed {
            store64(source+KILLS,load64(source+KILLS)+1);
            if rules==ESCAPE && mission==2 && species(p)==ZOMBIE &&
                dist2(game_x(p)-rune_x(2),game_z(p)-rune_z(2))<64000000 {
                banished=as_min(5,banished+1);
            }
            if source==self() {sfx_fallback(4);}
        }
    }
    if killed {
        if ice_physics {bytes_fill(p+CHILL,0,fighter_bytes-CHILL);}
        store64(p+LEVITATING,0);store64(p+LEV_OWNER,0);store64(p+LEV_TARGET,0);store64(p+LEV_DIST,0);store64(p+FLUNG,0);
        if rules==MOBA {lane_death(p,source);}
        if rules==DUNGEON {dungeon_death(p,source);}
        if rules==CTF {ctf_drop_flag(p,0);}
        if !(source && sword(ability(source)) && (rag_brute(p) || species(p)==SPIDER)) {
            let flash=burst(game_x(p),eye(p),game_z(p),0xffcf70);
            if impacts && species(p)==WIZARD {store64(contact_mark(flash),-1);}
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
    if k==STAFF && (pressed&ALT) && !load64(p+WAND_FLICK_CD) && !stunned(p) && !tumbling(p) {
        store64(p+WAND_FLICK,9);store64(p+WAND_FLICK_CD,22);
        store64(p+WAND_FLICK_POWER,2);store64(p+CAST,9);
    }
    let can=k==STAFF || k==KATANA;
    let active=(held&BLOCK) || (can && (held&ALT) && !(k==STAFF && load64(p+WAND_FLICK)));
    let edge=(pressed&BLOCK) || (k==KATANA && (pressed&ALT));
    actor_on_guard(seat(p),edge,active,k==WARD && (held&ALT),k==WARD && (held&FIRE));
}
fn guard_hit(p,dx,dz,force,reflectable,redirect) {
    let percent=100;
    if ability(p)==WARD {percent=spell_cost(p,100);}
    let outcome=actor_on_impact(seat(p),facing(p,dx,dz),force,reflectable,redirect,percent);
    if outcome==2 {
        reflected=reflected+1;
        sfx_actor(p,SFX_PARRY,840,1000,5);
        if p==self() || range2(p,self())<324000000 {sfx_fallback(32);}
        notice(p,"Reflected");
    }else if outcome==1 {
        sfx_actor(p,SFX_GUARD,610,1000,4);
        if p==self() || range2(p,self())<225000000 {sfx_fallback(128);}
    }else if outcome<0 {sfx_actor(p,SFX_SHARD,930,710,5);notice(p,"Shield broken");return 0;}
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
    if dist2(x,z)+y*y>=60*60 && range2(p,self())<400000000 {sfx_fallback(65536);}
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
    if sfx_enabled {
        if k==FLAME_JET {sfx_actor(p,SFX_TORCH,470,955,4);}
        else if k==FROST_JET {sfx_actor(p,SFX_SPRAY,285,970,4);}
        else if k==ARC {sfx_actor(p,SFX_ARC,420,1000,3);}
        else if k==FROST {sfx_actor(p,SFX_ICE,840,1120,4);}
        else if k==CAST_FLAME {sfx_actor(p,SFX_IGNITE,820,910,4);}
        else if k==STAFF || k==DISARM {sfx_actor(p,SFX_WAND,785,670,3);}
        else if k==WAND_BOLT {sfx_actor(p,SFX_WAND,380,1100,3);}
        else if k==LEVITATE {sfx_actor(p,SFX_AIR,770,795,3);}
        else {sfx_actor(p,SFX_PULSE,650,1000,3);}
    }else if p==self() || range2(p,self())<625000000 {
        if k==FROST_JET {sounds=sounds|(1<<34);}
        else if k==STAFF || k==WAND_BOLT || k==FROST {sounds=sounds|16384;}
        else if k==LEVITATE {sounds=sounds|16384|512;}
        else if k==CAST_FLAME || k==DISARM {sounds=sounds|256;}
        else {sounds=sounds|1;}
    }
    return b;
}
fn cast(p,k,speed,amount,mass,life) {
    return launch(p,k,speed,amount,mass,life,load64(p+AIM_X),load64(p+AIM_Y),load64(p+AIM_Z));
}
fn freeze_fighter(p,owner) {
    // The actor cancels its attack on freeze. Capture the sample before
    // that happens so the visible hand or wind-up can stop mid-motion.
    let pose=0;
    if ice_physics {
        pose=actor_fire_ticks(seat(p));
        if species(p)==TROLL || species(p)==ZOMBIE {pose=orc_pose_frame(p,1000);}
    }
    if !actor_ice(actor_address(seat(p)),1) {return 0;}
    if ice_physics {freeze_pose(p,pose);}
    if rules==CTF {ctf_drop_flag(p,0);}
    release_grab(p);stop_tracking(p);clear_cuts(seat(p));
    store64(p+ROPE,0);store64(p+CHARGE,0);store64(p+HIDDEN,0);
    store64(p+CHANNEL,0);store64(p+CAST,0);store64(p+HELD,0);
    store64(p+WAND_FLICK,0);store64(p+WAND_FLICK_POWER,0);
    store64(p+VX,0);store64(p+VZ,0);
    store64(owner+HIT,9);
    sfx_actor(p,SFX_ICE,1050,760,5);
    if range2(p,self())<625000000 {sfx_fallback(1<<25);}
    return 1;
}
fn shatter_ice(p) {return release_ice(p,1);}
fn release_ice(p,hot) {
    if !actor_ice(actor_address(seat(p)),0) {return 0;}
    let event=frost_shatter;
    if ice_physics {
        store64(p+CHILL,0);store64(p+THAW_GUARD,60);store64(p+SPELL_PHASE,0);
        if hot {burst(game_x(p),eye(p),game_z(p),frost_steam);}
        else {event=frost_shed;}
    }
    burst(game_x(p),game_y(p)+load64(p+32)/2,game_z(p),event);
    sfx_actor(p,SFX_SHARD,885,850,5);
    if hot {sfx_actor(p,SFX_THAW,640,950,4);}
    if range2(p,self())<625000000 {sfx_fallback(1<<26);}
    return 1;
}
fn area(p,x,y,z,r,amount,hot,exclude) {
    return area_impact(p,x,y,z,r,amount,hot,exclude,0,0,0,-1,0);
}
fn area_impact(p,x,y,z,r,amount,hot,exclude,vx,vy,vz,power,orb) {
    let i=0;
    while i<max_fighters {
        let q=actor(i);
        if q!=exclude && living(q) && (hostile(p,q) || (hot && iced(q))) {
            let dx=game_x(q)-x;let dz=game_z(q)-z;let dy=eye(q)-y;
            let d=render_root(dist2(dx,dz)+dy*dy);
            if d<r && scenery_hit(x,y,z,dx,dy,dz)>1000000 && !defend(q,-dx,-dz,amount*28,0) {
                if hot && iced(q) {warm_fighter(q);}
                if hostile(p,q) {
                    let spell=ARC;
                    if hot {spell=CAST_FLAME;}
                    // The overload is centred inside its target. Keep the
                    // incoming trajectory there, radial force elsewhere.
                    if !d && orb {dx=load64(orb+32);dy=load64(orb+40);dz=load64(orb+48);}
                    hurt_from(q,p,as_max(1,amount*(r-d)/r),spell,dx,dy,dz);
                }
            }
        }
        i=i+1;
    }
    if detail_enabled {
        blast_pieces(x,y,z,r,hot,vx,vy,vz,power);
        burst(x,y,z,0xff963a);return 1;
    }
    i=0;
    while i<piece_count {
        let c=piece(i);let k=load8(c);let dy=cy(c)+500-y;
        if k==DECK || k==BRIDGE {dy=cy(c)+1000-vault_deck_thickness/2-y;}
        let d2=dist2(cx(c)-x,cz(c)-z)+dy*dy;
        if d2<r*r {
            // A direct tap punches one brick. Larger blasts cut a
            // rounded opening, leaving damaged masonry around the edge.
            let hit=amount;
            if k==BRICK || k==DECK || k==BRIDGE || k==PIER {hit=amount*2*(r-render_root(d2))/r;}
            if hit {strike_cell(c,hit,hot,cx(c)-x,cz(c)-z);}
        }
        i=i+1;
    }
    burst(x,y,z,0xff963a);
}
fn spawn_explosion(x,y,z,radius,style) {
    if fire_physics {room_blast(x,y,z,radius,style);}
    sfx_emit(SFX_BLAST,x,y,z,1040+radius/10,as_clamp(1210-radius/14,750,1110),6,-1);
    if style==1 {sfx_emit(SFX_SURGE,x,y,z,770,865,5,-1);}
    else {sfx_emit(SFX_EMBERS,x,y,z,600,810,3,-1);}
    let flash=explosion(explosion_next);
    explosion_next=(explosion_next+1)%explosion_max;
    game_vector(flash,x,y,z);store64(flash+24,tick);store64(flash+32,radius);store64(flash+40,style);
    return flash;
}
fn fire_explosion(owner,x,y,z,power,target,dx,dy,dz) {
    let radius=blast_radius(power);
    area_impact(owner,x,y,z,radius,22+power*3/5,1,target,dx,dy,dz,power,0);
    carve_ground(x,y-fire_size(power),z,power);
    let flash=spawn_explosion(x,y,z,radius,0);
    if range2(self(),flash)<900000000 {
        sfx_fallback(8192);
        if power>=45 {sfx_fallback(64);}
    }
}
fn fire_weapon(p,s,held,pressed) {
    let alt=(held|pressed)&ALT;
    let id=seat(p);let before=actor_fire_ticks(id);
    if spell_delayed(p) && (held&FIRE) && !alt && !guarding(p) && !stunned(p) && !(pressed&BLOCK) {return 0;}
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
        if power>=45 {
            sfx_actor(p,SFX_AIR,620,740,3);
            if range2(p,self())<625000000 {sfx_fallback(64);}
        }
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
fn wand_contact(p,x,y,z,dx,dy,dz,r) {
    let tracked=vr_blade_direct(p);
    let count=1;let best=1000001;let rad=620+r;
    let gx=0;let gy=0;let gz=0;let ax=0;let ay=0;let az=0;
    if tracked {
        let wb=tracked_blade(p);
        gx=game_x(wb);gy=game_y(wb);gz=game_z(wb);
        ax=game_x(wb+B_AXIS);ay=game_y(wb+B_AXIS);az=game_z(wb+B_AXIS);
        count=3;rad=400+r;
    }else {
        if !facing(p,-dx,-dz) {return 1000001;}
        let speed=render_root(dist2(dx,dz)+dy*dy);
        if (game_x(p)-x)*dx+(game_z(p)-z)*dz< -200*speed {return 1000001;}
        gx=game_x(p)+load64(p+AIM_X)*700/1000000;
        gy=eye(p)-160+load64(p+AIM_Y)*700/1000000;
        gz=game_z(p)+load64(p+AIM_Z)*700/1000000;
    }
    let j=0;
    while j<count {
        let dist=j*220;if j==2 {dist=420;}
        let cx=gx+ax*dist/1000000;let cy=gy+ay*dist/1000000;let cz=gz+az*dist/1000000;
        let hit=1000001;
        if game_abs(x-cx)<=rad+game_abs(dx) && game_abs(y-cy)<=rad+game_abs(dy) && game_abs(z-cz)<=rad+game_abs(dz) {
            let ox=x-cx;let oy=y-cy;let oz=z-cz;
            let c=ox*ox+oy*oy+oz*oz-rad*rad;
            if c<=0 {hit=0;}
            else {
                let a=dx*dx+dy*dy+dz*dz;
                let b=ox*dx+oy*dy+oz*dz;
                if a && b<0 {
                    let disc=b*b-a*c;
                    if disc>=0 {
                        let num= -b-render_root(disc);
                        if num>=0 && num<=a {hit=num*1000000/a;}
                    }
                }
            }
        }
        best=as_min(best,hit);
        j=j+1;
    }
    if !tracked || best>1000000 {return best;}
    let mx=gx+ax*210/1000000;let my=gy+ay*210/1000000;let mz=gz+az*210/1000000;
    if dx*(mx-x)+dy*(my-y)+dz*(mz-z)>0 || (best==0 && (game_x(p)-x)*dx+(game_z(p)-z)*dz>=0) {return best;}
    return 1000001;
}
fn catch_wand(b,p,t,radius) {
    let x=load64(b+8)+load64(b+32)*t/1000000;
    let y=load64(b+16)+load64(b+40)*t/1000000;
    let z=load64(b+24)+load64(b+48)*t/1000000;
    let dx=load64(b+32);let dy=load64(b+40);let dz=load64(b+48);
    let mass=load64(b+MASS);
    let speed=render_root(dist2(dx,dz)+dy*dy);
    let can_reflect=load64(p+WAND_FLICK)>=4 && load64(p+WAND_FLICK_POWER)>=2 && load64(b+BOUNCES)<5;
    if can_reflect {
        let ox=load64(p+AIM_X);let oy=load64(p+AIM_Y);let oz=load64(p+AIM_Z);
        if vr_blade_direct(p) {
            let wb=tracked_blade(p);
            let ax=game_x(wb+B_AXIS);let ay=game_y(wb+B_AXIS);let az=game_z(wb+B_AXIS);
            if -(ax*dx+ay*dy+az*dz)>speed*350000 {ox=ax;oy=ay;oz=az;}
        }
        let rx=ox*speed/1000000;let ry=oy*speed/1000000;let rz=oz*speed/1000000;
        let cost=as_max(200,shield_impulse(mass,dx-rx,dy-ry,dz-rz)/6);
        if spend(p,cost) {
            store64(b+SOURCE,actor_address(seat(p)));
            store64(b+BOUNCES,load64(b+BOUNCES)+1);
            game_vector(b+8,x,y,z);game_vector(b+32,rx,ry,rz);
            store64(b,as_max(load64(b),40));
            reflected=reflected+1;
            store64(p+WAND_FLICK,0);store64(p+WAND_FLICK_POWER,0);store64(p+CAST,10);
            store64(p+WAND_FLICK_CD,as_min(load64(p+WAND_FLICK_CD),5));
            burst(x,y,z,0x01fff29d);
            sfx_actor(p,SFX_PARRY,855,1240,5);
            if p==self() || range2(p,self())<324000000 {sfx_fallback(32|16384);}
            notice(p,"Wand reflected");
            return 1;
        }
    }
    let block_cost=as_max(150,shield_impulse(mass,dx,dy,dz)/6);
    if spend(p,block_cost) {
        store64(b,0);
        store64(p+WAND_FLICK,0);store64(p+WAND_FLICK_POWER,0);store64(p+CAST,8);
        burst(x,y,z,0x0192eaff);
        sfx_actor(p,SFX_GUARD,610,1000,4);
        if p==self() || range2(p,self())<225000000 {sfx_fallback(128);}
        notice(p,"Wand blocked");
        return 1;
    }
    store64(p+WAND_FLICK,0);store64(p+WAND_FLICK_POWER,0);
    notice(p,"Out of mana");
    return 0;
}
fn apply_hit(b,q,owner) {return impact_on_actor(b,q,owner,game_x(b+8),game_y(b+8),game_z(b+8));}
fn can_shatter(owner,q) {
    return precise_hits && owner && species(q)==WIZARD && frozen(q) &&
        hostile(owner,q) && !load64(q+THAW_GUARD) && !actor_immunity(seat(q));
}
fn impact_on_actor(b,q,owner,x,y,z) {
    let k=load64(b+KIND);
    let dx=load64(b+32);let dy=load64(b+40);let dz=load64(b+48);
    // The full dome can still absorb an attack that missed the front.
    if guarding(q)==2 && guard_bolt(b,q,0,0,0) {return 1;}
    if k==FROST || k==FROST_JET {
        // A separate, aimed bolt can break a complete freeze. Channelled
        // mist only builds the coating, even on the first fully frozen tick.
        if k==FROST && can_shatter(owner,q) {
            if hurt_from(q,owner,lethal_damage(q),FROST,dx,dy,dz) {notice(owner,"Shattered!");}
            return 0;
        }
        if ice_physics {
            let dose=360;if k==FROST_JET {dose=56;}
            coat_fighter(q,owner,x,y,z,dose);
        }else {freeze_fighter(q,owner);}
        return 0;
    }
    if hot_shot(k) && iced(q) {
        warm_fighter(q);
        if !hostile(q,owner) {return 0;}
    }
    let damaged=hurt_from(q,owner,load64(b+DAMAGE),k,dx,dy,dz);
    if k==STAFF && damaged && living(q) {wand_impact(q,dx,dy,dz);}
    if k==LEVITATE && damaged && living(q) {
        let sp=species(q);
        if sp!=CORE && sp!=TOWER && sp!=KING && !tumbling(q) {
            let m=wizard_mass;
            if sp==TROLL {m=110;}
            else if sp==ZOMBIE {m=68;}
            else if sp==SPIDER {m=36;}
            else if sp!=WIZARD {m=45;}
            let cvx=load64(q+VX);let cvy=load64(q+40);let cvz=load64(q+VZ);
            let dvx=cvx*70/100;let dvz=cvz*70/100;
            let cap_cost=levitate_cost_for(m,cvx,cvy,cvz,dvx,115,dvz,10);
            if spend(owner,cap_cost) {
                let qaddr=actor_address(seat(q));
                let oaddr=actor_address(seat(owner));
                let prev_id=actor_resolve(load64(owner+LEV_TARGET));
                if prev_id>=0 {
                    let prev=actor(prev_id);
                    if prev!=q && load64(prev+LEV_OWNER)==oaddr {
                        store64(prev+LEVITATING,0);store64(prev+LEV_OWNER,0);store64(prev+LEV_DIST,0);
                        store64(prev+FLUNG,90);
                    }
                }
                let old_cid=actor_resolve(load64(q+LEV_OWNER));
                if old_cid>=0 {
                    let old_c=actor(old_cid);
                    if old_c!=owner && load64(old_c+LEV_TARGET)==qaddr {store64(old_c+LEV_TARGET,0);}
                }
                let ldist=as_clamp(render_root(range2(owner,q)),2400,12000);
                release_grab(owner);
                store64(q+LEV_OWNER,oaddr);store64(owner+LEV_TARGET,qaddr);
                store64(q+LEVITATING,levitate_duration);
                store64(q+LEV_DIST,ldist);store64(q+FLUNG,0);
                store64(q+VX,dvx);store64(q+40,115);store64(q+VZ,dvz);
                release_grab(q);store64(q+ROPE,0);
                if q==self() || range2(q,self())<625000000 {sounds=sounds|512|32;}
                notice(q,"Levitated");
            }else {notice(owner,"Need more mana");}
        }
    }
    if k==DISARM {
        if rules==CTF && ctf_carrying(q)>=0 {ctf_drop_flag(q,0);}
        else {discard(q);}
    }
    if k==ARC {
        store64(q+ARC_HEAT,load64(q+ARC_HEAT)+26);
        let heat=load64(q+ARC_HEAT);
        if heat<35 {sfx_actor(q,SFX_SPARK,470,1000,4);}
        else if heat<70 {sfx_actor(q,SFX_CHARGE,575,1000,4);}
        else if heat<100 {sfx_actor(q,SFX_SURGE,765,1000,5);}
        if heat>=100 {
            store64(q+ARC_HEAT,0);
            area_impact(owner,game_x(q),eye(q),game_z(q),3400,74,0,0,0,0,0,-1,b);
            let flash=spawn_explosion(game_x(q),eye(q),game_z(q),3400,1);
            if range2(self(),flash)<900000000 {sfx_fallback(8192);}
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
        let i=0;let first=cover;let panel=0;let panel_kind=0;
        while i<max_fighters {
            let p=actor(i);
            if living(p) && (hostile(p,owner) || (p!=owner && hot_shot(k) && iced(p))) {
                if ability(p)==STAFF && load64(p+WAND_FLICK)>0 {
                    let at=wand_contact(p,x,y,z,dx,dy,dz,radius);
                    if at<first {first=at;panel=p;panel_kind=2;}
                }
                if guarding(p)==1 || (parrying(p) && load64(b+BOUNCES)<5) {
                    let at=ward_contact(p,x,y,z,dx,dy,dz,radius);
                    if at<first {first=at;panel=p;panel_kind=1;}
                }
                let at=contact_radius(x,y,z,dx,dy,dz,p+BOX,radius);
                if at<t {t=at;target=p;c=0;}
            }
            i=i+1;
        }
        scan=0;
        if panel && first<=t {
            if panel_kind==2 {
                if catch_wand(b,panel,first,radius) {return 0;}
            }else if catch_ward(b,panel,first,radius) {return 0;}
            // A broken ward or exhausted flick is now inactive. Trace the same tick
            // through it, without turning a missed body into a free damage hit.
            scan=1;
        }
    }
    let hit_obj=0;
    if k==LEVITATE {
        let a=dx*dx+dy*dy+dz*dz;
        let li=0;
        let count=prop_count();
        while li<count {
            let obj_id=free_prop(li);let body=0;
            if obj_id {body=object_body(obj_id);}
            if body {
                let rad=load64(body+24)+220;
                let cx=game_x(body);let cy=game_y(body)+load64(body+32)/2;let cz=game_z(body);
                if game_abs(x-cx)<=rad+game_abs(dx) && game_abs(y-cy)<=rad+game_abs(dy) && game_abs(z-cz)<=rad+game_abs(dz) {
                    let ox=x-cx;let oy=y-cy;let oz=z-cz;
                    let cc=ox*ox+oy*oy+oz*oz-rad*rad;
                    let hit=1000001;
                    if cc<=0 {hit=0;}
                    else {
                        let bb=ox*dx+oy*dy+oz*dz;
                        if a && bb<0 {
                            let disc=bb*bb-a*cc;
                            if disc>=0 {
                                let num= -bb-render_root(disc);
                                if num>=0 && num<=a {hit=num*1000000/a;}
                            }
                        }
                    }
                    if hit<t && (!loose_handle(obj_id) || loose_visible(body,x,y,z)) {t=hit;target=0;c=0;hit_obj=obj_id;}
                }
            }
            li=li+1;
        }
    }
    if t<=1000000 || load64(b)==1 {
        let contact_time=t;
        t=as_min(1000000,t);
        let back=as_max(0,t-8000);
        x=x+dx*back/1000000;y=y+dy*back/1000000;z=z+dz*back/1000000;
        let hp=0;
        if target && impacts {hp=health(target);}
        if target && impact_on_actor(b,target,owner,x,y,z) {burst(x,y,z,0x016ceeff);store64(b,0);return 0;}
        // Expiring in midair has no impact. A jet's pressure is continuous.
        if sfx_enabled && !target && contact_time<=1000000 && k!=FROST_JET && k!=FLAME_JET {
            let surface=ROCK;if c {surface=load8(c);}
            if k==FROST {sfx_emit(SFX_SHARD,x,y,z,610,1100,3,-1);}
            else {sfx_material(surface,x,y,z,as_min(490,200+load64(b+DAMAGE)*5),1040,1);}
        }
        if fire_physics && k==FLAME_JET && contact_time<=1000000 {room_jet(x,y,z,dx,dy,dz);}
        if k==FROST || k==FROST_JET {
            if contact_time<=1000000 {
                if ice_physics {
                    if k==FROST {
                        room_frost(x,y,z,c);
                        if dist2(x-game_x(self()),z-game_z(self()))<625000000 {sfx_fallback(1<<35);}
                    }
                    else {room_pulse(x,y,z,1420,0,-4100,-3600,270);}
                    if !target {chill_surface(c,x,y,z,k==FROST_JET);}
                    // Retain a short-lived wake at contact. Its maximum
                    // length is the distance travelled since spawning.
                    let mist=burst(x,y,z,frost_impact);
                    game_vector(mist+40,dx,dy,dz);
                    let life=jet_life;if k==FROST {life=frost_life;}
                    let tail=(life-load64(b))*1000+t/1000;
                    if load64(b+BOUNCES) {tail=as_min(tail,980);}
                    store64(mist+64,as_clamp(tail-500,0,4250));
                }else {
                    if fire_physics {room_frost(x,y,z,c);}
                    if !target {ice_terrain(c,x,z,0,0);}
                    burst(x,y,z,bolt_color(k));
                }
            }
            store64(b,0);return 0;
        }
        // A levitation hit pries the support below. An ordinary strike
        // here would create a chip and immediately grab it instead.
        if c && (!detail_enabled || (k!=CAST_FLAME && k!=BOMB)) && !(k==LEVITATE && pillar_at(c)) {
            if ice_physics && k==FLAME_JET && load8(c)==ICE {heat_surface(c,315);}
            else {strike_point(c,x,y,z,load64(b+DAMAGE)*2,k==CAST_FLAME || k==FLAME_JET,dx,dy,dz,0);}
        }
        if k==LEVITATE && !target {
            if !hit_obj {
                let best_d2=1800*1800;let li=0;
                let count=prop_count();
                while li<count {
                    let obj_id=free_prop(li);let body=0;
                    if obj_id {body=object_body(obj_id);}
                    if body {
                        let ldy=game_y(body)-y;
                        let d2=dist2(game_x(body)-x,game_z(body)-z)+ldy*ldy;
                        if d2<best_d2 && (!loose_handle(obj_id) || loose_visible(body,x,y,z)) {best_d2=d2;hit_obj=obj_id;}
                    }
                    li=li+1;
                }
            }
            if !hit_obj && c && load8(c) && load8(c)!=WATER {
                let rprice=spell_cost(owner,material_mass(load8(c))*240);
                if spend(owner,rprice) {
                    hit_obj=pry_cell(owner,c);
                }else {notice(owner,"Need more mana");}
            }
            if hit_obj {
                let body=object_body(hit_obj);
                let m=grab_mass(hit_obj)*12;
                let bvx=load64(body+72);let bvy=load64(body+40);let bvz=load64(body+80);
                let ocost=levitate_cost_for(m,bvx,bvy,bvz,bvx/2,75,bvz/2,14);
                if spend(owner,ocost) {
                    store64(body+88,-3);store64(body+72,bvx/2);store64(body+40,75);store64(body+80,bvz/2);
                    store64(body+IMPACT_TIME,0);
                    if living(owner) && ability(owner)==STAFF && !stunned(owner) && !tumbling(owner) && !guarding(owner) {
                        let prev_id=actor_resolve(load64(owner+LEV_TARGET));
                        if prev_id>=0 {
                            let prev=actor(prev_id);
                            if load64(prev+LEV_OWNER)==actor_address(seat(owner)) {
                                store64(prev+LEVITATING,0);store64(prev+LEV_OWNER,0);store64(prev+LEV_DIST,0);
                                store64(prev+FLUNG,90);
                            }
                        }
                        store64(owner+LEV_TARGET,0);
                        release_grab(owner);
                        store64(owner+GRAB,hit_obj);store64(grab_owner(hit_obj),seat(owner)+1);
                        if loose_handle(hit_obj) {grip_loose(body);}
                        let odist=as_clamp(render_root(dist2(game_x(body)-game_x(owner),game_z(body)-game_z(owner))),2400,10000);
                        store64(owner+LEV_DIST,odist);
                    }
                    if hit_obj<0 {sync_loot(-hit_obj-1);}
                }else {notice(owner,"Need more mana");}
            }
        }
        if k==CAST_FLAME {
            if !c {dx=0;dy=0;dz=0;}
            fire_explosion(owner,x,y,z,load64(b+FIRE_POWER),target,dx,dy,dz);
        }
        if k==BOMB {
            area(owner,x,y,z,4200,85,1,target);
            // Fragmentation grenades break the floor on contact.
            // A direct hit up on an actor bursts above the paving.
            if !target && !c && y-ground_y(x,z)<100 {carve_ground(x,y,z,26);}
            let flash=spawn_explosion(x,y,z,4200,0);
            if range2(self(),flash)<900000000 {sfx_fallback(8192);}
        }
        if t<1000000 {
            let hit=burst(x,y,z,bolt_color(k));
            if target && impacts {mark_contact(hit,target,load64(b+32),load64(b+48),hp-health(target));}
        }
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
fn weapon(p,held,pressed,spell_btn) {
    let s=hand(p);let k=load64(s);
    if k==FROST && ice_physics {
        let b=frost_weapon(p,s,held,pressed);
        if !((held|pressed)&ALT) {return b;}
    }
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
    if k==GRAVITY {gravity_tick(p,held,pressed);return 0;}
    if k==STAFF && load64(p+GRAB) {
        let gbody=object_body(load64(p+GRAB));
        if spell_btn || guarding(p) {
            let spd=render_root(dist2(load64(gbody+72),load64(gbody+80))+load64(gbody+40)*load64(gbody+40));
            if spd>=80 {fling_body(gbody,p);}
            release_grab(p);store64(p+LEV_DIST,0);
            if spell_btn {notice(p,"Released");return 0;}
        }else {gravity_tick(p,FIRE,0);}
    }
    if k==STAFF && spell_btn && load64(p+LEV_TARGET) {
        let tid=actor_resolve(load64(p+LEV_TARGET));
        if tid>=0 {
            let tq=actor(tid);
            if load64(tq+LEV_OWNER)==actor_address(seat(p)) {
                store64(tq+LEVITATING,0);store64(tq+LEV_OWNER,0);store64(tq+LEV_DIST,0);
                store64(tq+FLUNG,90);
            }
        }
        store64(p+LEV_TARGET,0);
        notice(p,"Released");
        return 0;
    }
    if load64(s+WAIT) || load64(s+LOADING) || guarding(p) {return 0;}
    let primary=(held|pressed)&FIRE;let alt=(held|pressed)&ALT;let third=(held|pressed)&THIRD;let reload=(held|pressed)&RELOAD;
    if k==BLINK && pressed&FIRE {
        if blink(p) {store64(s+WAIT,80);sounds=sounds|4;}
    }else if k==FROST && (alt || (primary && replay_playing && game_replay_protocol(replay_player)==protocol_instant_frost)) {
        if frost_touch(p,alt) {store64(s+WAIT,20);sounds=sounds|4;}
    }else if k==FROST && primary && !load64(s+POWER_CD) {
        let cost=spell_cost(p,1400);
        if spend(p,cost) {
            if cast(p,FROST,600,0,2,frost_life) {
                store64(s+POWER_CD,frost_cooldown);store64(s+WAIT,20);
            }else {set_mana(p,mana(p)+cost);}
        }else if pressed&FIRE {notice(p,"Need more mana");}
    }else if k==STAFF && (primary || third || reload || spell_btn) {
        let effect=WAND_BOLT;let cost=wand_bolt_cost;let speed=wand_bolt_speed;let life=wand_bolt_life;let wait=14;let dmg=15;
        if spell_btn {
            effect=LEVITATE;cost=levitate_cost;speed=levitate_speed;life=levitate_life;wait=55;dmg=5;
        }else if !primary {
            effect=STAFF;if reload {effect=DISARM;}
            cost=wand_cost;speed=610;life=wand_life;wait=70;
        }
        if spend(p,cost) {
            let shot=0;
            if vr_blade_direct(p) {
                let b=tracked_blade(p);
                shot=launch(p,effect,speed,dmg,2,life,game_x(b+B_AXIS),game_y(b+B_AXIS),game_z(b+B_AXIS));
                if shot {
                    let ex=game_x(p);let ey=eye(p);let ez=game_z(p);
                    let tx=game_x(b+B_TIP);let ty=game_y(b+B_TIP);let tz=game_z(b+B_TIP);
                    let clear=scenery_hit(ex,ey,ez,tx-ex,ty-ey,tz-ez);
                    if clear>1000000 {game_vector(shot+8,tx,ty,tz);}
                    else {
                        let back=as_max(0,clear-50000);
                        game_vector(shot+8,ex+(tx-ex)*back/1000000,ey+(ty-ey)*back/1000000,ez+(tz-ez)*back/1000000);
                    }
                }
            }else {shot=cast(p,effect,speed,dmg,2,life);}
            if shot {store64(s+WAIT,wait);}
            else {set_mana(p,mana(p)+cost);}
        }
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
    let loose=loose_body(body);
    if loose {mass=loose_mass(body);}
    if load64(body+IMPACT_TIME) && load64(body+THROWN_BY) {source=source_actor(load64(body+THROWN_BY));}
    let speed=render_root(dist2(dx,dz)+dy*dy);
    if speed<80 || (!source && (loose || !load64(body+56) || load64(body+THROWN_BY))) {return 0;}
    let force=speed*mass;let damage=as_clamp(force/33,6,56);
    if !source {
        force=force*load64(body+24)/170;
        // Pebbles may scatter across the lane, but only substantial
        // flying debris can wound someone or drain their ward.
        if force<420 {return 0;}
        damage=as_clamp(force/90,4,23);
    }
    let i=0;let target=0;let best=1000001;let headshot=0;
    let heavy=precise_hits && !loose && load64(body+56)==ROCK && load64(body+24)>=120 && speed>=190;
    let center=y+load64(body+32)/2;
    while i<max_fighters {
        let q=actor(i);
        if living(q) && (!source || hostile(source,q)) {
            let at=contact_radius(x,center,z,dx,dy,dz,q+BOX,load64(body+24));
            let skull=0;
            if heavy && at<best && species(q)==WIZARD {
                skull=rock_skull(q,x,center,z,dx,dy,dz,load64(body+24),at);
                if skull<0 {at=1000001;}
                else if skull {at=skull-1;}
            }
            // No instant second hit from paving born inside a blast victim.
            if (source || at>0) && at<best {best=at;target=q;headshot=skull>0;}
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
    }else if headshot {
        let skull=wizard_skull(target);let icy=frozen(target);
        game_vector(hit_point(2),game_x(skull),game_y(skull)-134,game_z(skull));
        if hurt_from(target,source,lethal_damage(target),GRAVITY,dx,dy,dz) {
            if !icy {wizard_sever(target,1,500,hit_point(2),dx,dy,dz);}
            if source {notice(source,"Headshot!");}
        }
    }else if hurt_from(target,source,damage,GRAVITY,dx,dy,dz) {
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
            eye(p)>cy(c)-150 && game_y(p)<=cy(c)+1280 {
            if iced(p) {warm_fighter(p);}
            if !actor_immunity(i) {hurt_player(p,0,6);actor_protect(i,15);}
        }
        i=i+1;
    }
}
