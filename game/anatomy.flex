import "../target/orc-joints.flex";
import "wizard-hits.flex";

// World-space capsules for the current strike. They are rebuilt once before
// sampling the sweep. The locomotion box is too small for an extended arm
// and includes a lot of empty space around a bent or missing one.
global walk_frames=60;
global attack_samples=3;
global hit_rigs=0;
global rig_history=0;
global rig_motion=0;
global hit_points=0;
global hit_axes=0;
global leg_nodes=0;
global hit_rig_bytes=0;
global hit_link_bytes=96;
global hit_link_max=20;
global HIT_RADIUS=48;
global HIT_PART=56;
global HIT_JOINT=64;
global HIT_CLIP=72;
global HIT_SKULL=12;
global HIT_DISTAL=16;

fn anatomy_init() {
    hit_rig_bytes=8+hit_link_max*hit_link_bytes;
    hit_rigs=alloc(max_fighters*hit_rig_bytes);
    rig_history=alloc(2*max_fighters*hit_rig_bytes);rig_motion=alloc(max_fighters*8);
    hit_points=alloc(orc_points*24);
    hit_axes=alloc(72);leg_nodes=alloc(120);
}
fn hit_rig(q) {return hit_rigs+seat(q)*hit_rig_bytes;}
fn hit_point(i) {return hit_points+i*24;}
fn hit_link(r,a,b,radius,part,joint) {
    let n=load64(r);
    require(n<hit_link_max,"Strike capsule budget");
    let link=r+8+n*hit_link_bytes;
    bytes_copy(link,a,24);bytes_copy(link+24,b,24);
    store64(link+HIT_RADIUS,radius);store64(link+HIT_PART,part);store64(link+HIT_JOINT,joint);
    game_vector(link+HIT_CLIP,0,0,0);
    store64(r,n+1);
    return link;
}
// A sever interrupts the attack clock. Ease raised arms back down from
// the actual strike pose. After the downswing, follow the clip's recovery
// instead of playing the impact backwards. The hit rig uses this clock too.
fn cut_recovery_frame(reaction,phase) {
    let start=reaction&1023;let elapsed=(tick-(reaction>>10))*1000+phase-1000;
    let style=1;let lo=walk_frames;
    if start>=lo+orc_duration(1)*attack_samples {lo=lo+orc_duration(1)*attack_samples;style=2;}
    let end=lo;
    if start>=lo+(orc_impact_tick(style)-5)*attack_samples {
        end=lo+orc_duration(style)*attack_samples-1;
    }
    let duration=as_clamp(game_abs(start-end)/6,7,23);
    return blend_thousand(start,end,ease_ticks(elapsed,duration*1000));
}
fn orc_pose_frame(q,phase) {
    if ice_physics && frozen(q) && load64(q+ICE_POSE) {return load64(q+ICE_FRAME);}
    let id=seat(q);let age=actor_windup(id);
    if species(q)==TROLL && !age && stunned(q) && load64(q+CUT_RECOVERY) {
        return cut_recovery_frame(load64(q+CUT_RECOVERY),phase);
    }
    if species(q)!=TROLL || !age {return load64(q+WALK)*walk_frames/360000;}
    let style=actor_heavy(id);
    let sample=as_min(attack_samples-1,phase*attack_samples/1000);
    if age==orc_impact_tick(style) {sample=attack_samples-1;}
    if style==2 {age=age+orc_duration(1);}
    return walk_frames+(age-1)*attack_samples+sample;
}
fn orc_dance_frame(q) {return orc_pose_frame(q,1000);}
fn orc_coord(p) {
    return (load8(p)-48)*1000+(load8(p+1)-48)*100+(load8(p+2)-48)*10+load8(p+3)-48-4000;
}
fn posed_point(out,q,sn,cs,x,y,z) {
    return game_vector(out,game_x(q)+(x*cs-z*sn)/1000000,game_y(q)+y,game_z(q)+(x*sn+z*cs)/1000000);
}
fn orc_joints(q,dance) {
    let data=orc_frame_points(dance);let sn=render__sin(load64(q+YAW));let cs=render__cos(load64(q+YAW));
    let zombie=species(q)==ZOMBIE;let lean=actor_windup(seat(q))*350/24;
    let i=0;
    while i<orc_points {
        let x=orc_coord(data);let y=orc_coord(data+4);let z=orc_coord(data+8);
        if zombie {
            // Match the smaller mesh and the forward lunge of its bite.
            x=x*76/100;y=y*83/100;z=z*76/100-lean*ease_ticks(y-350,1650)/1000;
        }
        posed_point(hit_point(i),q,sn,cs,x,y,z);
        i=i+1;data=data+12;
    }
}
// During a knockdown the solver owns the joints. Never sample the viewer's
// interpolated rig here, since two peers can have different display phases.
fn fallen_joints(q) {
    let r=ragdoll(seat(q));let chest=game_ragdoll_chest(r);let head=game_ragdoll_head(r);
    let scale=641*rag_scale(q)/1166;
    game_ragdoll_frame(hit_axes,game_ragdoll_yaw(r),r,chest);
    bytes_copy(hit_point(0),r,24);bytes_copy(hit_point(1),chest,24);
    game_ragdoll_offset(hit_point(2),r,hit_axes+24,1086*scale/1000);
    bytes_copy(hit_point(3),head,24);bytes_copy(hit_point(4),head,24);
    let s=1;let a=5;let l=13;
    while s>= -1 {
        let elbow=game_ragdoll_elbow(r,s);let hand=elbow+24;
        game_ragdoll_offset(hit_point(a),r,hit_axes+24,970*scale/1000);
        game_ragdoll_offset(hit_point(a),hit_point(a),hit_axes,s*389*scale/1000);
        game_ragdoll_offset(hit_point(a),hit_point(a),hit_axes+48,85*scale/1000);
        bytes_copy(hit_point(a+1),elbow,24);bytes_copy(hit_point(a+2),elbow,24);
        game_ragdoll_mix(hit_point(a+2),hand,620);
        bytes_copy(hit_point(a+3),hand,24);
        game_ragdoll_offset(hit_point(l),r,hit_axes,s*263*scale/1000);
        bytes_copy(hit_point(l+1),game_ragdoll_knee(r,s),48);
        s=s-2;a=a+4;l=l+3;
    }
}
fn arm_bit(part) {if part==2 {return SEVER_LARM;}return SEVER_RARM;}
// The low three bits retain combat state. The remaining bits hold a neck
// station and two arm profiles. Each arm carries an 11-bit distance along
// shoulder -> elbow -> wrist and two signed 6-bit slopes in bind space.
fn profile_shift(part) {if part==1 {return 3;}return 13+(part-2)*23;}
fn cut_profile(sev,part) {
    let mask=8388607;if part==1 {mask=1023;}
    return (sev>>profile_shift(part))&mask;
}
fn arm_cut(sev,part) {
    if !(sev&arm_bit(part)) {return 2000;}
    return cut_profile(sev,part)&2047;
}
fn profile_slope(profile,shift) {return (((profile>>shift)&63)^32)-32;}
// The cap of a capsule would leave a hemisphere of invisible flesh past
// the wound. Clip the last link at the same plane as the remaining mesh.
// The normal points from the attached part toward the missing part.
fn clip_stump(link,q,part,profile) {
    let normal=link+HIT_CLIP;
    if part>3 || tumbling(q) || species(q)==WIZARD {
        game_vector(normal,game_x(link+24)-game_x(link),game_y(link+24)-game_y(link),game_z(link+24)-game_z(link));
    }else {
        let axes=orc_arm_axes(orc_dance_frame(q),(part-2)*2+((profile&2047)>1000));
        let x=32;if part==3 {x= -32;}
        let y=profile_slope(profile,11);let z=profile_slope(profile,17);
        let i=0;
        while i<3 {
            let a=axes+4*i;
            store64(normal+8*i,x*orc_coord(a)+y*orc_coord(a+12)+z*orc_coord(a+24));
            i=i+1;
        }
        let sn=render__sin(load64(q+YAW));let cs=render__cos(load64(q+YAW));
        x=game_x(normal);y=game_y(normal);z=game_z(normal);
        if species(q)==ZOMBIE {y=y*76/83;}
        game_vector(normal,(x*cs-z*sn)/1000000,y,(x*sn+z*cs)/1000000);
    }
    fixed3_normalize(normal);
}
// Evaluate the original cut station on the current pose for stump effects.
fn wound_anchor(q,dance,part,profile) {
    if tumbling(q) {fallen_joints(q);}else {orc_joints(q,dance);}
    if part==1 {return hit_point(4);}
    let arm=5+(part-2)*4;let u=profile&2047;
    let far=(profile>>23)&2047;
    if far {
        // A second loose section ends at the previous wound. Replace the
        // fist in this scratch pose before computing the centre of mass.
        let end=hit_point(arm+3);let joint=arm;
        if far>1000 {joint=joint+1;far=far-1000;}
        bytes_copy(end,hit_point(joint),24);game_ragdoll_mix(end,hit_point(joint+1),far);
    }
    let at=arm;
    if u>1000 {at=at+1;u=u-1000;}
    let center=hit_point(at);
    game_ragdoll_mix(center,hit_point(at+1),u);
    return center;
}
// Match the rotation pivot in model-vertex.seta so the loose piece starts
// exactly where the animated mesh left it.
fn part_pivot(q,dance,part,profile) {
    let center=wound_anchor(q,dance,part,profile);
    if part!=1 {game_ragdoll_mix(center,hit_point(8+(part-2)*4),500);}
    return center;
}
fn brute_links(q,r) {
    if tumbling(q) {fallen_joints(q);}else {orc_joints(q,orc_dance_frame(q));}
    let scale=100;if species(q)==ZOMBIE {scale=78;}
    let sev=load64(q+SEVERED);
    hit_link(r,hit_point(0),hit_point(0),365*scale/100,0,0);
    hit_link(r,hit_point(0),hit_point(1),305*scale/100,0,3);
    if !(sev&SEVER_HEAD) {
        hit_link(r,hit_point(2),hit_point(3),154*scale/100,1,4);
        // The cranial vault ends at the jaw. A larger sphere shadows the
        // whole neck, even on a level stroke just above the shoulder.
        hit_link(r,hit_point(4),hit_point(4),150*scale/100,HIT_SKULL,7);
    }
    let part=2;
    while part<=3 {
        let a=5+(part-2)*4;let l=13+(part-2)*3;
        let cut=arm_cut(sev,part);let arm=9+(part-2)*4;let leg=20+(part-2)*5;
        if cut>0 {
            if cut<1000 {game_ragdoll_mix(hit_point(a+1),hit_point(a),1000-cut);}
            let link=hit_link(r,hit_point(a),hit_point(a+1),167*scale/100,part,arm);
            if cut<=1000 {clip_stump(link,q,part,cut_profile(sev,part));}
        }
        if cut>1000 {
            if cut<2000 {game_ragdoll_mix(hit_point(a+2),hit_point(a+1),2000-cut);}
            let link=hit_link(r,hit_point(a+1),hit_point(a+2),145*scale/100,part|HIT_DISTAL,arm+1);
            if cut<2000 {clip_stump(link,q,part,cut_profile(sev,part));}
        }
        if cut==2000 {hit_link(r,hit_point(a+2),hit_point(a+3),127*scale/100,0,arm+2);}
        hit_link(r,hit_point(l),hit_point(l+1),143*scale/100,0,leg);
        hit_link(r,hit_point(l+1),hit_point(l+2),128*scale/100,0,leg+1);
        part=part+1;
    }
}

// A spider has four separate pairs. Use the same gait as the drawn legs.
fn spider_part(side,pair) {return 4+pair+(side<0)*4;}
fn spider_gait(p,side,pair) {return (pair%2*2-1)*side*(render__sin(load64(p+WALK))/7600);}
// Spider records use the eight leg flags followed by six bits per leg.
// The joint runs from station 0 at the body to 1000 at the knee, then
// 2000 at the foot. The retained portion keeps walking with the gait.
fn leg_shift(part) {return 11+(part-4)*6;}
fn leg_station(sev,part) {
    if !(sev&(1<<(part-1))) {return 2000;}
    return ((sev>>leg_shift(part))&63)*2000/63;
}
fn leg_shape(side,pair,gait) {
    let d=pair*292-435;
    game_vector(leg_nodes,235*side,420,d/2);
    game_vector(leg_nodes+24,648*side,645+gait/2,d);
    game_vector(leg_nodes+48,915*side,30+as_max(0,gait),d*3/2+gait);
}
fn leg_point(out,u) {
    let a=leg_nodes;
    if u>1000 {a=a+24;u=u-1000;}
    bytes_copy(out,a,24);game_ragdoll_mix(out,a+24,u);
    return out;
}
fn leg_pivot(q,part,profile) {
    let side=1;if part>=8 {side= -1;}
    leg_shape(side,(part-4)%4,(profile>>11)-192);
    let pivot=leg_point(leg_nodes+96,1000+(profile&2047)/2);
    let yaw=load64(q+YAW);
    return posed_point(hit_point(0),q,render__sin(yaw),render__cos(yaw),game_x(pivot),game_y(pivot),game_z(pivot));
}
fn leg_world(out,q,sn,cs,u) {
    let v=leg_point(leg_nodes+72,u);
    return posed_point(out,q,sn,cs,game_x(v),game_y(v),game_z(v));
}
fn spider_links(q,r) {
    let sn=render__sin(load64(q+YAW));let cs=render__cos(load64(q+YAW));
    let sev=load64(q+SEVERED);let a=hit_point(0);let b=hit_point(1);let c=hit_point(2);
    posed_point(a,q,sn,cs,0,490,141);
    hit_link(r,a,a,375,0,0);
    if tumbling(q) {return 0;}
    if !(sev&SEVER_HEAD) {
        posed_point(a,q,sn,cs,0,409,-95);posed_point(b,q,sn,cs,0,409,-323);
        hit_link(r,a,b,210,1,0);
        hit_link(r,b,b,278,HIT_SKULL,0);
    }
    let s= -1;
    while s<=1 {
        let i=0;
        while i<4 {
            let part=spider_part(s,i);let cut=leg_station(sev,part);
            leg_shape(s,i,spider_gait(q,s,i));
            if cut>0 {
                leg_world(a,q,sn,cs,0);leg_world(b,q,sn,cs,as_min(1000,cut));
                let link=hit_link(r,a,b,55,part,0);
                if cut<=1000 {clip_stump(link,q,part,0);}
            }
            if cut>1000 {
                leg_world(c,q,sn,cs,cut);
                let link=hit_link(r,b,c,34,part|HIT_DISTAL,0);
                if cut<2000 {clip_stump(link,q,part,0);}
            }
            i=i+1;
        }
        s=s+2;
    }
}
fn prepare_hit_rig(q) {
    let r=hit_rig(q);store64(r,0);
    if precise_hits && species(q)==WIZARD {wizard_links(q,r);}
    else if species(q)==SPIDER {spider_links(q,r);}
    else if rag_brute(q) {brute_links(q,r);}
    return r;
}


// Keep the two confirmed endpoint poses for nearby moving targets. Only
// interpolate consecutive samples from the same stroke and target lifetime.
// An arm stepping onto the edge mid-swing is a real entry, while spawning
// or starting with the steel already inside it cannot manufacture one.
fn rig_sample(id,when) {return rig_history+((when&1)*max_fighters+id)*hit_rig_bytes;}
fn capture_rig(q,track) {
    let r=prepare_hit_rig(q);let i=seat(q);
    store64(rig_motion+i*8,0);
    if !load64(r) {return 0;}
    let now=rig_sample(i,tick);let prev=rig_sample(i,tick-1);
    bytes_copy(now,r,8+load64(r)*hit_link_bytes);
    let valid=load64(track+C_LAST)==tick-1 && load64(track+C_TARGET)==actor_address(i);
    store64(track+C_LAST,tick);
    if !load64(track) {store64(track+C_TARGET,actor_address(i));}
    if !valid || load64(prev)!=load64(r) {return 0;}
    let travel=0;let j=8;
    while j<=load64(r)*hit_link_bytes {
        if load64(prev+j+HIT_PART)!=load64(r+j+HIT_PART) {return 0;}
        let offset=0;
        while offset<=24 {
            let a=prev+j+offset;let b=r+j+offset;let y=game_y(b)-game_y(a);
            travel=as_max(travel,range2(a,b)+y*y);
            offset=offset+24;
        }
        j=j+hit_link_bytes;
    }
    // Discontinuous poses (teleportation or an interrupted attack) have
    // no physical path between them.
    if travel>0 && travel<800*800 {
        store64(rig_motion+i*8,1);
        return render_root(travel);
    }
    return 0;
}
fn move_rig(q,n,steps) {
    let i=seat(q);
    if !load64(rig_motion+i*8) {return 0;}
    let r=hit_rig(q);let now=rig_sample(i,tick);let prev=rig_sample(i,tick-1);
    let start=8;
    while start<=load64(r)*hit_link_bytes {
        let j=start;let end=start+48;
        let clip=now+start+HIT_CLIP;
        if game_x(clip) || game_y(clip) || game_z(clip) {end=start+hit_link_bytes;}
        while j<end {
            let v=load64(prev+j);
            store64(r+j,v+(load64(now+j)-v)*n/steps);
            j=j+8;
            if j==start+48 {j=start+HIT_CLIP;}
        }
        start=start+hit_link_bytes;
    }
}
// Project the motion of the *same* point on the moving bone. Sliding the
// closest point up an arm cannot add travel to the cut.
fn bone_approach(q,link,u,edge) {
    let i=seat(q);
    if !load64(rig_motion+i*8) {return 0;}
    let j=link-hit_rig(q);let now=rig_sample(i,tick)+j;let prev=rig_sample(i,tick-1)+j;
    let v=0;let a=0;
    while a<24 {
        let lo=load64(now+a)-load64(prev+a);let hi=load64(now+24+a)-load64(prev+24+a);
        v=v+blend_thousand(lo,hi,u)*load64(edge+a);a=a+8;
    }
    return v/1000000;
}
