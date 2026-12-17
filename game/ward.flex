// The front ward is a circular window cut from a flat strip and two
// tangent cylinders. Coordinates are millimetres right, up and forward
// in the defender's yaw frame.
global ward_radius=956;
global ward_reach=845;
global ward_flat=180;
global ward_curve=1100;
global ward_sample=0;
fn ward_height(p) {return eye(p)-443;}
fn ward_wing(u) {return u-as_clamp(u,-ward_flat,ward_flat);}
fn ward_depth(u) {
    let a=ward_wing(u);
    return ward_reach-ward_curve+render_root(ward_curve*ward_curve-a*a);
}
// Find the nearest point on the curved rim. The squared distance has its
// minimum where the vector to the core is perpendicular to the tangent
// (h, -u, -h * wing / arc). Symmetry leaves one quadrant to search.
fn ward_rim(u,h,f) {
    let low=0;let high=90000;
    while high-low>32 {
        let a=(low+high)/2;
        let x=(render__sin(a)*ward_radius+500000)/1000000;
        let y=(render__cos(a)*ward_radius+500000)/1000000;
        let d=ward_depth(x);
        let slope=game_abs(h)*x-game_abs(u)*y+(f-d)*y*ward_wing(x)/(d+ward_curve-ward_reach);
        if slope<0 {low=a;}else {high=a;}
    }
    let x=(render__sin(high)*ward_radius+500000)/1000000;
    let y=(render__cos(high)*ward_radius+500000)/1000000;
    if u<0 {x= -x;}if h<0 {y= -y;}
    game_vector(ward_sample,x,y,ward_depth(x));
}
// Project a core onto the impact surface. A large Firebolt touches a
// wing closer to the middle than its centreline suggests.
fn ward_surface(u,h,f,r) {
    let x=u-ward_wing(u)*r/(ward_curve+r);
    if dist2(x,h)<=ward_radius*ward_radius {
        game_vector(ward_sample,x,h,ward_depth(x));return 1;
    }
    ward_rim(u,h,f);return 0;
}

// Earliest contact along the whole tick, in millionths. Expand the plane
// and the two arcs by the flying core's radius. A guard raised with the
// shot already between the face and the wizard can catch it immediately.
fn ward_contact(p,x,y,z,dx,dy,dz,r) {
    let miss=1000001;
    x=x-game_x(p);z=z-game_z(p);y=y-ward_height(p);
    let reach=ward_radius+r;
    if game_abs(x)>reach+ward_reach+game_abs(dx) || game_abs(z)>reach+ward_reach+game_abs(dz) ||
        game_abs(y)>reach+game_abs(dy) || !facing(p,-dx,-dz) {return miss;}
    let sn=render__sin(load64(p+YAW));let cs=render__cos(load64(p+YAW));
    let u=(x*cs+z*sn)/1000000;let du=(dx*cs+dz*sn)/1000000;
    let f=(x*sn-z*cs)/1000000;let approach=(dz*cs-dx*sn)/1000000;
    if approach<=0 || f<0 || f-approach>ward_reach+r {return miss;}
    let t=as_max(0,(f-ward_reach-r)*1000000/approach);
    let side=u+du*t/1000000;
    if game_abs(side)>ward_flat {
        let a=u-ward_flat;if side<0 {a=u+ward_flat;}
        let b=f-ward_reach+ward_curve;
        let radius=ward_curve+r;
        let outside=dist2(a,b)-radius*radius;
        if outside>0 {
            let speed2=dist2(du,approach);
            let toward=b*approach-a*du;
            let disc=toward*toward-speed2*outside;
            if toward<=0 || disc<0 {return miss;}
            t=(toward-render_root(disc))*1000000/speed2;
            if t>1000000 {return miss;}
            side=u+du*t/1000000;
        }
    }
    // At the lip, expanding both the aperture and the depth by r would
    // catch the core before it touches anything. Advance to the plane
    // tangent to the rounded lip until the gap closes (1 mm tolerance).
    while t<=1000000 {
        let h=y+dy*t/1000000;let depth=f-approach*t/1000000;
        if depth<0 {return miss;}
        // A sloping shot may still be closing on the top or side.
        if dist2(side,h)>reach*reach && (!r || side*du+h*dy>=0) {return miss;}
        if !r || ward_surface(side,h,depth,r) {return t;}
        let a=side-game_x(ward_sample);let b=h-game_y(ward_sample);let c=depth-game_z(ward_sample);
        let distance=render_root(dist2(a,b)+c*c);
        if distance<=r+1 {return t;}
        let closing=c*approach-a*du-b*dy;
        if closing<=0 {return miss;}
        t=t+as_max(1,(distance-r)*distance*1000000/closing);
        side=u+du*t/1000000;
    }
    return miss;
}

fn ward_point(p,x,y,z,r) {
    let sn=render__sin(load64(p+YAW));let cs=render__cos(load64(p+YAW));
    x=x-game_x(p);z=z-game_z(p);
    ward_surface((x*cs+z*sn)/1000000,y-ward_height(p),(x*sn-z*cs)/1000000,r);
}

// Centre returns follow the crosshair. Each wing turns that direction
// outwards by twice its local normal angle, as for a mirror. Rotate in
// the horizontal plane so the caster still controls elevation.
fn ward_return(p,v,speed,u) {
    let a=ward_wing(u);let square=ward_curve*ward_curve;
    let sn=2*a*render_root(square-a*a);let cs=square-2*a*a;
    let x=load64(p+AIM_X);let z=load64(p+AIM_Z);
    let rx=(x*cs-z*sn)*speed/(square*1000000);
    let rz=(z*cs+x*sn)*speed/(square*1000000);
    game_vector(v,rx,load64(p+AIM_Y)*speed/1000000,rz);
}
