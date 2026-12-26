import "gore.flex";
import "cutting.flex";
import "tracking.flex";

// The simulation owns the weapon transform. Its origin is the grip, with
// unit axes along the blade and its curve. The renderer consumes this same
// frame and the last few tip positions for the fading edge of the cut.
global blades=0;
global idle_blades=0;
global combo_entry=0;
global blade_stride=160;
global blade_history=5;
global B_AXIS=24;
global B_EDGE=48;
global B_ROOT=72;
global B_MID=96;
global B_TIP=120;
global B_TWIST=144;
global B_SCALE=152;
global blade_key=0;
global sweep_sample=0;
global nearby_walls=0;
global nearby_actors=0;
global blade_hits=0;
global cut_vx=0;
global cut_vy=0;
global cut_vz=0;
global blade_pt=0;
fn blade_init() {
    cutting_init();tracking_init();
    blades=alloc(max_fighters*blade_stride*blade_history);idle_blades=alloc(max_fighters*blade_stride);
    combo_entry=alloc(max_fighters*8);
    blade_key=alloc(56);sweep_sample=alloc(blade_stride);blade_pt=alloc(24);
    nearby_walls=alloc(load64(solids+8)*8);nearby_actors=alloc(max_fighters*8);
    blade_hits=alloc(max_fighters*hit_bytes);
}
fn sword(k) {return k==KATANA || k==METHUSELAH;}
fn blade_at(id,age) {return blades+(id*blade_history+age)*blade_stride;}
fn blend_thousand(a,b,t) {return a+(b-a)*t/1000;}
fn ease_ticks(n,d) {
    let a=as_clamp(n*1000/d,0,1000);
    return a*a*(3000-2*a)/1000000;
}
// Hand offset, blade heading, elevation, roll and torso twist. Angles are
// authored in whole degrees and interpolated in millidegrees.
fn grip_key(t,x,y,z,yaw,lift,roll,twist) {
    let key=blade_key;
    store64(key,blend_thousand(load64(key),x,t));
    store64(key+8,blend_thousand(load64(key+8),y,t));
    store64(key+16,blend_thousand(load64(key+16),z,t));
    store64(key+24,blend_thousand(load64(key+24),yaw*1000,t));
    store64(key+32,blend_thousand(load64(key+32),lift*1000,t));
    store64(key+40,blend_thousand(load64(key+40),roll*1000,t));
    store64(key+48,blend_thousand(load64(key+48),twist*1000,t));
}
fn ready_key(t,k) {
    if k==SPEAR {grip_key(t,351,1050,-292,6,12,0,0);}
    else {grip_key(t,405,1127,-273,37,48,-23,0);}
}
fn pose_weight(time,start,duration) {
    return ease_ticks(time-start*1000,duration*1000);
}
fn swing_key(p,k,form,f) {
    // When a block stops a sweep, return from the contact fraction of
    // this frame. Do not follow through to the far side of the obstacle.
    return swing_at(p,k,form,f*1000-actor_rollback(seat(p)));
}
fn swing_at(p,k,form,time) {
    ready_key(1000,k);
    if !form {
        if guarding(p) || parrying(p) {grip_key(1000,321,1030,-570,-73,34,10,-16);}
        return 0;
    }
    if form==1 || form==2 {
        // A descending diagonal followed by its rising return.
        let side=1;let roll=64;
        if form==2 {side= -1;roll= -116;}
        grip_key(pose_weight(time,0,3),130+side*502,1180+side*325,-315,side*103,4+side*22,roll,side*37);
        grip_key(pose_weight(time,3,3),76,966,-748,-3,-9,roll,-12);
        grip_key(pose_weight(time,6,4),130-side*502,1180-side*325,-315,-side*103,4-side*22,roll,-side*41);
        ready_key(pose_weight(time,11,7),k);
    }else if form==3 {
        // Hold the overhead anticipation, then accelerate through the target.
        grip_key(pose_weight(time,0,13),169,1940,-259,3,121,-8,17);
        grip_key(pose_weight(time,15,5),58,1083,-796,-2,-10,0,-13);
        grip_key(pose_weight(time,20,5),-85,785,-621,-8,-57,8,-25);
        ready_key(pose_weight(time,26,11),k);
    }else if form==4 {
        grip_key(pose_weight(time,0,14),672,1430,-105,132,22,82,52);
        grip_key(pose_weight(time,15,5),85,1070,-782,-6,-6,82,-13);
        grip_key(pose_weight(time,20,5),-480,956,-219,-118,-13,82,-52);
        ready_key(pose_weight(time,26,11),k);
    }else if form==6 {
        grip_key(pose_weight(time,0,4),275,1165,-75,0,2,90,22);
        grip_key(pose_weight(time,4,5),105,1215,-960,0,0,90,-18);
        grip_key(pose_weight(time,13,11),275,1165,-75,0,2,90,10);
        ready_key(pose_weight(time,17,7),k);
    }else {
        grip_key(pose_weight(time,0,14),493,998,335,19,14,0,39);
        grip_key(pose_weight(time,15,6),113,1150,-859,-2,-4,0,-24);
        ready_key(pose_weight(time,24,13),k);
    }
    let recoil=actor_recoil(seat(p));
    if recoil {ready_key(ease_ticks(recoil-1,9),k);}
}
fn orient_vector(v,x,y,z,sn,cs,sp,cp) {
    let front=(z*cp+y*sp)/1000000;
    game_vector(v,(x*cs-front*sn)/1000000,(y*cp-z*sp)/1000000,(x*sn+front*cs)/1000000);
}
fn blade_point(b,out,length,bow) {
    let scale=load64(b+B_SCALE);let i=0;
    while i<24 {
        let offset=load64(b+B_AXIS+i)*length+load64(b+B_EDGE+i)*bow;
        store64(out+i,load64(b+i)+offset*scale/1000000000);
        i=i+8;
    }
}
// Use the same dimensions for an animated grip and a tracked one.
fn blade_geometry(k,b) {
    if k==SPEAR {
        store64(b+B_SCALE,1000);
        blade_point(b,b+B_ROOT,1250,0);blade_point(b,b+B_MID,2020,0);blade_point(b,b+B_TIP,2500,0);
    }else if k==STAFF {
        store64(b+B_SCALE,1000);
        blade_point(b,b+B_ROOT,-50,0);blade_point(b,b+B_MID,110,0);blade_point(b,b+B_TIP,220,0);
    }else {
        let scale=470;if k==METHUSELAH {scale=545;}
        store64(b+B_SCALE,scale);
        blade_point(b,b+B_ROOT,862,0);blade_point(b,b+B_MID,2060,130);blade_point(b,b+B_TIP,3287,340);
    }
    return b;
}
fn blade_pose(p,b) {
    if vr_blade_direct(p) {bytes_copy(b,tracked_blade(p),blade_stride);return b;}
    let id=seat(p);let k=ability(p);
    swing_key(p,k,actor_form(id),actor_frame(id));
    return orient_blade(p,k,b);
}
// The shared projection keeps even non-damaging recovery poses in the
// same grip, pitch and mesh coordinate system as the collision samples.
fn orient_blade(p,k,b) {
    let key=blade_key;
    let yaw=load64(p+YAW);let pitch=load64(p+PITCH);
    let pivot=1398;let reach=0;
    if load64(p+STANCE)==1 {pivot=932;}
    if load64(p+STANCE)==2 {pivot=496;reach=489;}
    let sn=render__sin(yaw);let cs=render__cos(yaw);
    let sp=render__sin(pitch);let cp=render__cos(pitch);
    orient_vector(b,game_x(key),game_y(key)-1398,game_z(key)-reach,sn,cs,sp,cp);
    game_vector(b,game_x(p)+game_x(b),game_y(p)+pivot+game_y(b),game_z(p)+game_z(b));
    let sa=render__sin(load64(key+24));let ca=render__cos(load64(key+24));
    let sb=render__sin(load64(key+32));let cb=render__cos(load64(key+32));
    let sc=render__sin(load64(key+40));let cc=render__cos(load64(key+40));
    orient_vector(b+B_AXIS,sa*cb/1000000,sb,-ca*cb/1000000,sn,cs,sp,cp);
    orient_vector(b+B_EDGE,(ca*sc-sa*sb/1000000*cc)/1000000,cb*cc/1000000,
        (sa*sc+ca*sb/1000000*cc)/1000000,sn,cs,sp,cp);
    store64(b+B_TWIST,load64(key+48));
    return blade_geometry(k,b);
}
fn blade_damage(p,form) {
    if form==3 {return 82;}
    if form==4 {return 64;}
    if form==5 {return 52;}
    if form==6 {if ability(p)==METHUSELAH {return 76;}return 62;}
    return 43;
}
// An interrupted stroke may already have broken the skin. Resolve the
// reserved contact under the old weapon and form before clearing its clock.
fn settle_cuts(p) {
    let id=seat(p);let form=actor_form(id);
    if form && (actor_hits_a(id) || actor_hits_b(id)) {
        let amount=blade_damage(p,form);let i=0;
        while i<max_fighters {
            let track=cut_track(id,i);
            if load64(track) {finish_cut(p,actor(i),track,amount,0);}
            i=i+1;
        }
    }
    clear_cuts(id);
}
fn cancel_blade(p) {
    settle_cuts(p);actor_swing(seat(p),-1);
}
fn advance_blade(p,start) {
    let id=seat(p);
    if guarding(p) || stunned(p) {start= -1;}
    // The actor consumes the combo window when chaining. Remember how
    // far the hand had already returned to rest for the next windup.
    if start==1 {store64(combo_entry+id*8,ease_ticks(actor_combo(id)-9,15));}
    if start {settle_cuts(p);}
    let live=actor_swing(id,start);
    let f=actor_frame(id);
    if vr_blade_direct(p) {
        let i=blade_history-1;
        while i>0 {
            bytes_copy(blade_at(id,i),blade_at(id,i-1),blade_stride);
            i=i-1;
        }
        bytes_copy(blade_at(id,0),tracked_blade(p),blade_stride);
        if f {
            let vr_live= !actor_recoil(id) && f<=12 && (tracked_speed(p)>=26 || actor_hits_a(id) || actor_hits_b(id));
            if f==1 {
                sfx_actor(p,SFX_AIR,420,1080,2);
                if range2(p,self())<324000000 {sfx_fallback(2);}
            }
            if vr_live {require(actor_send_strike(actor_address(id),1),"Duplicate swing");}
        }
        return 0;
    }
    if f {
        let i=as_min(f-1,blade_history-1);
        while i>0 {
            bytes_copy(blade_at(id,i),blade_at(id,i-1),blade_stride);
            i=i-1;
        }
        blade_pose(p,blade_at(id,0));
        if live {
            if f==4 || f==17 {
                sfx_actor(p,SFX_AIR,460,990,2);
                if range2(p,self())<324000000 {sfx_fallback(2);}
            }
            require(actor_send_strike(actor_address(id),1),"Duplicate swing");
        }
    }
}

// A pair of rounded segments follows the curve of the mesh. Return the
// segment number and position as one sortable distance from the guard.
fn blade_contact(b,box) {
    let a=b+B_ROOT;let i=0;
    while i<2 {
        let v=a+24;
        let t=contact_radius(game_x(a),game_y(a),game_z(a),
            game_x(v)-game_x(a),game_y(v)-game_y(a),game_z(v)-game_z(a),box,48);
        if t<=1000000 {return i*1000000+t;}
        a=v;i=i+1;
    }
    return 2000001;
}
fn blade_hit_point(b,t,out) {
    let a=b+B_ROOT;
    if t>1000000 {t=t-1000000;a=a+24;}
    store64(out,game_x(a)+(game_x(a+24)-game_x(a))*t/1000000);
    store64(out+8,game_y(a)+(game_y(a+24)-game_y(a))*t/1000000);
    store64(out+16,game_z(a)+(game_z(a+24)-game_z(a))*t/1000000);
    return out;
}
fn blade_sparks(b,t,color) {
    blade_hit_point(b,t,blade_pt);
    burst(game_x(blade_pt),game_y(blade_pt),game_z(blade_pt),color|0x01000000);
}
fn monster_wound(p,q,point,amount,head,v,blunt,track) {
    let kind=species(q);let dance=death_frame(q);
    let form=actor_form(seat(p));
    if form==6 && head {amount=amount+34;}
    if blunt {amount=as_max(1,amount/4);}
    if species(q)==WIZARD {
        if !hurt_from(q,p,amount,ability(p),game_x(v),game_y(v),game_z(v)) {return 0;}
    }else if !hurt_player(q,p,amount) {return 0;}
    let mark=track+C_MARK;let bracer=load64(track+C_BRACER);
    if load64(mark) {bytes_copy(skin_mark(q),mark,mark_bytes);}
    let x=game_x(point);let y=game_y(point);let z=game_z(point);
    if bracer {
        metal_flecks(x,y,z,v);
        if load64(track+C_STATION) {blood_spray(x,y,z,kind,game_x(v),game_y(v),game_z(v),3);}
    }else if !blunt {blood_spray(x,y,z,kind,game_x(v),game_y(v),game_z(v),10);}
    if ability(p)==METHUSELAH {burst(x,y,z,0x01ff9944);}
    if range2(p,self())<324000000 {
        if blunt {sounds=sounds|65536;}
        else if bracer {sounds=sounds|16777216;}
        else {sounds=sounds|2048;}
    }
    if !living(q) {
        if rag_brute(q) {spawn_corpse(q,load64(q+SEVERED),dance,game_x(v)/5,game_z(v)/5);}
    }else if form==6 {
        stun(q,24);
        let off_y=as_clamp(y-game_y(q),200,1900);
        store64(q+IMPALE,22|((seat(p)+1)<<16)|(off_y<<24));
        if head {notice(p,"Skewered!");}else {notice(p,"Impaled!");}
    }
    return 0;
}
fn finish_cut(p,q,track,amount,through) {
    let part=load64(track);store64(track,0);
    if !living(q) || actor_address(seat(q))!=load64(track+C_TARGET) {return 0;}
    let point=track+C_POINT;let bit=1<<(part-1);let sev=load64(q+SEVERED);
    let end=load64(track+C_END);
    if !through || ((sev&bit) && (!end || end!=cut_profile(sev,part))) {
        return monster_wound(p,q,track+C_ENTRY,amount,0,track+C_MOTION,0,track);
    }
    if species(q)==WIZARD {return finish_wizard_cut(p,q,track,amount,part);}
    let kind=species(q);let dance=death_frame(q);
    sev=sev|bit;
    let profile=load64(track+C_STATION);
    if kind!=SPIDER {
        let shift=profile_shift(part);
        if end {sev=sev&((8388607<<shift)^ -1);}
        sev=sev|(profile<<shift);
        // Only a loose section needs both ends. The live fighter keeps
        // the most recent (closest to the shoulder) cut on each arm.
        profile=profile|(end<<23);
    }
    else if part>3 {
        let side=1;if part>=8 {side= -1;}
        sev=sev|(as_clamp((profile*63+1000)/2000,1,62)<<leg_shift(part));
        let gait=spider_gait(q,side,(part-4)%4);
        profile=leg_station(sev,part)|((gait+192)<<11);
    }
    if part==1 {amount=(health(q)+999)*2;}
    else if part<=3 {
        if (sev&6)==6 {amount=amount+55;}else {amount=amount+20;}
    }else {amount=amount+20;}
    let v=track+C_MOTION;
    let x=game_x(point);let y=game_y(point);let z=game_z(point);
    let pivot=point;
    if kind!=SPIDER {pivot=part_pivot(q,dance,part,profile);}
    else if part>3 {pivot=leg_pivot(q,part,profile);}
    if !hurt_player(q,p,amount) {return 0;}
    store64(q+SEVERED,sev);
    spawn_severed(q,part,as_max(0,dance),profile,pivot,v);
    blood_spray(x,y,z,kind,game_x(v),game_y(v),game_z(v),29);
    if !living(q) {
        if rag_brute(q) {spawn_corpse(q,sev,dance,game_x(v)/5,game_z(v)/5);}
    }else {
        if kind==TROLL && actor_windup(seat(q)) && !tumbling(q) {
            store64(q+CUT_RECOVERY,(tick<<10)|dance);
            // Both attack clips meet the walk at its planted frame 15.
            store64(q+WALK,15*360000/walk_frames);
        }
        stun(q,28);
    }
    if part==1 {notice(p,"Decapitated!");}
    else if part>3 {notice(p,"Leg severed!");}
    else if (profile&2047)>1000 {notice(p,"Forearm severed!");}
    else {notice(p,"Arm severed!");}
    if range2(p,self())<324000000 {sounds=sounds|8388608;}
    return 0;
}
fn blade_impact(p,b,hit,amount,n,steps) {
    let q=load64(hit+8);let t=load64(hit);
    let track=cut_track(seat(p),seat(q));
    if !load64(track) {
        if !actor_contact(seat(p),seat(q)) || actor_immunity(seat(q)) {return 0;}
        let dx=game_x(p)-game_x(q);let dz=game_z(p)-game_z(q);
        let parry=ability(q)==KATANA && parrying(q) && facing(q,dx,dz);
        if parry && actor_melee_parry(seat(q)) {
            stun(p,21);notice(q,"Parry");notice(p,"Parried");
            blade_sparks(b,t,0xffedac);
            if range2(p,self())<324000000 {sounds=sounds|1024;}
            return 1;
        }
        if defend(q,dx,dz,amount*23,0) {
            blade_sparks(b,t,0x68eaff);return 1;
        }
    }
    if ability(p)==METHUSELAH && frozen(q) {shatter_ice(q);}
    let link=load64(hit+H_LINK);
    if !link {
        if hurt_player(q,p,amount) {
            let color=0x9ffbff;if ability(p)==METHUSELAH {color=0xff9944;}
            blade_sparks(b,t,color);
            if range2(p,self())<324000000 {sounds=sounds|2048;}
        }
        return 0;
    }
    let at=load64(hit+H_EDGE);
    steel_point(blade_pt,steel_sample,at);
    steel_point(edge_from,steel_prev,at);steel_point(edge_to,steel_now,at);
    game_vector(edge_to,game_x(edge_to)-game_x(edge_from),game_y(edge_to)-game_y(edge_from),game_z(edge_to)-game_z(edge_from));
    let slash=sword(ability(p)) && actor_form(seat(p))!=6;
    let sharp=slash && edge_speed(b,edge_to,26);
    if !load64(track) {
        store64(track+C_MARK,0);store64(track+C_BRACER,0);
        if sharp {mark_entry(track,q,b,hit);}
    }
    let result=trace_cut(p,q,b,hit,track,n,steps);
    if result==1 {return 0;}
    if load64(track) {return finish_cut(p,q,track,amount,result==2);}
    let part=load64(link+HIT_PART);
    let blunt=vr_blade_direct(p) && slash && !sharp;
    return monster_wound(p,q,blade_pt,amount,part==1 || part==HIT_SKULL,edge_to,blunt,track);
}
fn blade_sample(p,b,walls,targets,amount,n,steps) {
    let limit=2000001;let cell_hit=0;let i=0;
    let a=b+B_ROOT;
    while i<walls {
        let index=load64(nearby_walls+i*8);
        let box=solids+16+index*48;
        // A wall between the body and the start of the edge also stops a
        // swing, even if a thrust would put the entire tip on its far side.
        let t=blade_contact(b,box);
        let hit=load64(solid_cells+index*8);
        if contact(game_x(p),eye(p),game_z(p),game_x(a)-game_x(p),
                   game_y(a)-eye(p),game_z(a)-game_z(p),box)<=1000000 {
            if t>2000000 {hit=0;}
            t=0;
        }
        if t<limit {limit=t;cell_hit=hit;}
        i=i+1;
    }
    // Resolve near to far along the edge so a defender can protect a
    // player behind them regardless of seat order.
    let count=0;let id=seat(p);i=0;
    while i<targets {
        let q=load64(nearby_actors+i*8);let target=seat(q);
        let track=cut_track(id,target);let part=load64(track);
        let mask=actor_hits_a(id);if target>=36 {mask=actor_hits_b(id);}
        if living(q) && (part || !(mask&(1<<(target%36)))) {
            move_rig(q,n,steps);
            if body_contact(hit_probe,b,q,limit,track) {
                let at=count;let t=load64(hit_probe);
                while at>0 && load64(blade_hits+at-hit_bytes)>t {
                    bytes_copy(blade_hits+at,blade_hits+at-hit_bytes,hit_bytes);at=at-hit_bytes;
                }
                bytes_copy(blade_hits+at,hit_probe,hit_bytes);count=count+hit_bytes;
            }else if part {finish_cut(p,q,track,amount,0);}
        }
        i=i+1;
    }
    i=0;
    while i<count {
        if blade_impact(p,b,blade_hits+i,amount,n,steps) {return 1;}
        i=i+hit_bytes;
    }
    if limit<=2000000 {
        blade_hit_point(b,limit,blade_pt);
        let hx=game_x(blade_pt);let hy=game_y(blade_pt);let hz=game_z(blade_pt);
        if cell_hit {
            let mat=load8(cell_hit);let hot=ability(p)==METHUSELAH;
            let dmg=amount*2;if mat==WOOD || mat==ICE {dmg=amount*3;}
            let broke=strike_point(cell_hit,hx,hy,hz,dmg,hot,cut_vx,cut_vy,cut_vz,1);
            spawn_gash(hx,hy,hz,b+B_AXIS,mat,hot,actor_form(seat(p))==6);
            let h=fracture_hash(tick*173+index_of(cell_hit)*79+seed);
            let nchips=1;if mat==WOOD || mat==ICE {nchips=2;}
            let ci=0;
            while ci<nchips {
                let rad=48+(h+ci*29)%28;
                let cvx=cut_vx/5+((h+ci*97)%91-45);
                let cvz=cut_vz/5+(((h>>4)+ci*61)%91-45);
                let cvy=55+((h>>8)+ci*37)%65;
                spawn_fragment(hx,hy+20,hz,mat,rad,cvx,cvy,cvz);
                ci=ci+1;
            }
            let scol=0xffcf84;
            if mat==ICE {scol=0x9ef4ff;}
            else if mat==WOOD {scol=0xe5a858;}
            blade_sparks(b,limit,scol);
            if sfx_enabled {sfx_material(mat,hx,hy,hz,550,1000,2);}
            else if range2(p,self())<324000000 {
                if mat==ROCK {sounds=sounds|1024;}
                else {sounds=sounds|1048576;}
            }
            if (mat==WOOD || mat==ICE) && broke {return 0;}
            return 1;
        }
        blade_sparks(b,limit,0xffcf84);
        if range2(p,self())<324000000 {sounds=sounds|1024;}
        return 1;
    }
    return 0;
}
fn sweep_blade(p) {
    let id=seat(p);let now=blade_at(id,0);let prev=blade_at(id,1);
    let form=actor_form(id);
    if !form {return 0;}
    let amount=blade_damage(p,form);
    cut_vx=load64(now+B_TIP)-load64(prev+B_TIP);
    cut_vy=load64(now+B_TIP+8)-load64(prev+B_TIP+8);
    cut_vz=load64(now+B_TIP+16)-load64(prev+B_TIP+16);
    // Cull once for the swept volume, including extended fists and feet.
    let x0=game_x(p);let x1=x0;let z0=game_z(p);let z1=z0;
    let travel=0;let i=B_ROOT;
    while i<=B_TIP {
        let u=prev+i;let v=now+i;
        x0=as_min(x0,as_min(game_x(u),game_x(v)));x1=as_max(x1,as_max(game_x(u),game_x(v)));
        z0=as_min(z0,as_min(game_z(u),game_z(v)));z1=as_max(z1,as_max(game_z(u),game_z(v)));
        let dy=game_y(u)-game_y(v);
        travel=as_max(travel,range2(u,v)+dy*dy);
        i=i+24;
    }
    x0=x0-48;x1=x1+48;z0=z0-48;z1=z1+48;
    let walls=0;let targets=0;let motion=0;i=0;
    while i<load64(solids) {
        let box=solids+16+i*48;
        if x0<=load64(box+24) && x1>=load64(box) && z0<=load64(box+40) && z1>=load64(box+16) {
            store64(nearby_walls+walls*8,i);walls=walls+1;
        }
        i=i+1;
    }
    let moving= !vr_blade_direct(p) || tracked_speed(p)>=26;
    i=0;
    while i<max_fighters {
        let q=actor(i);let box=q+BOX;let track=cut_track(id,i);
        let pad=0;
        if rag_brute(q) {pad=1450;}
        if precise_hits && species(q)==WIZARD {pad=850;}
        if species(q)==SPIDER {pad=750;}
        if moving && living(q) && hostile(p,q) && x0<=load64(box+24)+pad && x1>=load64(box)-pad &&
           z0<=load64(box+40)+pad && z1>=load64(box+16)-pad {
            motion=as_max(motion,capture_rig(q,track));
            store64(nearby_actors+targets*8,q);targets=targets+1;
        }else if load64(track) {finish_cut(p,q,track,amount,0);}
        i=i+1;
    }
    if !moving {return 0;}
    // Stay inside the narrowest bone even on a fast sub-tick crossing.
    let spacing=40;
    if targets {
        spacing=13;steel_segments=5;
        if ability(p)==SPEAR {steel_segments=2;}
        steel_shape(steel_prev,prev);steel_shape(steel_now,now);
    }
    let steps=1+(render_root(travel)+motion)/spacing;let n=0;let stopped=0;
    while n<=steps && !stopped {
        i=B_AXIS;
        while i<B_TWIST {
            let from=load64(prev+i);
            store64(sweep_sample+i,from+(load64(now+i)-from)*n/steps);
            i=i+8;
        }
        if targets {
            i=0;
            while i<=(steel_segments+1)*24-8 {
                let from=load64(steel_prev+i);
                store64(steel_sample+i,from+(load64(steel_now+i)-from)*n/steps);
                i=i+8;
            }
        }
        if blade_sample(p,sweep_sample,walls,targets,amount,n,steps) {
            actor_rebound(id,1000-n*1000/steps);
            blade_pose(p,now);
            stopped=1;
        }
        n=n+1;
    }
    let last=24;if form<=2 {last=9;}else if form==6 {last=13;}
    if vr_blade_direct(p) {last=12;}
    if stopped || actor_frame(id)>=last {
        i=0;
        while i<targets {
            let q=load64(nearby_actors+i*8);let track=cut_track(id,seat(q));
            if load64(track) {finish_cut(p,q,track,amount,0);}
            i=i+1;
        }
    }
    return stopped;
}
