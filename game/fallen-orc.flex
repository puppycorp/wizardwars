// Populate the same 3x4 joint palette as the baked walk and attack clips.
// orkki.glb bind coordinates are expressed here in thousandths of a model
// unit. Both passes skin the original mesh, including its attached armour.
global fall_matrices=0;
global fall_vectors=0;
fn fall_dot(a,b) {return (game_x(a)*game_x(b)+game_y(a)*game_y(b)+game_z(a)*game_z(b))/1000000;}
fn fall_transform(out,m,x,y,z,scale) {
    let i=0;
    while i<24 {
        store64(out+i,(x*load64(m+i)+y*load64(m+24+i)+z*load64(m+48+i))*scale/1000000000);
        i=i+8;
    }
    return out;
}
// Align one bind-space link to a physical bone. Two reflections give
// the shortest rotation while preserving the original limb's twist.
fn fall_align(a,b,x,y,z) {
    let src=fall_transform(fall_vectors,rag_basis,x,y,z,1000000);
    let dst=game_vector(fall_vectors+24,(game_x(b)-game_x(a))*1000,(game_y(b)-game_y(a))*1000,
        (game_z(b)-game_z(a))*1000);
    let half=fall_vectors+48;
    render_normalize(src);render_normalize(dst);
    game_vector(half,game_x(src)+game_x(dst),game_y(src)+game_y(dst),game_z(src)+game_z(dst));
    if !render_normalize(half) {return rag_basis;}
    let i=0;
    while i<72 {
        let v=rag_basis+i;let rotated=fall_matrices+i;
        game_ragdoll_offset(rotated,v,half,-2*fall_dot(half,v));
        game_ragdoll_offset(rotated,rotated,dst,2*fall_dot(src,v));
        i=i+24;
    }
    return fall_matrices;
}
fn fall_joint(out,count,m,scale,x,y,z,origin) {
    let shift=fall_transform(fall_vectors+72,m,x,y,z,scale);
    let i=0;
    while i<3 {
        let row=out+i*16;let a=i*8;
        render_float(row,load64(m+a)*scale,1000000000);
        render_float(row+4,load64(m+a+24)*scale,1000000000);
        render_float(row+8,load64(m+a+48)*scale,1000000000);
        render_float(row+12,load64(origin+a)-load64(rag_draw+a)-load64(shift+a),1000);
        i=i+1;
    }
    i=1;
    while i<count {bytes_copy(out+i*48,out,48);i=i+1;}
}
fn orc_palette(p,r,out) {
    return orc_body_palette(rag_scale(p),game_ragdoll_yaw(ragdoll(seat(p))),r,out);
}
fn orc_body_palette(size,yaw,r,out) {
    if !fall_matrices {fall_matrices=alloc(72);fall_vectors=alloc(120);}
    let scale=641*size/1166;
    game_ragdoll_frame(rag_basis,yaw,r,game_ragdoll_chest(r));
    fall_joint(out,32,rag_basis,scale,31,662,23,r);
    let s= -1;
    while s<=1 {
        let arm=game_ragdoll_elbow(r,s);let leg=game_ragdoll_knee(r,s);
        let upper=9;let thigh=20;
        if s<0 {upper=13;thigh=25;}
        let root=fall_vectors+96;
        fall_transform(root,rag_basis,s*389,970,85,scale);
        game_vector(root,game_x(r)+game_x(root),game_y(r)+game_y(root),game_z(r)+game_z(root));
        let m=fall_align(root,arm,535*s,10,144);
        fall_joint(out+upper*48,1,m,scale,31+s*389,1632,108,root);
        m=fall_align(arm,arm+24,s*1150,-103,-114);
        fall_joint(out+(upper+1)*48,2,m,scale,31+s*924,1642,252,arm);
        game_ragdoll_offset(root,r,rag_basis,s*263*scale/1000);
        m=fall_align(root,leg,s*122,-551,13);
        fall_joint(out+thigh*48,1,m,scale,31+s*263,662,23,root);
        m=fall_align(leg,leg+24,-s*72,-1010,-26);
        fall_joint(out+(thigh+1)*48,4,m,scale,31+s*385,111,36,leg);
        s=s+2;
    }
    let neck=fall_vectors+96;
    game_ragdoll_offset(neck,r,rag_basis+24,1086*scale/1000);
    game_ragdoll_frame(rag_basis,yaw,game_ragdoll_chest(r),game_ragdoll_head(r));
    fall_joint(out+4*48,4,rag_basis,scale,31,1748,23,neck);
}

// Express the last animation palette in the world-oriented physics frame.
// Both the shadow and colour pass use the same sub-tick transition.
fn blend_corpse(c,r,t) {
    let src=orc+24+load64(c+48)*joint_bytes;let dst=pose+80;
    let yaw=load64(c+24);let sn=render__sin(yaw);let cs=render__cos(yaw);
    let i=0;
    while i<joint_bytes {
        let j=0;
        while j<16 {
            let x=render_load_f32(src+i+j,100000);
            let y=render_load_f32(src+i+j+16,100000);
            let z=render_load_f32(src+i+j+32,100000);
            if load64(c+32)==ZOMBIE {x=x*76/100;y=y*83/100;z=z*76/100;}
            let dx=(x*cs-z*sn)/1000000;let dz=(x*sn+z*cs)/1000000;
            if j==12 {
                dx=dx+(game_x(c)-game_x(r))*100;
                y=y+(game_y(c)-game_y(r))*100;
                dz=dz+(game_z(c)-game_z(r))*100;
            }
            let d=dst+i+j;
            render_float(d,blend_thousand(dx,render_load_f32(d,100000),t),100000);
            render_float(d+16,blend_thousand(y,render_load_f32(d+16,100000),t),100000);
            render_float(d+32,blend_thousand(dz,render_load_f32(d+32,100000),t),100000);
            j=j+4;
        }
        i=i+48;
    }
}
