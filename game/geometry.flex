import "replay.flex";

global scene=0;
global overview=0;
global grips=0;
global local_points=0;
global rings=0;
global base_x=0;
global base_y=0;
global base_z=0;
global yaw_sin=0;
global yaw_cos=1000000;
global tilt_sin=0;
global tilt_cos=1000000;
global roll_sin=0;
global roll_cos=1000000;
global ghost=0;
global clock_fx=0;
global observed=0;
global hide_body=0;
global MENU=0;
global PLAY=1;
global PAUSE=2;
global LOST=3;
global mode=0;
// game_scene stores signed shorts. One scene unit is 2 mm, covering the
// 100 m arena and its skyline without changing the simulation's units.
// The high colour byte tags the material in stone-fragment.seta.
fn stone(x,y,z,u,v,w,c) {
    game_box(scene,x/2,y/2,z/2,u/2,v/2,w/2,c);
}
fn column(x,z,y,h,r,c) {
    stone(x-r,y,z-r,x+r,y+h,z+r,c);
}
fn taper(x,z,y,h,r,c) {
    let a=(x-r)/2;let b=(z-r)/2;let u=(x+r)/2;let v=(z+r)/2;
    let top=(y+h)/2;
    x=x/2;z=z/2;y=y/2;
    game_triangle(scene,a,y,v,u,y,v,x,top,z,c);
    game_triangle(scene,u,y,v,u,y,b,x,top,z,c);
    game_triangle(scene,u,y,b,a,y,b,x,top,z,c);
    game_triangle(scene,a,y,b,a,y,v,x,top,z,c);
}
// Ground decals encode local UVs in the two low colour bytes.
fn decal(x,z,r,tag) {
    return decal_at(x,ground_y(x,z),z,r,tag);
}
fn decal_at(x,y,z,r,tag) {
    let a=(x-r)/2;let b=(z-r)/2;let u=(x+r)/2;let v=(z+r)/2;
    let base=game_count(scene);let height=y/2+4;
    if height<4 && tag==0x04000000 {return 0;}
    game_quad(scene,a,height,b,a,height,v,u,height,v,u,height,b,tag);
    encode_uv(base);
}
fn encode_uv(base) {
    if game_count(scene)==base+6 {
        let start=game_vertices(scene)+base*16;
        store8(start+16+14,255);
        store8(start+32+13,255);store8(start+32+14,255);
        store8(start+64+13,255);store8(start+64+14,255);
        store8(start+80+13,255);
    }
}
// Pack the direction from a spell's centre into the unused RGB channels.
// The shader can follow a moving cast without sliding over world-space UVs.
fn signed_short(p) {return ((load8(p)|(load8(p+1)<<8))^32768)-32768;}
fn spell_uv(first,x,y,z,r) {
    let center=point(0,x,y,z);
    let v=game_vertices(scene)+first*16;
    let end=game_vertices(scene)+game_count(scene)*16;
    while v<end {
        store8(v+12,as_clamp(128+(signed_short(v)-game_x(center))*254/r,0,255));
        store8(v+13,as_clamp(128+(signed_short(v+2)-game_y(center))*254/r,0,255));
        store8(v+14,as_clamp(128+(signed_short(v+4)-game_z(center))*254/r,0,255));
        v=v+16;
    }
}

// A small local frame for articulated figures. +X points to the right,
// -Z faces forward. Transform points before packing to signed shorts.
fn basis(x,y,z,heading,tilt) {
    base_x=x;base_y=y;base_z=z;
    yaw_sin=render__sin(heading);yaw_cos=render__cos(heading);
    tilt_sin=render__sin(tilt);tilt_cos=render__cos(tilt);ghost=0;
    roll_sin=0;roll_cos=1000000;
}
fn point(i,x,y,z) {
    let v=local_points+i*24;
    if roll_sin || roll_cos<0 {
        let u=(x*roll_cos-y*roll_sin)/1000000;
        y=(x*roll_sin+y*roll_cos)/1000000;x=u;
    }
    let yy=(y*tilt_cos+z*tilt_sin)/1000000;
    let zz=(z*tilt_cos-y*tilt_sin)/1000000;
    return game_vector(v,(base_x+(x*yaw_cos-zz*yaw_sin)/1000000)/2,(base_y+yy)/2,
        (base_z+(x*yaw_sin+zz*yaw_cos)/1000000)/2);
}
fn face(a,b,c,d,col) {
    if ghost {col=0x0e000000|(col&0xffffff);}
    game_quad(scene,load64(a),load64(a+8),load64(a+16),load64(b),load64(b+8),load64(b+16),
        load64(c),load64(c+8),load64(c+16),load64(d),load64(d+8),load64(d+16),col);
}
fn plane(ax,ay,az,bx,by,bz,cx,cy,cz,dx,dy,dz,col) {
    face(point(0,ax,ay,az),point(1,bx,by,bz),point(2,cx,cy,cz),point(3,dx,dy,dz),col);
}
// Limbs and effects reuse the same regular cross sections. Cache the
// exact coordinates so a crowd does not repeat thousands of trig calls.
fn section(sides) {
    if !rings {rings=gui__zero(alloc(65*8),65*8);}
    require(sides>0 && sides<=64,"Geometry ring size");
    let slot=rings+sides*8;
    if !load64(slot) {
        let data=alloc(16*sides);let i=0;
        while i<sides {
            let a=(i+1)*360000/sides;
            store64(data+i*16,render__cos(a));store64(data+i*16+8,render__sin(a));
            i=i+1;
        }
        store64(slot,data);
    }
    return load64(slot);
}
// Join two offset elliptical rings.
fn loft(x,y,z,rx,rz,u,v,w,ru,rw,sides,c) {
    let i=0;let a=1000000;let b=0;let unit=section(sides);
    while i<sides {
        let f=load64(unit+i*16);let g=load64(unit+i*16+8);
        plane(x+a*rx/1000000,y,z+b*rz/1000000,u+a*ru/1000000,v,w+b*rw/1000000,
              u+f*ru/1000000,v,w+g*rw/1000000,x+f*rx/1000000,y,z+g*rz/1000000,c);
        i=i+1;a=f;b=g;
    }
}
fn band(x,y,z,h,rx,rz,c) {
    loft(x,y,z,rx,rz,x,y+h,z,rx,rz,10,c);
}
fn jewel(x,y,z,r,h,col) {
    loft(x,y-h,z,0,0,x,y,z,r,r,6,col);
    loft(x,y,z,r,r,x,y+h,z,0,0,6,col);
}
// A tapered rod with a cross section perpendicular to the actual limb.
// This also supplies the geometry for tethers and projected spell traces.
fn rod(x,y,z,u,v,w,r,t,sides,c) {
    let dx=u-x;let dy=v-y;let dz=w-z;
    let d=render_root(dist2(dx,dz)+dy*dy);
    if !d {return 0;}
    let h=render_root(dist2(dx,dz));let ax=1000;let az=0;
    if h {ax=dz*1000/h;az= -dx*1000/h;}
    let bx=dy*az/d;let by=(dz*ax-dx*az)/d;let bz= -dy*ax/d;
    let ex=ax;let ey=0;let ez=az;let i=0;let unit=section(sides);
    while i<sides {
        let a=load64(unit+i*16);let b=load64(unit+i*16+8);
        let fx=(ax*a+bx*b)/1000000;let fy=by*b/1000000;let fz=(az*a+bz*b)/1000000;
        plane(x+ex*r/1000,y+ey*r/1000,z+ez*r/1000,x+fx*r/1000,y+fy*r/1000,z+fz*r/1000,
              u+fx*t/1000,v+fy*t/1000,w+fz*t/1000,u+ex*t/1000,v+ey*t/1000,w+ez*t/1000,c);
        ex=fx;ey=fy;ez=fz;i=i+1;
    }
}
fn thread(x,y,z,u,v,w,r,c) {rod(x,y,z,u,v,w,r,r,4,c);}
fn halo(x,y,z,rx,ry,r,angle,col) {
    let i=0;let a=render__cos(angle);let b=render__sin(angle);
    while i<24 {
        let f=render__cos(angle+(i+1)*15000);let g=render__sin(angle+(i+1)*15000);
        plane(x+a*rx/1000000,y+b*ry/1000000,z,x+f*rx/1000000,y+g*ry/1000000,z,
            x+f*(rx-r)/1000000,y+g*(ry-r)/1000000,z,x+a*(rx-r)/1000000,y+b*(ry-r)/1000000,z,col);
        a=f;b=g;i=i+1;
    }
}
