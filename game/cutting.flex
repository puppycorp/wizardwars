import "anatomy.flex";

// Contact along each of the five bevel segments is measured in millionths
// from its start. On an articulated target keep the closest point on the
// struck bone as well, so the outside of an elbow cannot cut a shoulder.
global hit_bytes=48;
global H_LINK=16;
global H_ALONG=24;
global H_DIST2=32;
global H_EDGE=40;
global steel_prev=0;
global steel_now=0;
global steel_sample=0;
global steel_segments=0;
global hit_probe=0;
global edge_from=0;
global edge_to=0;

// An edge-first contact can span several 60 Hz ticks. Reserve the strike's
// one hit on entry, then settle it as a wound or a cut on follow-through.
// These records belong to the attacker and the original target generation.
global cut_tracks=0;
global track_bytes=208;
global C_TARGET=8;
global C_POINT=16;
global C_STATION=40;
global C_TRAVEL=48;
global C_MOTION=56;
global C_LINK=80;
global C_LAST=88;
global C_ENTRY=96;
global C_MARK=120;
global C_END=192;
global C_BRACER=200;
fn cutting_init() {
    anatomy_init();
    hit_probe=alloc(hit_bytes);edge_from=alloc(24);edge_to=alloc(24);
    steel_prev=alloc(144);steel_now=alloc(144);steel_sample=alloc(144);
    cut_tracks=alloc(max_fighters*max_fighters*track_bytes);
}
fn cut_track(id,target) {return cut_tracks+(id*max_fighters+target)*track_bytes;}
fn clear_cuts(id) {bytes_fill(cut_track(id,0),0,max_fighters*track_bytes);}

// The glowing bevel on katana.mesh sits below the centreline. Sample it
// directly, including the much steeper final 72 mm up to the point. Keep
// distances in the same guard-to-tip units as cover and parry contacts.
fn steel_shape(out,b) {
    if steel_segments==2 {bytes_copy(out,b+B_ROOT,72);return 0;}
    blade_point(b,out,862,-25);
    blade_point(b,out+24,1461,4);
    blade_point(b,out+48,2060,63);
    blade_point(b,out+72,2674,146);
    blade_point(b,out+96,3134,225);
    blade_point(b,out+120,3287,357);
}
fn steel_point(out,steel,at) {
    let a=steel+24*(at/1000000);let t=at%1000000;
    if at==steel_segments*1000000 {bytes_copy(out,a,24);return out;}
    game_vector(out,game_x(a)+(game_x(a+24)-game_x(a))*t/1000000,
        game_y(a)+(game_y(a+24)-game_y(a))*t/1000000,
        game_z(a)+(game_z(a+24)-game_z(a))*t/1000000);
    return out;
}
fn steel_distance(segment,t) {
    if steel_segments==2 {return segment*1000000+t;}
    if segment<3 {return segment*500000+t/2;}
    if segment==3 {return 1500000+t*3/8;}
    return 1875000+t/8;
}

// Minimise |A + tD - (B + uE)| on two finite segments. If the projection
// falls off either end, clamp it and project onto the other segment again.
// A zero-length bone is a sphere. Parallel and end-on blades can still hit.
fn probe_link(hit,a,segment,link,limit) {
    let dx=game_x(a+24)-game_x(a);let dy=game_y(a+24)-game_y(a);let dz=game_z(a+24)-game_z(a);
    let ex=game_x(link+24)-game_x(link);let ey=game_y(link+24)-game_y(link);let ez=game_z(link+24)-game_z(link);
    let x=game_x(link)-game_x(a);let y=game_y(link)-game_y(a);let z=game_z(link)-game_z(a);
    let dd=dx*dx+dy*dy+dz*dz;
    if !dd {return 0;}
    let lo=0;let hi=1000000;
    let clip=link+HIT_CLIP;
    let nx=game_x(clip);let ny=game_y(clip);let nz=game_z(clip);
    if nx || ny || nz {
        // Restrict the finite bevel segment to the attached side before
        // solving for its closest point. Either endpoint can cross first.
        let from= -((x+ex)*nx+(y+ey)*ny+(z+ez)*nz)-5000000;
        let to=from+dx*nx+dy*ny+dz*nz;
        if from>0 && to>0 {return 0;}
        if from>0 {lo=from*1000000/(from-to);}
        else if to>0 {hi=from*1000000/(from-to);}
    }
    let ee=ex*ex+ey*ey+ez*ez;let de=dx*ex+dy*ey+dz*ez;
    let dr=dx*x+dy*y+dz*z;let er=ex*x+ey*y+ez*z;
    let det=dd*ee-de*de;let t=0;let u=0;
    if det>0 {t=as_clamp(ee*dr-de*er,0,det)*1000000/det;}
    t=as_clamp(t,lo,hi);
    if ee {u=as_clamp((de*t-er*1000000)/ee,0,1000000);}
    t=as_clamp((dr*1000000+de*u)/dd,lo,hi);
    let at=steel_distance(segment,t);
    if at>=limit {return 0;}
    x=x+(ex*u-dx*t)/1000000;y=y+(ey*u-dy*t)/1000000;z=z+(ez*u-dz*t)/1000000;
    let r=load64(link+HIT_RADIUS)+5;
    if steel_segments==2 {r=r+14;}
    let d=x*x+y*y+z*z;
    if d>r*r {return 0;}
    // The upper-arm capsule rounds off above the shoulder. Trim the
    // proximal cap in the direction of the torso, so a blade passing
    // above the sleeve can reach the exposed neck even on a tilted body.
    let tag=load64(link+HIT_PART);
    if !u && (tag==2 || tag==3) && species(load64(hit+8))==WIZARD {
        let trunk=hit_rig(load64(hit+8))+8;
        let ax=game_x(trunk+24)-game_x(trunk);let ay=game_y(trunk+24)-game_y(trunk);
        let az=game_z(trunk+24)-game_z(trunk);
        if -(x*ax+y*ay+z*az)>36*render_root(dist2(ax,az)+ay*ay) {return 0;}
    }
    if load64(hit+H_LINK) {
        let old=load64(load64(hit+H_LINK)+HIT_PART)&15;
        let part=load64(link+HIT_PART)&15;
        // A single arm can straddle the bend of the sword or the elbow.
        // Follow its closest bone. Otherwise resolve from guard to tip.
        if part && part==old {
            if d>=load64(hit+H_DIST2) {return 0;}
        }else if at>=load64(hit) {return 0;}
    }
    store64(hit+H_EDGE,segment*1000000+t);
    store64(hit,at);store64(hit+H_LINK,link);store64(hit+H_ALONG,u/1000);store64(hit+H_DIST2,d);
    return 1;
}
fn body_contact(hit,b,q,limit,track) {
    let part=load64(track);
    let r=hit_rig(q);let i=0;
    store64(hit,2000001);store64(hit+8,q);store64(hit+H_LINK,0);
    if !load64(r) {
        store64(hit,blade_contact(b,q+BOX));
        return load64(hit)<limit;
    }
    while i<load64(r) {
        let link=r+8+i*hit_link_bytes;
        let tag=load64(link+HIT_PART);
        if !part || ((tag&15)==part && (!load64(track+C_LINK) || tag==load64(track+C_LINK))) {
            let j=0;
            while j<steel_segments {
                probe_link(hit,steel_sample+j*24,j,link,limit);
                j=j+1;
            }
        }
        i=i+1;
    }
    return load64(hit)<limit;
}
fn link_point(out,link,u) {
    bytes_copy(out,link,24);
    game_ragdoll_mix(out,link+24,u);
    return out;
}

// A sharp stroke travels toward the glowing, concave (-edge) side of
// katana.mesh. Use velocity at this point on the steel, not the tip speed.
// The blade's cutting plane must cross the bone, not run down its length.
fn edge_speed(b,v,minimum) {
    let x=game_x(v);let y=game_y(v);let z=game_z(v);
    let edge=b+B_EDGE;
    let speed= -(x*game_x(edge)+y*game_y(edge)+z*game_z(edge))/1000000;
    if speed<minimum || speed*speed*100<(x*x+y*y+z*z)*49 {return 0;}
    return speed;
}
fn cut_speed(b,link,v,part) {
    let minimum=55;if part==1 {minimum=78;}
    let speed=edge_speed(b,v,minimum);
    if !speed {return 0;}
    let axis=b+B_AXIS;let edge=b+B_EDGE;
    let ax=game_x(axis);let ay=game_y(axis);let az=game_z(axis);
    let nx=(ay*game_z(edge)-az*game_y(edge))/1000000;
    let ny=(az*game_x(edge)-ax*game_z(edge))/1000000;
    let nz=(ax*game_y(edge)-ay*game_x(edge))/1000000;
    let dx=game_x(link+24)-game_x(link);let dy=game_y(link+24)-game_y(link);let dz=game_z(link+24)-game_z(link);
    let across=game_abs(nx*dx+ny*dy+nz*dz);
    if across<render_root(dx*dx+dy*dy+dz*dz)*520000 {return 0;}
    return speed;
}
fn cut_projection(axis,x,y,z) {
    return (x*orc_coord(axis)+y*orc_coord(axis+4)+z*orc_coord(axis+8))/1000;
}
// Convert a fraction of the surviving link to the original arm, even if
// the hand or part of the forearm was already removed by a previous cut.
fn bone_station(raw,u,last) {
    if raw&HIT_DISTAL {return 1000+(last-1000)*u/1000;}
    return as_min(1000,last)*u/1000;
}
// Save the first touch independently of the later crossing of the bone.
// A stopped edge leaves a line on this surface, even if the arm has moved
// or the wielder has already reversed or changed weapons by then.
fn mark_entry(track,q,b,hit) {
    let m=track+C_MARK;let link=load64(hit+H_LINK);
    bytes_copy(track+C_ENTRY,blade_pt,24);store64(m,0);
    if !rag_brute(q) || tumbling(q) {return 0;}
    let raw=load64(link+HIT_PART);let part=raw&15;
    if (part==2 || part==3) && raw&HIT_DISTAL {
        let u=bone_station(raw,load64(hit+H_ALONG),arm_cut(load64(q+SEVERED),part));
        // The two brass rims on the baked forearm span x=1.135..1.557
        // between the elbow at .93 and the wrist at 1.60.
        store64(track+C_BRACER,u>=1306 && u<=1936);
    }
    let origin=m+24;let normal=m+48;
    game_vector(origin,game_x(blade_pt)-game_x(q),game_y(blade_pt)-game_y(q),game_z(blade_pt)-game_z(q));
    // Transport the offset from the interpolated bone to this clip sample.
    if load64(rig_motion+seat(q)*8) {
        let current=rig_sample(seat(q),tick)+(link-hit_rig(q));let i=0;
        while i<24 {
            let a=load64(current+i)-load64(link+i);
            let d=load64(current+24+i)-load64(link+24+i);
            store64(origin+i,load64(origin+i)+blend_thousand(a,d,load64(hit+H_ALONG)));
            i=i+8;
        }
    }
    fixed3_cross(normal,b+B_AXIS,b+B_EDGE);
    if !fixed3_normalize(normal) {return 0;}
    let sn=render__sin(load64(q+YAW));let cs=render__cos(load64(q+YAW));
    let i=origin;
    while i<=normal {
        let x=game_x(i);let z=game_z(i);
        game_vector(i,(x*cs+z*sn)/1000000,game_y(i),(z*cs-x*sn)/1000000);
        i=i+24;
    }
    if species(q)==ZOMBIE {
        let lean=actor_windup(seat(q))*350/24;
        let z=game_z(origin)+lean*ease_ticks(game_y(origin)-350,1650)/1000;
        game_vector(origin,game_x(origin)*100/76,game_y(origin)*100/83,z*100/76);
        store64(normal+8,game_y(normal)*83/76);
    }
    store64(m,actor_address(seat(q)));store64(m+8,orc_dance_frame(q));
    store64(m+16,load64(link+HIT_JOINT));
}
fn cut_section(q,b,part,u) {
    if part<2 || part>3 || tumbling(q) || species(q)==WIZARD {return u;}
    fixed3_cross(edge_from,b+B_AXIS,b+B_EDGE);
    let sn=render__sin(load64(q+YAW));let cs=render__cos(load64(q+YAW));
    let x=(cs*game_x(edge_from)+sn*game_z(edge_from))/1000000;
    let z=(cs*game_z(edge_from)-sn*game_x(edge_from))/1000000;
    let y=game_y(edge_from);if species(q)==ZOMBIE {y=y*83/76;}
    let axes=orc_arm_axes(orc_dance_frame(q),(part-2)*2+(u>1000));
    let along=cut_projection(axes,x,y,z);
    if part==3 {along= -along;}
    if game_abs(along)<100000 {return u;}
    let slope_y=as_clamp(cut_projection(axes+12,x,y,z)*32/along,-31,31);
    let slope_z=as_clamp(cut_projection(axes+24,x,y,z)*32/along,-31,31);
    return u|((slope_y&63)<<11)|((slope_z&63)<<17);
}
// Return 0 for an ordinary wound, 1 while the edge is inside the limb,
// and 2 only after it has passed the bone and cut into the opposite side.
fn trace_cut(p,q,b,hit,track,n,steps) {
    let link=load64(hit+H_LINK);let raw=load64(link+HIT_PART);let part=raw&15;
    if !part || part==HIT_SKULL || !sword(ability(p)) || actor_form(seat(p))==6 {return 0;}
    let sev=load64(q+SEVERED);let end=0;
    if sev&(1<<(part-1)) {
        if part<2 || part>3 || species(q)==WIZARD {return 0;}
        end=cut_profile(sev,part);
    }
    if load64(track) && end!=load64(track+C_END) {return 0;}
    let t=load64(hit);let u=load64(hit+H_ALONG);
    let speed=cut_speed(b,link,edge_to,part);
    if !speed {return 0;}
    speed=speed+bone_approach(q,link,u,b+B_EDGE);
    if speed<=0 {return 0;}
    let bone=link_point(edge_from,link,u);let edge=b+B_EDGE;
    let gap=((game_x(blade_pt)-game_x(bone))*game_x(edge)+(game_y(blade_pt)-game_y(bone))*game_y(edge)+
        (game_z(blade_pt)-game_z(bone))*game_z(edge))/1000000;
    let radius=load64(link+HIT_RADIUS);
    if !load64(track) {
        // Starting embedded, brushing an end cap or merely pulling the
        // hilt out of the enemy cannot supply the entry side of a cut.
        if gap<radius/2 || (!n && load64(hit+H_DIST2)<radius*radius) {return 0;}
        store64(track,part);store64(track+C_TARGET,actor_address(seat(q)));
        store64(track+C_END,end);
        bytes_copy(track+C_POINT,blade_pt,24);
        bytes_copy(track+C_MOTION,edge_to,24);
        store64(track+C_TRAVEL,0);store64(track+C_STATION,0);store64(track+C_LINK,0);
    }else if n {
        store64(track+C_TRAVEL,load64(track+C_TRAVEL)+speed*n/steps-speed*(n-1)/steps);
    }
    if !load64(track+C_STATION) {
        // A finite blade must cross the interior of a finite bone. A tip
        // that just touches the outside or passes beyond the wrist wounds.
        let core=as_min(29,radius/3);
        if u>0 && u<1000 && t>35000 && t<1950000 && load64(hit+H_DIST2)<=core*core {
            let last=2000;if end {last=end&2047;}
            u=bone_station(raw,u,last);
            if end && (!u || last-u<120) {return 0;}
            bytes_copy(track+C_POINT,bone,24);bytes_copy(track+C_MOTION,edge_to,24);
            store64(track+C_LINK,raw);
            store64(track+C_STATION,cut_section(q,b,part,u));
        }else if gap< -core {return 0;}
    }
    if load64(track+C_STATION) && gap<= -radius*2/3 && load64(track+C_TRAVEL)>=radius*3/2 {return 2;}
    return 1;
}
