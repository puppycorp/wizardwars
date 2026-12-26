// Display-only samples. A camera may draw the same knockdown more than
// once, or between two steps, without touching the live joint positions.
global rag_draw=0;
global rag_basis=0;
global rag_local=0;
fn sampled_rag(p) {return sampled_body(ragdoll(seat(p)));}
fn sampled_body(body) {return sample_pose(body,pose_phase);}
fn sampled_fall(p) {
    // Hold the fracture origin steady once a frozen body hits a surface.
    let c=reaction(p);
    if load64(c+KO_SPELL)==FROST && fall_break(c) {return sample_pose(fall_rig(p),1000);}
    return sampled_body(fall_rig(p));
}
fn sample_pose(body,phase) {
    if !rag_draw {rag_draw=alloc(game_ragdoll_pose_bytes());rag_basis=alloc(72);rag_local=alloc(96);}
    return game_ragdoll_sample(rag_draw,body,phase);
}
// The procedural clothing and cached outfit both use the same local
// frame. Recover its three rotations from the solved right/up/back axes.
fn fall_basis(origin,yaw,low,high) {
    game_ragdoll_frame(rag_basis,yaw,low,high);
    base_x=game_x(origin);base_y=game_y(origin);base_z=game_z(origin);ghost=0;
    let back=rag_basis+48;
    tilt_cos=render_root(dist2(game_x(back),game_z(back)));tilt_sin=game_y(back);
    if tilt_cos<1000 {
        yaw_cos=game_x(rag_basis);yaw_sin=game_z(rag_basis);
        roll_cos=1000000;roll_sin=0;
    }else {
        yaw_cos=game_z(back)*1000000/tilt_cos;yaw_sin= -game_x(back)*1000000/tilt_cos;
        roll_sin=game_y(rag_basis)*1000000/tilt_cos;roll_cos=game_y(rag_basis+24)*1000000/tilt_cos;
    }
}
fn fall_sleeves(p,r) {
    let s= -1;
    while s<=1 {
        let arm=game_ragdoll_elbow(r,s);
        let elbow=grip_local(rag_local,arm);
        let palm=grip_local(rag_local+24,arm+24);
        if sleeve(p,s,game_x(elbow),game_y(elbow),game_z(elbow),game_x(palm),game_y(palm),game_z(palm),0) {
            glove(s,game_x(palm),game_y(palm),game_z(palm));
        }
        s=s+2;
    }
}
fn fall_legs(r,yaw) {
    if !leg_paths {leg_paths=alloc(144);}
    let l=game_ragdoll_knee(r,-1);let h=game_ragdoll_knee(r,1);
    // Let the hem swing with the legs even when the chest is twisted.
    game_vector(rag_local,(game_x(l)+game_x(h))/2,(game_y(l)+game_y(h))/2,(game_z(l)+game_z(h))/2);
    fall_basis(r,yaw,rag_local,r);
    let s= -1;
    while s<=1 {
        let leg=leg_paths+(s+1)*36;
        game_vector(leg,95*s,0,0);
        let k=grip_local(leg+24,game_ragdoll_knee(r,s));let f=grip_local(leg+48,game_ragdoll_foot(r,s));
        rod(95*s,0,0,game_x(k),game_y(k),game_z(k),73,64,9,lining);
        rod(game_x(k),game_y(k),game_z(k),game_x(f),game_y(f),game_z(f),70,58,9,leather);
        s=s+2;
    }
    hip_shift=0;hip_drive=0;hem_sway=0;
    skirt(0,0,0);
    s= -1;
    while s<=1 {
        let k=game_ragdoll_knee(r,s);
        fall_basis(k+24,yaw,k+24,k);boot(0,-94,0);
        s=s+2;
    }
}
// Drape from the two shoulders toward the moving knees. The floor stops
// the fabric as the back lands, before the actor starts to rise again.
fn fall_cape(r,p) {
    let l=game_ragdoll_knee(r,-1);let h=game_ragdoll_knee(r,1);
    let hem=game_vector(rag_local,(game_x(l)+game_x(h))/2,(game_y(l)+game_y(h))/2,(game_z(l)+game_z(h))/2);
    grip_local(hem,hem);
    let j=0;
    while j<=8 {
        let t=j*125;let i=0;
        while i<=30 {
            let k=i-15;let wave=render__sin((i*56700+clock_fx*1370+t*39)%360000)/37000;
            let x=k*(241+t*134/1000)/15+game_x(hem)*t/1000;
            let y=blend_thousand(shoulder_y+51,game_y(hem)-147,t)-k*k/9;
            let z=209-k*k*132/225+(128+game_z(hem))*t/1000+wave;
            pin(i,j,x,y,z);
            let edge=pattern(i,j);
            store64(edge+8,as_max(game_y(edge),game_y(p)/2+4));
            i=i+1;
        }
        j=j+1;
    }
    sew(8,0,0,cloth);
}
fn fallen_wizard(p) {
    let rig=ragdoll(seat(p));
    let r=0;
    if fallen(p) {rig=fall_rig(p);r=sampled_fall(p);}else {r=sampled_body(rig);}
    let yaw=game_ragdoll_yaw(rig);
    let chest=game_ragdoll_chest(r);let record=outfit(seat(p));
    palette(p);fall_legs(r,yaw);
    fall_basis(r,yaw,r,chest);shoulder_y=497;
    fall_cape(r,game_ragdoll_character(rig));fall_sleeves(p,r);
    let palm=game_ragdoll_hand(r,1);
    game_vector(grips+seat(p)*24,game_x(palm)/2,game_y(palm)/2,game_z(palm)/2);
    let pivot=game_vector(rag_local,game_x(chest)/2,game_y(chest)/2,game_z(chest)/2);
    shoulder_matrix(record+32,pivot);
    fall_basis(chest,yaw,chest,game_ragdoll_head(r));
    shoulder_matrix(record+112,pivot);
    if fall_coating(p) {
        render_float(record+92,seat(p)+2,1);render_float(record+172,seat(p)+2,1);
    }
    return outfit_mesh(p,record);
}
