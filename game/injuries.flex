// A wizard can leave a head, two arms and fourteen ice chunks. Per-seat
// indices point to the latest reaction. The bodies live independently
// in the arena so a respawn does not snatch anything from another player.
global KO_SHATTER=448;
global KO_DIRECT=456;
global KO_PIECES=464;
global KO_FORCE=472;
global impact_piece_count=17;
fn impact_piece(c,part) {return severed_piece(load64(c+480+(part-1)*8));}
fn make_impact_piece(q,part,profile,x,y,z,radius,yaw,vx,vy,vz,spin,life) {
    let c=reaction(q);let s=allocate_loose(q,1);
    store64(c+480+(part-1)*8,(s-severed)/severed_bytes);
    store64(c+KO_PIECES,load64(c+KO_PIECES)|(1<<part));
    if loose_enabled && !round_wait && !result {
        if part>3 {life=life+260;}else {life=480;}
    }
    store64(s+S_PROFILE,profile);
    game_place(s,x,as_max(y-radius,ground_y(x,z)),z);
    store64(s+24,radius);store64(s+32,radius*2);store64(s+40,vy);
    store64(s+56,WIZARD);store64(s+64,part);
    store64(s+72,vx);store64(s+80,vz);store64(s+S_YAW,yaw);
    store64(s+S_SPIN,spin);store64(s+120,life);
    piece_previous(s);return s;
}
fn shattered_ice(p,c,r) {
    if load64(c+KO_SHATTER) {return 0;}
    store64(c+KO_SHATTER,impact_stamp());
    let chest=game_ragdoll_chest(r);
    let x=game_x(chest);let y=game_y(chest);let z=game_z(chest);
    let j=0;
    while j<impact_piece_count-3 {
        let v=game_ragdoll_joint(r,j%11);
        let h=fracture_hash(731*j+tick*37+seat(p)*709);
        let angle=(j*137508+h%25000)%360000;
        let speed=63+h%133;
        let vx=render__sin(angle)*speed/1000000+load64(c+KO_DX)/22;
        let vz=render__cos(angle)*speed/1000000+load64(c+KO_DZ)/22;
        let size=66+h/36%68;
        if j==0 || j==1 || j==2 {size=size+52;}
        let spin=5400+h%14300;if j%2 {spin= -spin;}
        make_impact_piece(p,j+4,h,game_x(v),game_y(v),game_z(v),size,angle,
            vx,39+(h/167)%148,vz,spin,68+h%33);
        j=j+1;
    }
    sfx_emit(SFX_SHARD,x,y,z,1280,890,6,seat(p));
    sfx_emit(SFX_ICE,x,y,z,965,620,5,seat(p));
    sfx_emit(SFX_BLAST,x,y,z,708,1130,4,seat(p));
    return 1;
}
fn step_wizard_pieces() {
    let i=severed_max;
    while i<loose_max {
        let s=severed_piece(i);let life=load64(s+120);
        if life && !load64(s+96) {
            life=life-1;
            if life<=0 || (!loose_enabled && load64(s+S_OWNER)!=actor_address(load64(s+S_SEAT))) {
                forget_loose(s);
            }else {
                store64(s+120,life);
                tumble_piece(s);
                if load64(s+64)<=3 && impact_stamp()-load64(s+S_BORN)<29 && life%3==0 {
                    blood_spray(game_x(s),game_y(s)+load64(s+32)/2,game_z(s),WIZARD,
                        load64(s+72),-16,load64(s+80),2);
                }
            }
        }
        i=i+1;
    }
}
fn wizard_sever(q,part,station,point,dx,dy,dz) {
    store64(q+SEVERED,load64(q+SEVERED)|(1<<(part-1))|(station<<profile_shift(part)));
    if !impacts {return 1;}
    let x=game_x(point);let y=game_y(point);let z=game_z(point);
    let speed=as_max(1,render_root(dist2(dx,dz)+dy*dy));
    let thrust=as_clamp(speed*47/100,52,159);
    let vx=dx*thrust/speed;let vy=74+dy*thrust/speed;let vz=dz*thrust/speed;
    let spin=as_clamp(speed*37,5100,17800);if vx<0 {spin= -spin;}
    if part==1 {
        make_impact_piece(q,part,station,x,y+132,z,195,load64(q+YAW),vx,vy+49,vz,spin,174);
    }else {
        // Preserve the actual bend at the cut. In wizard slots S_MARK stores
        // the three offsets from the loose piece's centre, in world axes.
        let r=hit_rig(q);let near=point;let hand=point;let i=0;
        while i<load64(r) {
            let bone=r+8+i*hit_link_bytes;
            if load64(bone+HIT_PART)==(part|HIT_DISTAL) {
                if station<1000 {near=bone;}
                hand=bone+24;
            }
            i=i+1;
        }
        let mx=(x+game_x(hand))/2;let my=(y+game_y(hand))/2;let mz=(z+game_z(hand))/2;
        let s=make_impact_piece(q,part,station,mx,my,mz,78,0,vx,vy,vz,spin,174);
        let v=s+S_MARK;
        game_vector(v,x-mx,y-my,z-mz);
        game_vector(v+24,game_x(near)-mx,game_y(near)-my,game_z(near)-mz);
        game_vector(v+48,game_x(hand)-mx,game_y(hand)-my,game_z(hand)-mz);
        bytes_copy(s+S_AXIS,v+48,24);
        let lift=piece_height(s,0,0);
        store64(s+32,lift*2);store64(s+8,as_max(ground_y(mx,mz),my-lift));piece_previous(s);
    }
    blood_spray(x,y,z,WIZARD,dx,dy,dz,35);
    blood_spray(x,y,z,WIZARD,dx/5,145,dz/5,11);
    sfx_emit(SFX_HIT,x,y,z,1100,655,5,seat(q));
    sfx_emit(SFX_AIR,x,y,z,588,1220,4,seat(q));
    return 1;
}
// The receiver still arbitrates armor, immunity and stale attackers. Twice
// the remaining health beats even full plate and a helmet on an accepted hit.
fn lethal_damage(q) {return 2*health(q)+1;}
fn finish_wizard_cut(p,q,track,amount,part) {
    let point=track+C_POINT;let motion=track+C_MOTION;
    let iced=frozen(q);let station=load64(track+C_STATION)&2047;
    let dx=game_x(motion);let dy=game_y(motion);let dz=game_z(motion);
    if part==1 {amount=lethal_damage(q);}
    if !hurt_from(q,p,amount,ability(p),dx,dy,dz) {return 0;}
    if iced && !living(q) {return 0;}
    wizard_sever(q,part,station,point,dx,dy,dz);
    if part==1 {notice(p,"Decapitated!");}
    else if station>1000 {notice(p,"Forearm severed!");}
    else {notice(p,"Arm severed!");}
    return 0;
}
