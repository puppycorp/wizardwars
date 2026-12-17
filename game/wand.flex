// A short, tapered rowan wand. All collars and the crystal follow the
// same line, from the wrapped grip to the point of the casting flick.
fn wand_piece(x,y,z,dx,dy,dz,a,b,r,t,col) {
    rod(x+dx*a/1000,y+dy*a/1000,z+dz*a/1000,
        x+dx*b/1000,y+dy*b/1000,z+dz*b/1000,r,t,9,col);
}
fn wand(x,y,z,dx,dy,dz,flash) {
    wand_piece(x,y,z,dx,dy,dz,-242,814,32,14,0x2548281c);
    wand_piece(x,y,z,dx,dy,dz,-264,-196,17,37,brass);
    wand_piece(x,y,z,dx,dy,dz,-182,142,36,32,leather);
    wand_piece(x,y,z,dx,dy,dz,123,181,37,31,brass);
    wand_piece(x,y,z,dx,dy,dz,201,222,31,29,0x09ffd892);
    wand_piece(x,y,z,dx,dy,dz,570,631,26,17,brass);
    wand_piece(x,y,z,dx,dy,dz,712,817,17,39,brass);
    wand_piece(x,y,z,dx,dy,dz,809,926,21,45,0x038a45ff);
    wand_piece(x,y,z,dx,dy,dz,926,1030,45,1,0x03e3c2ff);
    if flash {
        let u=x+dx;let v=y+dy;let w=z+dz;
        let size=22+flash/16;
        jewel(u,v,w,size,size,0x03f9deff);
        let i=0;
        while i<6 {
            let a=i*60000+clock_fx*7340%360000;
            rod(u,v,w,u+render__cos(a)*flash/4400000,v+render__sin(a)*flash/4400000,
                w+render__cos(a*3)*flash/8300000,14,1,4,0x03bd72ff);
            i=i+1;
        }
    }
}
fn wand_flick(p) {
    let cast=load64(p+CAST);
    if !cast {return 0;}
    return ease_ticks(cast*1000+1000-pose_phase,10500);
}
// Undo the robe's twist and casting lean at both ends of the wand. At
// full extension its crystal sits directly on the simulated shot ray.
fn wand_ray(p,range,side,drop) {
    let yaw=load64(p+YAW);
    game_vector(local_points,game_x(p)+(load64(p+AIM_X)*range+render__cos(yaw)*side)/1000000,
        eye(p)+load64(p+AIM_Y)*range/1000000-drop,
        game_z(p)+(load64(p+AIM_Z)*range+render__sin(yaw)*side)/1000000);
    return grip_local(local_points,local_points);
}
fn cast_wand(p,x,y,z) {
    let t=wand_flick(p);let tip=wand_ray(p,1120,0,0);
    let dx=blend_thousand(461,game_x(tip),t)-x;
    let dy=blend_thousand(shoulder_y+230,game_y(tip),t)-y;
    let dz=blend_thousand(-603,game_z(tip),t)-z;
    wand(x,y,z,dx,dy,dz,as_clamp((load64(p+CAST)-7)*200,0,1000));
}

// Two flickering filaments wind around the projectile's velocity, including
// after a parry. Clip the tail while the bolt is leaving the casting hand.
fn stun_bolt(b) {
    let x=load64(b+8);let y=load64(b+16);let z=load64(b+24);
    let dx=load64(b+32);let dy=load64(b+40);let dz=load64(b+48);
    let h=as_max(1,render_root(dist2(dx,dz)));let d=as_max(1,render_root(h*h+dy*dy));
    let flight=wand_life-load64(b);
    let t=1000-pose_phase;
    // The tip flash covers the first metre. A newly redirected bolt
    // starts at the parry, with no tail sticking through the defender.
    let end=flight*5-9;
    if load64(b+BOUNCES) {
        let owner=bolt_owner(b);
        if owner {
            end=((x-game_x(owner))*dx+(y-eye(owner))*dy+(z-game_z(owner))*dz)*5/(d*d);
        }
    }else if flight<2 {return 0;}
    if end>1 {
        x=x-dx*t/1000;y=y-dy*t/1000;z=z-dz*t/1000;
        end=end-t/200;
    }
    end=as_clamp(end,0,13);
    let s= -1;
    while s<=1 {
        let a=x;let f=y;let g=z;let j=1;
        while j<=end {
            let turn=(clock_fx*33600-t*33+j*65000+j*j*9200)%360000;
            let r=as_min(125,j*53)*(19-j)/15;
            let u=render__sin(turn)*r*s/1000000;let v=render__cos(turn)*r*s/1000000;
            let xx=x-dx*j/5+(dz*u-dx*dy*v/d)/h;
            let yy=y-dy*j/5+h*v/d;
            let zz=z-dz*j/5-(dx*u+dz*dy*v/d)/h;
            rod(a,f,g,xx,yy,zz,23-j,15-j,5,0x03bd72ff);
            a=xx;f=yy;g=zz;j=j+1;
        }
        s=s+2;
    }
    rod(x,y,z,x-dx*end/5,y-dy*end/5,z-dz*end/5,51,2,7,0x03985bff);
    jewel(x,y,z,89,116,0x03f9eaff);
}
// Short arcs between the actual limbs, then a thinning ring of motes
// above the head until control returns.
fn stun_sparks(p) {
    let r=sampled_rag(p);let left=tumbling(p);let elapsed=wand_duration()-left;
    basis(0,0,0,0,0);
    let head=game_ragdoll_head(r);
    let size=as_min(1000,left*110);
    let i=0;
    while i<5 {
        let a=(clock_fx*11500+i*72000)%360000;
        let x=game_x(head)+render__cos(a)*size/3000000;
        let z=game_z(head)+render__sin(a)*size/3000000;
        let y=game_y(head)+462+render__sin(a*2)/17000;
        let c=0x03ce88ff;if i%2 {c=0x03ffe6ff;}
        jewel(x,y,z,size/33,size/16,c);
        i=i+1;
    }
    if elapsed>27 {return 0;}
    let s= -1;
    while s<=1 {
        let a=game_ragdoll_chest(r);let b=game_ragdoll_hand(r,s);
        if (clock_fx/4+s+1)%3==0 {a=r;b=game_ragdoll_foot(r,s);}
        let x=game_x(a);let y=game_y(a);let z=game_z(a);
        let j=1;
        while j<=5 {
            let turn=(clock_fx*71550+j*132600)%360000;
            let scatter=as_min(5-j,1)*(31-elapsed)*5;
            let u=blend_thousand(game_x(a),game_x(b),j*200)+render__sin(turn)*scatter/1000000;
            let v=blend_thousand(game_y(a),game_y(b),j*200)+render__cos(turn)*scatter/1000000;
            let w=blend_thousand(game_z(a),game_z(b),j*200)+render__sin(turn*2)*scatter/1000000;
            thread(x,y,z,u,v,w,14-elapsed/3,0x03c287ff);
            x=u;y=v;z=w;j=j+1;
        }
        s=s+2;
    }
}
