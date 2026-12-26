// The same two-segment elbow solver feeds the sleeves and the strike rig.
// Everything the simulation reads is in confirmed world space, never from
// the display camera or the predicted local hand.
fn wizard_elbow(out,s,y,hx,hy,hz,down) {
    let dx=hx-225*s;let dy=hy-y+36;let dz=hz-4;
    let reach2=as_max(1,dx*dx+dy*dy+dz*dz);
    let dot=dx*s*850+dy*down+dz*511;
    let px=850*s-dx*dot/reach2;let py=down-dy*dot/reach2;let pz=511-dz*dot/reach2;
    let bend=render_root(as_max(0,725*725-reach2))*500/as_max(1,render_root(px*px+py*py+pz*pz));
    return game_vector(out,(225*s+hx)/2+px*bend/1000,(y-36+hy)/2+py*bend/1000,(hz+4)/2+pz*bend/1000);
}
fn wizard_hit_yaw(q) {
    if frozen(q) && load64(q+ICE_POSE) {return load64(q+ICE_YAW);}
    return load64(q+YAW);
}
fn wizard_hit_point(q,i,x,y,z) {
    let stance=load64(q+STANCE);
    if stance==1 {y=y-466;}
    if stance==2 {let h=y;y=327+z;z=870-h;}
    let yaw=wizard_hit_yaw(q);
    return posed_point(hit_point(i),q,render__sin(yaw),render__cos(yaw),x,y,z);
}
fn wizard_skull(q) {
    if tumbling(q) {return game_ragdoll_head(ragdoll(seat(q)));}
    return wizard_hit_point(q,4,0,1583,-43);
}
// Part 1 is the neck. Parts 2 and 3 follow local -X and +X respectively.
// Use the actual solved links when the fighter is already tumbling.
fn wizard_arm(q,s,a) {
    if tumbling(q) {
        let r=ragdoll(seat(q));
        game_ragdoll_offset(hit_point(a),game_ragdoll_chest(r),hit_axes,s*225);
        bytes_copy(hit_point(a+1),game_ragdoll_elbow(r,s),48);
        return 1;
    }
    wizard_hit_point(q,a,225*s,1362,4);
    let k=ability(q);let cast_amt=as_min(12,load64(q+CAST))*75;
    if pose_charge(q) {cast_amt=124+pose_charge(q)*6;}
    let step=0;
    if (load64(q+HELD)&15) && game_grounded(q) {step=render__sin(load64(q+WALK))/3220;}
    let hx= -343;let hy=882;let hz= -216+step/3;
    let grip=0;let tool=sword(k) || k==SPEAR;
    if s>0 {
        hx=405;hy=1127+cast_amt/4;hz= -273-cast_amt/3;
        if k==PULSE || k==REPLAY || k==ARC {hx=265;hy=1310;hz= -354;}
        if k==BOW {hx=294;hy=1132;hz= -347;}
        if k==CROSSBOW {hx=220;hy=1273;hz= -375;}
        if k==STAFF {hx=379;hy=1152;hz= -334;}
        if tool {
            grip=blade_at(seat(q),0);
            if !actor_frame(seat(q)) {grip=0;hx=377;hy=1030;hz= -422;}
        }
        if vr_blade_direct(q) {grip=tracked_blade(q);}
        if grip && !load64(q+STANCE) {
            let yaw=wizard_hit_yaw(q);let cs=render__cos(yaw);let sn=render__sin(yaw);
            let dx=game_x(grip)-game_x(q);let dz=game_z(grip)-game_z(q);
            hx=(dx*cs+dz*sn)/1000000;hz=(dz*cs-dx*sn)/1000000;hy=game_y(grip)-game_y(q);
        }
    }else if guarding(q) || parrying(q) || cast_amt {
        hx= -334;hy=1424;hz= -592;
    }else if k==PULSE || k==REPLAY || k==ARC {
        hx=113;hy=1262;hz= -652;
    }else if k==CROSSBOW {hx=120;hy=1253;hz= -590;}
    if tool || k==BOW || k==CROSSBOW || cast_amt || (s<0 && (guarding(q) || parrying(q))) {
        let elbow=wizard_elbow(hit_point(a+1),s,1398,hx,hy,hz,-790);
        wizard_hit_point(q,a+1,game_x(elbow),game_y(elbow),game_z(elbow));
    }else {wizard_hit_point(q,a+1,342*s,1125,(hz+119)/2);}
    wizard_hit_point(q,a+2,hx,hy,hz);
}
fn wizard_links(q,r) {
    let sev=load64(q+SEVERED);
    if tumbling(q) {
        let body=ragdoll(seat(q));let chest=game_ragdoll_chest(body);
        game_ragdoll_frame(hit_axes,game_ragdoll_yaw(body),body,chest);
        bytes_copy(hit_point(0),body,24);
        game_ragdoll_offset(hit_point(1),chest,hit_axes+24,-180);
        bytes_copy(hit_point(2),chest,24);
        bytes_copy(hit_point(4),game_ragdoll_head(body),24);
        bytes_copy(hit_point(3),chest,24);game_ragdoll_mix(hit_point(3),hit_point(4),590);
    }else {
        wizard_hit_point(q,0,0,874,0);wizard_hit_point(q,1,0,1185,0);
        wizard_hit_point(q,2,0,1378,0);wizard_hit_point(q,3,0,1503,-27);
        wizard_skull(q);
    }
    hit_link(r,hit_point(0),hit_point(1),193,0,0);
    if !(sev&SEVER_HEAD) {
        hit_link(r,hit_point(2),hit_point(3),84,1,0);
        hit_link(r,hit_point(4),hit_point(4),115,HIT_SKULL,0);
    }
    let s= -1;
    while s<=1 {
        let part=2+(s>0);let a=5+(part-2)*4;let l=13+(part-2)*3;
        wizard_arm(q,s,a);
        let last=arm_cut(sev,part);
        if last>0 {
            if last<1000 {bytes_copy(hit_point(a+1),link_point(hit_point(a+3),hit_point(a),last),24);}
            let upper=hit_link(r,hit_point(a),hit_point(a+1),91,part,0);
            if last<=1000 {clip_stump(upper,q,part,last);}
        }
        if last>1000 {
            if last<2000 {bytes_copy(hit_point(a+2),link_point(hit_point(a+3),hit_point(a+1),last-1000),24);}
            let fore=hit_link(r,hit_point(a+1),hit_point(a+2),77,part|HIT_DISTAL,0);
            if last<2000 {clip_stump(fore,q,part,last);}
        }
        if tumbling(q) {
            let body=ragdoll(seat(q));
            game_ragdoll_offset(hit_point(l),body,hit_axes,s*95);
            bytes_copy(hit_point(l+1),game_ragdoll_knee(body,s),48);
        }else {
            wizard_hit_point(q,l,s*91,899,0);
            let bend=0;if load64(q+STANCE)==1 {bend=233;}
            wizard_hit_point(q,l+1,s*114,461+bend,-57-bend);
            wizard_hit_point(q,l+2,s*144,94+2*bend,0);
        }
        hit_link(r,hit_point(l),hit_point(l+1),103,0,0);
        hit_link(r,hit_point(l+1),hit_point(l+2),91,0,0);
        s=s+2;
    }
}

// Resolve the swept centre, not the height of the rock's last position.
// A box candidate near the hat can still miss the skull. -1 defers that
// contact until the stone really reaches the target, 0 is an ordinary hit,
// and a positive value is one plus the entry time in millionths.
fn rock_skull(q,x,y,z,dx,dy,dz,radius,box_at) {
    let head=wizard_skull(q);
    let ax=game_x(head)-x;let ay=game_y(head)-y;let az=game_z(head)-z;
    let low=game_y(head)-112;
    if y+dy*box_at/1000000<low {return 0;}
    let speed2=dist2(dx,dz)+dy*dy;
    let dot=ax*dx+ay*dy+az*dz;
    let reach=radius+120;
    let delta=dist2(ax,az)+ay*ay-reach*reach;
    if delta<=0 {return 1;}
    // No ray extending past this tick, through a shield, or across a wall.
    let discriminant=dot*dot-delta*speed2;
    if dot<=0 || discriminant<0 {
        if y-radius<low && y+dy-radius<low {return 0;}
        return -1;
    }
    let at=(dot-render_root(discriminant))*1000000/speed2;
    if at>1000000 {return -1;}
    if y+dy*at/1000000<low {return 0;}
    return at+1;
}
