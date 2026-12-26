// Sample only. Repeated eyes, shadow passes and paused replay frames must
// never advance a fall, spend the match RNG, or enqueue another sound.
fn impact_phase(stamp) {return (impact_stamp()-stamp)*1000+pose_phase;}
fn contact_glints(s) {
    if !contact_marks {return 0;}
    let v=contact_mark(s);let at=load64(v);
    if !at {return 0;}
    // Wizard deaths have a moving trail instead of a stationary burst.
    let age=impact_phase(at);
    if at<0 || age>11400 {return 1;}
    let x=game_x(s+8);let y=game_y(s+8);let z=game_z(s+8);
    let dx=load64(v+8);let dz=load64(v+16);let size=as_max(1,render_root(dist2(dx,dz)));
    let power=as_clamp(52+load64(v+24)*2,64,126);
    let tint=load64(s+32)|0x03000000;
    let flash=(3700-age)*power/2160;
    if flash>0 {
        jewel(x,y,z,flash,flash*13/10,0x03fff0da);
        rod(x,y-flash*29/10,z,x,y+flash*29/10,z,9,9,5,tint);
    }
    let j=0;
    while j<12 {
        let h=fracture_hash(2873*j+at*97);
        let a=h%360000;let speed=38+(h/42)%65;
        let normal=(h/19)%105-37;
        let vx=(render__sin(a)*speed/1000000+dx*normal/size)*power/100;
        let vz=(render__cos(a)*speed/1000000+dz*normal/size)*power/100;
        let vy=((h/3)%163-41)*power/100;
        let lo=as_max(0,age-1300-h%2000);
        let r=(12000-age)*power/69000;
        let col=tint;if j%4==0 {col=0x03fff6cb;}
        rod(x+vx*lo/1000,y+vy*lo/1000-lo*lo/287000,z+vz*lo/1000,
            x+vx*age/1000,y+vy*age/1000-age*age/287000,z+vz*age/1000,1,r,4,col);
        j=j+1;
    }
    return 1;
}

// A direct Frost finisher bursts in place. Other frozen victims break
// against a hard surface, while a normal fall leaves time to see the pose.
fn fall_fade(p) {
    let c=reaction(p);
    if load64(c+KO_SPELL)==FROST {
        let stamp=fall_break(c);
        if stamp {return pose_weight(impact_phase(stamp),0,3);}
    }
    return pose_weight(impact_phase(load64(c+KO_BORN)),impact_duration-30,30);
}
fn fall_coating(p) {
    return fallen(p) && (load64(reaction(p)+KO_SPELL)==FROST || fall_fade(p)>0);
}
fn fall_tint(p) {
    let spell=load64(reaction(p)+KO_SPELL);
    if hot_shot(spell) {return 0x03ff761c;}
    if spell==FROST {return 0x0395edff;}
    if spell==ARC {return 0x0362dfff;}
    palette(p);return magic;
}
fn fall_uniform(p,data) {
    let fade=fall_fade(p);
    if load64(reaction(p)+KO_SPELL)!=FROST {
        let tint=fall_tint(p);
        render_float(data,(tint>>16)&255,255);render_float(data+4,(tint>>8)&255,255);
        render_float(data+8,tint&255,255);render_float(data+12,-fade,1000);
    }else {
        let r=sampled_fall(p);
        render_float(data,game_x(r),1000);render_float(data+4,game_y(r),1000);
        render_float(data+8,game_z(r),1000);
        // Keep the ice field centred on the joints during the fracture.
        // [-3,-2] is a frozen fade, [-1,0) an ordinary dissolve.
        render_float(data+12,-2000-fade,1000);
    }
}
fn fall_current(r,age) {
    // Bridge two moving joints with short, branching arcs. Keep the
    // endpoints on the body while the intervening links flicker.
    let j=0;
    while j<4 && age<32000 {
        let a=game_ragdoll_chest(r);let b=game_ragdoll_hand(r,1);
        if j==1 {b=game_ragdoll_hand(r,-1);}
        if j==2 {b=game_ragdoll_foot(r,1);a=r;}
        if j==3 {b=game_ragdoll_foot(r,-1);a=r;}
        let x=game_x(a);let y=game_y(a);let z=game_z(a);let k=1;
        let width=as_max(2,15-age/2300);
        while k<=6 {
            let hash=fracture_hash(911*j+k*431+(age/1900)*837);
            let u=blend_thousand(game_x(a),game_x(b),k*1000/6);
            let v=blend_thousand(game_y(a),game_y(b),k*1000/6)+137;
            let w=blend_thousand(game_z(a),game_z(b),k*1000/6);
            if k<6 {u=u+hash%285-142;v=v+(hash/599)%226;w=w+(hash/317)%239-119;}
            rod(x,y,z,u,v,w,width,width,4,0x0375cbff);
            if hash%5==1 {rod(u,v,w,u+hash%337-168,v+209,w-152,width,1,4,0x03d5faff);}
            x=u;y=v;z=w;k=k+1;
        }
        j=j+1;
    }
}
fn fall_shards(r,age) {
    let j=0;
    let chest=game_ragdoll_chest(r);
    if age<6200 {
        let radius=215+age*7/20;
        basis(game_x(chest),game_y(chest),game_z(chest),0,83500);
        halo(0,0,0,radius,radius,6+(6200-age)/125,0,0x039eeeff);
        basis(0,0,0,0,0);
    }
    while j<88 && age<24000 {
        let h=fracture_hash(j*593);
        let a=h%360000;let u=render__sin(a);let v=render__cos(a);
        let joint=game_ragdoll_joint(r,j%11);
        // Fast, fine splinters between the solid chunks, with a bright
        // leading edge and drag. The heavier pieces use the world solver.
        let d=age*(134+h%270)/(1000+age/12);
        let x=game_x(joint)+u*d/1000000;let z=game_z(joint)+v*d/1000000;
        let vy=h/239%311-105;
        let y=game_y(joint)+age*vy/1000-age*age/207000;
        let size=(24000-age)*(1+j%4)/2500;
        let color=0x0cc1edff;if j%3==0 {color=0x038feaff;}
        if size && y>=ground_y(x,z) {
            let length=size*(4+h/17%6);
            rod(x,y,z,x+u*length/1000000,y+vy*length/204,z+v*length/1000000,size,1,4,color);
        }
        j=j+1;
    }
}
fn fall_motes(r,c,tint,age) {
    let chest=game_ragdoll_chest(r);
    let j=0;
    while j<23 && age<37000 && load64(c+KO_SPELL)!=CAST_FLAME {
        let h=fracture_hash(5963*j);let t=age-h%15000;
        if t>0 && t<22000 {
            let rad=78+h/433%281+t/91;
            let behind=t*as_max(0,29000-age)/380000;
            let dx=load64(c+KO_DX);let dz=load64(c+KO_DZ);
            let x=game_x(chest)+render__sin(h%360000)*rad/1000000-dx*behind/1000;
            let z=game_z(chest)+render__cos(h%360000)*rad/1000000-dz*behind/1000;
            let y=game_y(chest)+h%335-127+t/39;
            let bright=tint;if j%4==0 {bright=0x03ffe7ac;}
            let sz=as_min(19,1+(22000-t)/805);
            rod(x,y,z,x+dx*sz/280,y-sz*3,z+dz*sz/280,sz,1,4,bright);
        }
        j=j+1;
    }
    let at=load64(c+KO_LAND);
    if load64(c+KO_SPELL)==FROST {at=fall_break(c);}
    if !at {return 0;}
    let land=impact_phase(at);j=0;
    while j<50 {
        let h=fracture_hash(19+j*3967);let t=land-h%28000;
        if j%2 && load64(c+KO_SPELL)!=FROST {t=age-70400-h%20100;}
        if t>0 && t<41000 {
            let phi=(h+t*3)%360000;
            let rad=50+h%432+t/119;
            let x=(game_x(r)+game_x(chest))/2+render__sin(phi)*rad/1000000;
            let z=(game_z(r)+game_z(chest))/2+render__cos(phi)*rad/1000000;
            let y=game_y(chest)+h%145+t*(14+h/241%39)/1000+t*t/4300000;
            let sz=as_min(18,as_min(t/360,(41000-t)/680));
            let glow=tint;if j%4==0 {glow=0x03ffdc89;}
            if sz>1 {jewel(x,y,z,sz,sz*2,glow);}
        }
        j=j+1;
    }
}
// Interpolate the actual path, including the turn at a wall. Extrapolating
// from the hit direction would send the trail through cover on the rebound.
fn fire_wake(c,age) {
    if age<3 || age>56 {return 0;}
    let i=0;
    while i<7 && age-i>=3 {
        let v=fire_path(c,age-i);let u=fire_path(c,age-i-1);
        let x=blend_thousand(game_x(u),game_x(v),pose_phase);
        let y=blend_thousand(game_y(u),game_y(v),pose_phase);
        let z=blend_thousand(game_z(u),game_z(v),pose_phase);
        let dx=game_x(v)-game_x(u);let dz=game_z(v)-game_z(u);
        let speed=as_min(490,render_root(dist2(dx,dz)));
        if speed>55 {
            let r=(8-i)*speed/13;
            if i%2==0 {fire_plume(x,y-93+i*28,z,r,r*3,57+i*16);}
            let j=0;
            while j<5 {
                let h=fracture_hash((age-i)*739+j*1759);
                let a=x+h%579-290;let b=y+h/397%600-228+i*30;let d=z+h/43%569-280;
                let color=0x03ff6b0d;if j%2 {color=0x03ffd17a;}
                rod(a,b,d,a-dx/3,b+28+h%126,d-dz/3,13-i,1,4,color);
                j=j+1;
            }
        }
        i=i+1;
    }
}
fn wall_sparks(c,age) {
    if age>=21000 {return 0;}
    let pt=c+KO_CONTACT;let n=c+KO_NORMAL;
    let nx=game_x(n);let nz=game_z(n);let force=as_min(500,load64(c+KO_FORCE));
    let norm=as_max(1,render_root(dist2(nx,nz)));
    if age<10700 && force>142 {
        let r=(10700-age)*force/7200;
        fire_plume(game_x(pt)+nx*2/3,game_y(pt)-r,game_z(pt)+nz*2/3,r,r*3,197);
    }
    let j=0;
    while j<44 {
        let h=fracture_hash(j*593+3);let a=h%360000;
        let speed=force*(188+h%387)/1000;
        let side=render__sin(a)*speed/1000000;let out=speed*(118+h/34%788)/1000;
        let dx=(nx*out+nz*side)/norm;let dz=(nz*out-nx*side)/norm;
        let dy=render__cos(a)*speed/1000000+33;
        let x=game_x(pt)+dx*age/1000;let y=game_y(pt)+dy*age/1000-age*age/210000;
        let z=game_z(pt)+dz*age/1000;let r=1+(21000-age)*(1+h%3)/2810;
        let color=0x03ffb12b;if j%3==0 {color=0x03fff0a3;}
        if j%4==0 {color=0x09625245;}
        if y>ground_y(x,z) {rod(x,y,z,x-dx,y-dy+age/100,z-dz,r,2,4,color);}
        j=j+1;
    }
}
fn fall_effects() {
    if !impacts {return 0;}
    basis(0,0,0,0,0);
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if fallen(p) && !(p==observed && hide_body) {
            let c=reaction(p);let spell=load64(c+KO_SPELL);
            let age=impact_phase(load64(c+KO_BORN));
            let r=sampled_fall(p);let chest=game_ragdoll_chest(r);
            let b=game_ragdoll_character(fall_rig(p));
            if game_grounded(b) && fall_fade(p)<800 {
                decal_at(game_x(r),game_y(b),game_z(r),728,0x04000000);
                decal_at(game_x(chest),game_y(b),game_z(chest),515,0x04000000);
            }
            if spell==CAST_FLAME {
                fire_wake(c,fall_age(p));
                if load64(c+KO_WALL) {wall_sparks(c,impact_phase(load64(c+KO_WALL)));}
            }
            if hot_shot(spell) && age<85000 {
                let burn=as_min(1000,(85000-age)/35);
                fire_plume(game_x(chest),game_y(chest)-150,game_z(chest),burn*47/100,burn*14/10,i*67);
                fire_plume(game_x(r),game_y(r)-110,game_z(r),burn*35/100,burn,i*41);
            }else if spell==ARC {fall_current(r,age);}
            else if spell==FROST && fall_break(c) {fall_shards(r,impact_phase(fall_break(c)));}
            fall_motes(r,c,fall_tint(p),age);
        }
        i=i+1;
    }
}
fn fall_dust(pt,age,wall,heavy) {
    if age>=31000 {return 0;}
    let j=0;let count=10;if heavy {count=17;}
    while j<count {
        let h=fracture_hash(2687*j+7);
        let a=h%360000;
        let rad=146+h%419+age*(h%69+27)/1000-age*age/2500000;
        if wall {rad=rad/2;}
        let x=game_x(pt)+render__cos(a)*rad/1000000;
        let z=game_z(pt)+render__sin(a)*rad/1000000;
        let y=game_y(pt)+65+age/124;
        if wall {y=y+render__cos(a*3)*rad/1000000;}
        let alpha=(147+h%85)*as_min(1000,age/2)*(31000-age)/31000000;
        let size=140+h/43%195+age/43;
        if heavy {size=size*5/4;}
        blast_billboard(x,y,z,size,size*52/100,0x33000000|(alpha<<16));
        j=j+1;
    }
}
fn fall_clouds() {
    if !impacts {return 0;}
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if fallen(p) && !(p==observed && hide_body) {
            let c=reaction(p);let spell=load64(c+KO_SPELL);
            let land=load64(c+KO_LAND);let wall=load64(c+KO_WALL);
            let heavy=spell==GRAVITY || spell==LEVITATE || spell==CAST_FLAME;
            if land {fall_dust(c+KO_FLOOR,impact_phase(land),0,heavy);}
            if wall {fall_dust(c+KO_CONTACT,impact_phase(wall),1,heavy);}
            if hot_shot(spell) || (spell==FROST && fall_break(c)) {
                let r=sampled_fall(p);
                let age=impact_phase(load64(c+KO_BORN));
                if spell==FROST {
                    let t=impact_phase(fall_break(c));
                    if t<26000 {
                        frost_puff(game_x(r),game_y(r),game_z(r),640+t/17,560+t/46,215-t/119,0);
                        let j=0;
                        while j<7 {
                            let angle=51428*j+12000;let rad=160+t*197/(1000+t/14);
                            frost_puff(game_x(r)+render__cos(angle)*rad/1000000,game_y(r)+(j%3-1)*rad/4,
                                game_z(r)+render__sin(angle)*rad/1000000,430+t/30,320+t/57,153-t/170,0);
                            j=j+1;
                        }
                    }
                }else if age<99000 {
                    blast_billboard(game_x(r),game_y(r)+420+age/87,game_z(r),620+age/195,
                        740+age/167,0x33000000|(as_min(148,(99000-age)/240)<<16));
                }
            }
        }
        i=i+1;
    }
}
fn fall_lights() {
    if !impacts {return 0;}
    let i=0;let limit=emitters+3;
    while i<max_fighters && emitters<limit {
        let p=actor(i);
        if fallen(p) {
            let c=reaction(p);let age=impact_phase(load64(c+KO_BORN));
            let strength=as_min(1000,age/3)*as_clamp(76000-age,0,24000)/24000;
            let spell=load64(c+KO_SPELL);
            if hot_shot(spell) {strength=strength*fire_flicker(i+1)/830;}
            if spell==ARC && age<30000 {strength=strength*(420+fracture_hash(age/2000)%1080)/1000;}
            let reach=1700;
            if spell==FROST && fall_break(c) {
                let ice_age=impact_phase(fall_break(c));
                strength=as_max(0,1270-ice_age/14)+as_max(0,1400-ice_age/4);
                reach=1700+as_max(0,2700-ice_age/3);
            }
            if spell==CAST_FLAME && load64(c+KO_WALL) {
                let flash=as_max(0,1050-impact_phase(load64(c+KO_WALL))/10);
                strength=strength+flash;reach=reach+flash*2;
            }
            if strength>0 {
                let tint=fall_tint(p);let v=game_ragdoll_chest(sampled_fall(p));
                emit_color(game_x(v),game_y(v)+320,game_z(v),reach,
                    ((tint>>16)&255)*strength/2400,((tint>>8)&255)*strength/2500,(tint&255)*strength/1900);
            }
        }
        i=i+1;
    }
}
