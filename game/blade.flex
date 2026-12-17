import "motion.flex";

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
fn blade_init() {
    blades=alloc(max_fighters*blade_stride*blade_history);idle_blades=alloc(max_fighters*blade_stride);
    combo_entry=alloc(max_fighters*8);
    blade_key=alloc(56);sweep_sample=alloc(blade_stride);
    nearby_walls=alloc(load64(solids+8)*8);nearby_actors=alloc(max_fighters*8);
    blade_hits=alloc(max_fighters*16);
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
        let side=1;if form==2 {side= -1;}
        grip_key(pose_weight(time,0,3),130+side*502,1180+side*325,-315,side*103,4+side*22,64,side*37);
        grip_key(pose_weight(time,3,3),76,966,-748,-3,-9,64,-12);
        grip_key(pose_weight(time,6,4),130-side*502,1180-side*325,-315,-side*103,4-side*22,64,-side*41);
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
fn blade_pose(p,b) {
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
    if k==SPEAR {
        store64(b+B_SCALE,1000);
        blade_point(b,b+B_ROOT,1250,0);blade_point(b,b+B_MID,2020,0);blade_point(b,b+B_TIP,2500,0);
    }else {
        // Centreline samples on katana.mesh, measured from its x=1.46 grip.
        let scale=470;if k==METHUSELAH {scale=545;}
        store64(b+B_SCALE,scale);
        blade_point(b,b+B_ROOT,862,0);blade_point(b,b+B_MID,2060,130);blade_point(b,b+B_TIP,3287,340);
    }
    return b;
}
fn advance_blade(p,start) {
    let id=seat(p);
    if guarding(p) || stunned(p) {start= -1;}
    // The actor consumes the combo window when chaining. Remember how
    // far the hand had already returned to rest for the next windup.
    if start==1 {store64(combo_entry+id*8,ease_ticks(actor_combo(id)-9,15));}
    let live=actor_swing(id,start);
    let f=actor_frame(id);
    if f {
        let i=as_min(f-1,blade_history-1);
        while i>0 {
            bytes_copy(blade_at(id,i),blade_at(id,i-1),blade_stride);
            i=i-1;
        }
        blade_pose(p,blade_at(id,0));
        if live {
            if (f==4 || f==17) && range2(p,self())<324000000 {sounds=sounds|2;}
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
fn blade_sparks(b,t,color) {
    let a=b+B_ROOT;
    if t>1000000 {t=t-1000000;a=a+24;}
    burst(game_x(a)+(game_x(a+24)-game_x(a))*t/1000000,
        game_y(a)+(game_y(a+24)-game_y(a))*t/1000000,
        game_z(a)+(game_z(a+24)-game_z(a))*t/1000000,color|0x01000000);
}
fn blade_impact(p,q,b,t,amount) {
    let dx=game_x(p)-game_x(q);let dz=game_z(p)-game_z(q);
    let parry=ability(q)==KATANA && parrying(q) && facing(q,dx,dz);
    if parry && actor_on_impact(seat(q),1,0,1,100)==2 {
        stun(p,21);notice(q,"Parry");notice(p,"Parried");
        blade_sparks(b,t,0xffedac);
        if range2(p,self())<324000000 {sounds=sounds|1024;}
        return 1;
    }
    if defend(q,dx,dz,amount*23,0) {
        blade_sparks(b,t,0x68eaff);return 1;
    }
    if hurt_player(q,p,amount) {
        let color=0x9ffbff;if ability(p)==METHUSELAH {color=0xff9944;}
        blade_sparks(b,t,color);
        if range2(p,self())<324000000 {sounds=sounds|2048;}
    }
    return 0;
}
fn blade_sample(p,b,walls,targets,amount) {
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
    let count=0;i=0;
    while i<targets {
        let q=load64(nearby_actors+i*8);
        let t=blade_contact(b,q+BOX);
        if t<limit {
            let at=count;
            while at>0 && load64(blade_hits+at-16)>t {
                bytes_copy(blade_hits+at,blade_hits+at-16,16);at=at-16;
            }
            store64(blade_hits+at,t);store64(blade_hits+at+8,q);count=count+16;
        }
        i=i+1;
    }
    i=0;
    while i<count {
        let q=load64(blade_hits+i+8);
        if actor_contact(seat(p),seat(q)) && blade_impact(p,q,b,load64(blade_hits+i),amount) {return 1;}
        i=i+16;
    }
    if limit<=2000000 {
        if cell_hit {affect_cell(cell_hit,amount*2,0);}
        blade_sparks(b,limit,0xffcf84);
        if range2(p,self())<324000000 {sounds=sounds|1024;}
        return 1;
    }
    return 0;
}
fn sweep_blade(p) {
    let id=seat(p);let now=blade_at(id,0);let prev=blade_at(id,1);
    let form=actor_form(id);let amount=43;
    if !form {return 0;}
    if form==3 {amount=82;}
    if form==4 {amount=64;}
    if form==5 {amount=52;}
    // Cull just once for the whole swept volume, then sample at most
    // 40 mm of motion per step, less than the radius of the blade.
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
    let walls=0;let targets=0;i=0;
    while i<load64(solids) {
        let box=solids+16+i*48;
        if x0<=load64(box+24) && x1>=load64(box) && z0<=load64(box+40) && z1>=load64(box+16) {
            store64(nearby_walls+walls*8,i);walls=walls+1;
        }
        i=i+1;
    }
    i=0;
    while i<max_fighters {
        let q=actor(i);let box=q+BOX;
        if living(q) && hostile(p,q) && x0<=load64(box+24) && x1>=load64(box) &&
           z0<=load64(box+40) && z1>=load64(box+16) {
            store64(nearby_actors+targets*8,q);targets=targets+1;
        }
        i=i+1;
    }
    let steps=1+render_root(travel)/40;let n=0;
    while n<=steps {
        i=B_ROOT;
        while i<B_TWIST {
            let from=load64(prev+i);
            store64(sweep_sample+i,from+(load64(now+i)-from)*n/steps);
            i=i+8;
        }
        if blade_sample(p,sweep_sample,walls,targets,amount) {
            actor_rebound(id,1000-n*1000/steps);
            blade_pose(p,now);
            return 1;
        }
        n=n+1;
    }
    return 0;
}
