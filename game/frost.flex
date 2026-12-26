// Eight 101 x 101 layers for surface state and local impact positions.
// The GPU never advances a simulation clock or supplies gameplay state.
global rime_field=0;
global rime_bytes=0;
global rime_args=0;
global rime_size=652864;
global rime_ready=0;
global rime_revision= -1;
global frost_palms=0;
global frost_shift=0;

// Projectiles use the crosshair ray for collision. Blend the start of
// their wake from the visible palm onto that ray over the first metres.
fn frost_palm(p,x,y,z) {
    if !frost_palms {frost_palms=alloc(max_fighters*32);frost_shift=alloc(24);}
    let m=frost_palms+seat(p)*32;
    let v=point(0,x,y,z);
    game_vector(m,game_x(v)*2,game_y(v)*2,game_z(v)*2);store64(m+24,tick);
}
fn palm_shift(b,life) {
    if !frost_palms || load64(b+BOUNCES) {return 0;}
    let p=bolt_owner(b);
    if !p || ability(p)!=FROST {return 0;}
    let m=frost_palms+seat(p)*32;
    if load64(m+24)!=tick {return 0;}
    let n=(life-load64(b))*1000-410;
    let x=game_x(m)-game_x(b+8)+load64(b+32)*n/1000;
    let y=game_y(m)-game_y(b+8)+load64(b+40)*n/1000;
    let z=game_z(m)-game_z(b+8)+load64(b+48)*n/1000;
    if dist2(x,z)+y*y>1500000 {return 0;}
    return game_vector(frost_shift,x,y,z);
}

// The point of the crystal follows the shot. Grow its wake out of the
// launch position so it never stretches back through a first-person view.
fn frost_bolt(b) {
    let dx=load64(b+32);let dy=load64(b+40);let dz=load64(b+48);
    let age=(frost_life-load64(b)-1)*1000+pose_phase;
    let lag=1000-pose_phase;
    let x=load64(b+8)-dx*lag/1000;let y=load64(b+16)-dy*lag/1000;let z=load64(b+24)-dz*lag/1000;
    let length=as_min(3800,as_max(0,age-280));
    let neck=as_min(length,550);
    let u=x-dx*neck/1000;let v=y-dy*neck/1000;let w=z-dz*neck/1000;
    if ice_physics {
        rod(x,y,z,u,v,w,2,94,6,0x33b8eeff);
        let body=as_min(length,1160);
        rod(u,v,w,x-dx*body/1000,y-dy*body/1000,z-dz*body/1000,94,1,6,0x0cbceeff);
        jewel(u,v,w,76,80,0x03dcffff);
    }else {
        rod(x,y,z,u,v,w,2,114,6,0x0c87e7ff);
        rod(u,v,w,x-dx*length/1000,y-dy*length/1000,z-dz*length/1000,113,2,6,0x0348cfff);
        jewel(u,v,w,124,125,0x03dcffff);
    }
    let i=1;
    while i*250<length {
        let a=(clock_fx*7400+i*137500)%360000;
        let r=116+i*13;let size=35-i*2;
        let sx=x-dx*i/4+render__sin(a)*r/1000000;
        let sy=y-dy*i/4+render__cos(a)*r/1000000;
        let sz=z-dz*i/4+render__cos(2*a)*r/1000000;
        if ice_physics {size=size*3/5;}
        rod(sx,sy,sz,sx-dx/3,sy-dy/3,sz-dz/3,size,1,4,0x03bafaff);
        i=i+1;
    }
}

// Opaque crystals at the feet anchor the translucent casing to the body.
fn frost_crystals(p) {
    if p==observed && hide_body {return 0;}
    basis(game_x(p),game_y(p),game_z(p),0,0);
    let r=load64(p+24)+210;let h=load64(p+32);
    let grow=as_min(10,frost_duration()-frozen(p)+1);
    let i=0;
    while i<11 {
        let a=i*32727+7300;let dx=render__cos(a);let dz=render__sin(a);
        let tip=r+115+(i*73)%170;
        let y=h*(16+(i*17)%32)*grow/1000;
        let x=dx*tip/1000000;let z=dz*tip/1000000;
        rod(dx*r/1000000,8,dz*r/1000000,x,y,z,121,3,5,0x0c87e7ff);
        jewel(x,y,z,13,38,0x03b6faff);
        i=i+1;
    }
}

// The ribbon pass draws against completed character depth. Barycentric
// coordinates expose the edges of each facet without extra outline meshes.
fn frost_shell(p) {
    if p==observed && hide_body {return 0;}
    basis(game_x(p),game_y(p),game_z(p),17000,0);
    let start=game_count(scene);
    let r=load64(p+24)+320;
    let h=(load64(p+32)+280)*as_min(10,frost_duration()-frozen(p)+3)/10;
    loft(0,8,0,r,r,-46,h*3/5,38,r+82,r+48,8,0xbb000000);
    loft(-46,h*3/5,38,r+82,r+48,34,h*9/10,0,r-78,r-130,8,0xbb000000);
    loft(34,h*9/10,0,r-78,r-130,94,h+95,-112,0,0,8,0xbb000000);
    let v=game_vertices(scene)+start*16;
    let end=game_vertices(scene)+game_count(scene)*16;
    while v<end {
        let shade=as_clamp(122+(signed_short(v+8)*2-signed_short(v+6)+signed_short(v+10))/800,0,255);
        store8(v+12,shade);store8(v+28,shade);store8(v+44,shade);
        store8(v+29,255);store8(v+46,255);
        v=v+48;
    }
}

fn frost_shards(s,age) {
    let i=0;
    while i<22 {
        let a=i*137500;let dx=render__cos(a);let dz=render__sin(a);
        let radius=405+age*(33+(i*29)%65);
        let x=load64(s+8)+dx*radius/1000000;let z=load64(s+24)+dz*radius/1000000;
        let y=load64(s+16)+(i*343)%1260-620+age*((i*23)%124-15)-age*age*5;
        let r=(20-age)*(3+i%3);
        let color=0x0c87e7ff;if i%3==0 {color=0x0396edff;}
        rod(x,y,z,x+dx*r/500000,y+render__sin(a+age*16000)*r/310000,z+dz*r/500000,r,2,4,color);
        i=i+1;
    }
}

// Preserve the orientation, stride and casting pose on the impact tick.
// Looking around while frozen changes the camera only. As in network_view,
// restore every temporary field before returning to the simulation.
fn frost_yaw(p) {
    if ice_physics && frozen(p) && load64(p+ICE_POSE) {return load64(p+ICE_YAW);}
    return load64(p+YAW);
}
fn frost_wizard(p) {
    if !ice_physics || !frozen(p) || !load64(p+ICE_POSE) {return wizard(p);}
    let yaw=load64(p+YAW);let pitch=load64(p+PITCH);let cast_time=load64(p+CAST);let held=load64(p+HELD);
    let time=clock_fx;
    store64(p+YAW,load64(p+ICE_YAW));store64(p+PITCH,load64(p+ICE_PITCH));
    store64(p+CAST,load64(p+ICE_CAST));store64(p+HELD,load64(p+ICE_HELD));
    clock_fx=load64(p+ICE_POSE);wizard(p);clock_fx=time;
    store64(p+YAW,yaw);store64(p+PITCH,pitch);store64(p+CAST,cast_time);store64(p+HELD,held);
}
fn frost_vertices(p,first) {
    let v=game_vertices(scene)+first*16;let end=game_vertices(scene)+game_count(scene)*16;
    let tag=52+seat(p);
    while v<end {if load8(v+15)!=51 {store8(v+15,tag);}v=v+16;}
}
fn frost_uniform(p,data) {
    let spot=p+COLD_SPOT;let yaw=frost_yaw(p);let co=render__cos(yaw);let sn=render__sin(yaw);
    let x=game_x(p)+(game_x(spot)*co-game_z(spot)*sn)/1000000;
    let z=game_z(p)+(game_z(spot)*co+game_x(spot)*sn)/1000000;
    let cold=coat_progress(p);
    // Let the last deposit bloom over the skin and start breaking up
    // just before release. The actual thaw stays on the confirmed tick.
    if frozen(p) && frozen(p)<15 {cold=cold-(15-frozen(p))*14;}
    render_float(data,x,1000);render_float(data+4,game_y(p)+game_y(spot),1000);
    render_float(data+8,z,1000);render_float(data+12,cold,1000);
}
// Expand the contact into the neighbouring texels as well. This keeps
// the frost edge continuous across seams without a 3D lookup per pixel.
// The simulation only needs the original struck sites.
fn stamp_rime(key,q,tag) {
    let c=grid+32+(key%floor_sites)*8;
    let x=contact_x(c,tag);let z=contact_z(c,tag);let y=contact_y(c,tag);
    let cold=thermal_cold(q)*255/1000;let wet=thermal_water(q)*255/1000;
    // Reserve blue for the actual liquid phase at this site. Linear
    // sampling across the pool draws the transition into frozen water.
    if key<floor_sites && pool_cell(c) {
        store8(rime_bytes+4*((key/101)*202+key%101)+2,cold);
    }
    let dy= -1;let top=1;
    if key>=floor_sites {dy=0;top=0;}
    while dy<=top {
        let dz= -1;
        while dz<=1 {
            let dx= -1;
            while dx<=1 {
                let i=key+dx+dz*101+dy*10201;
                let col=key%101+dx;let row=(key/101)%101+dz;
                if col>=0 && col<101 && row>=0 && row<101 &&
                    (key>=floor_sites || (i>=0 && i<floor_sites)) {
                    let u=rime_bytes+4*((i/101)*202+i%101);
                    let lx=x-cx(c)-dx*1000;let lz=z-cz(c)-dz*1000;let ly=y-cy(c)-dy*1000;
                    let d=dist2(lx,lz);
                    if key<floor_sites {d=d+(ly-500)*(ly-500);}
                    let rank=as_clamp(125+(cold+wet)/2-d/18000,1,255);
                    if rank>load8(u+3) {
                        store8(u,cold);store8(u+1,wet);store8(u+3,rank);
                        store8(u+404,(lx+1536)/12);store8(u+405,as_clamp((ly+2048)/32,0,255));store8(u+406,(lz+1536)/12);
                    }
                }
                dx=dx+1;
            }
            dz=dz+1;
        }
        dy=dy+1;
    }
}
fn frost_frame() {
    bytes_fill(frame+544,0,frame_bytes-544);
    rime_ready=0;
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if ice_physics && living(p) && chill(p) {frost_uniform(p,frame+560+i*16);}
        else if fall_coating(p) {fall_uniform(p,frame+560+i*16);}
        i=i+1;
    }
    if !ice_physics {return 1;}
    let count=thermal_count(surfaces);
    if !count {return 1;}
    if !rime_bytes {rime_bytes=alloc(rime_size);rime_args=alloc(128);}
    if !rime_field {rime_field=require(render_field(device,202,808),"Frost map");rime_revision= -1;}
    render_float(frame+544,1,1);
    rime_ready=1;
    if rime_revision==surface_revision {return 1;}
    bytes_fill(rime_bytes,0,rime_size);
    i=0;
    while i<count {
        let key=thermal_key(surfaces,i);
        stamp_rime(key,thermal_read(surfaces,key),thermal_tag(surfaces,key));
        i=i+1;
    }
    require(render_field_upload(rime_field,202,808,rime_bytes,rime_size,rime_args),"Ice surface upload");
    rime_revision=surface_revision;
}
fn frost_map() {
    if rime_ready {return render_target_texture(rime_field);}
    return slate_map;
}

// Grow needles from the points used by the pose solver. Keep them small
// at the boot seams and let the longest crystals catch the shoulder line.
fn rime_needles(p,x,y,z,side,boot) {
    let level=coat_progress(p);
    if level<490 {return 0;}
    let extent=as_min(510,level-490);
    if frozen(p) {extent=extent*as_min(16,frozen(p))/16;}
    let i=0;
    while i<8 {
        let hash=fracture_hash(seat(p)*115+i*991+boot*131+side*13117);
        let turn=hash%360000;let co=render__cos(turn);let sn=render__sin(turn);
        let length=(74+hash%163)*extent/510;
        let width=(19+hash%34)*extent/510;
        let u=x+co/16500;let v=y;let w=z+sn/11200;
        let dx=side*length/3+co*length/2500000;
        if boot {
            dx=co*length/2250000;v=y+hash%52;
        }else {
            length=length*2/3;width=width*3/4;
        }
        if width>4 {rod(u,v,w,u+dx,v+length,w+sn*length/2500000,width,1,5,0x33c6e8f4);}
        i=i+1;
    }
}
// The spray is a train of swept, parryable short-range projectiles.
// Trail length never extends back through the caster or a deflection.
fn freezing_spray(b,index) {
    let age=(jet_life-load64(b)-1)*1000+pose_phase;
    let lag=1000-pose_phase;
    let dx=load64(b+32);let dy=load64(b+40);let dz=load64(b+48);
    let x=game_x(b+8)-dx*lag/1000;let y=game_y(b+8)-dy*lag/1000;let z=game_z(b+8)-dz*lag/1000;
    let tail=as_min(as_max(0,age-470),4400);
    let palm=palm_shift(b,jet_life);
    if load64(b+BOUNCES) {tail=as_min(tail,1200);}
    let i=0;
    while i<16 {
        let hash=fracture_hash(index*237+i*211);
        let t=tail*((hash%1111+clock_fx*37)%1111)/1111;
        let a=(i*137500+clock_fx*7700)%360000;
        let r=(hash%90+as_min(150,age/97))*as_min(1000,age-t)/1000;
        let u=x-dx*t/1000+render__cos(a)*r/1000000;
        let v=y-dy*t/1000+render__sin(a)*r/1000000;
        let w=z-dz*t/1000+render__cos(3*a)*r/1000000;
        if palm {
            let falloff=1000-ease_ticks(age-t-410,2850);
            u=u+game_x(palm)*falloff/1000;v=v+game_y(palm)*falloff/1000;w=w+game_z(palm)*falloff/1000;
        }
        let len=as_min(430,tail-t);
        let color=0x0ccbf6ff;if i%4==0 {color=0x0391dfff;}
        if len>25 {rod(u,v,w,u-dx*len/1000,v-dy*len/1000,w-dz*len/1000,5+hash%15,1,3,color);}
        i=i+1;
    }
}
fn frost_splinters(s,age,event) {
    let i=0;let n=18;if event==frost_impact {n=10;}
    while i<n {
        let hash=fracture_hash(i*431+game_x(s+8)*37);
        let a=hash%360000;let sn=render__sin(a);let co=render__cos(a);
        let r=age*(11+(hash/91)%46);let dy=age*(hash%95-22)-age*age*4;
        let size=(17-age)*(2+i%2);
        if event==frost_shed {
            r=267+r/3;dy=dy/3+(hash/97)%1490-780;size=size*4/5;
        }
        let x=game_x(s+8)+r*co/1000000;let y=game_y(s+8)+dy;let z=game_z(s+8)+r*sn/1000000;
        if y>=ground_y(x,z) {
            rod(x,y,z,x+size*co/300000,y+render__cos(a+age*25000)*size/300000,z+size*sn/300000,size/2,1,4,0x0cc4faff);
        }
        i=i+1;
    }
}
fn frost_puff(x,y,z,r,h,alpha,hot) {
    if alpha<=0 {return 0;}
    let d=dist2(x-camera_x,z-camera_z)+(y-camera_y)*(y-camera_y);
    if d<r*r {return 0;}
    if d<3300000 {alpha=alpha*(d-r*r)/3300000;}
    let tint=0xca000000;if hot {tint=0xcb000000;}
    blast_billboard(x,y,z,r,h,tint|(as_min(alpha,255)<<16));
}
fn frost_wake(x,y,z,direction,len,fade,palm,age) {
    let j=0;
    while j<len {
        let u=x-load64(direction)*j/1000;
        let v=y-load64(direction+8)*j/1000;
        let w=z-load64(direction+16)*j/1000;
        if palm {
            let falloff=1000-ease_ticks(age-j-410,2850);
            u=u+game_x(palm)*falloff/1000;v=v+game_y(palm)*falloff/1000;w=w+game_z(palm)*falloff/1000;
        }
        let r=205+j/30+(240-fade)/3;
        let alpha=fade*as_min(1250,len-j)/1250;
        frost_puff(u,v,w,r,r,alpha*4/5,0);
        j=j+345;
    }
}
fn frost_clouds() {
    let i=0;
    while i<32 {
        let s=spark(i);let life=spark_life(s);
        if life {
            let event=load64(s+32);let age=17-life;
            if event==frost_impact || event==frost_steam || event==frost_shed {
                let x=game_x(s+8);let y=game_y(s+8);let z=game_z(s+8);
                let hot=event==frost_steam;
                if event==frost_impact && age<=6 {
                    frost_wake(x,y,z,s+40,load64(s+64),(7-age)*36,0,0);
                }
                let scale=360+age*32;
                if hot {scale=scale*3/2;}
                let wind=0;
                if air_live {wind=air_flow(room_point(x,y,z));}
                let j=0;
                while j<3 {
                    let a=j*123000+i*34000;
                    let u=x+render__cos(a)*scale/1900000+gas_u(wind)*age/27;
                    let w=z+render__sin(a)*scale/1900000+gas_w(wind)*age/27;
                    let v=y+age*(15+j*11+hot*24);
                    frost_puff(u,v,w,scale,scale*(6+j)/8,(17-age)*9,hot);
                    j=j+1;
                }
            }
        }
        i=i+1;
    }
    i=0;
    while i<shot_max {
        let b=bolt(i);
        if load64(b) && (load64(b+KIND)==FROST_JET || load64(b+KIND)==FROST) {
            let life=jet_life;if load64(b+KIND)==FROST {life=frost_life;}
            let age=(life-load64(b)-1)*1000+pose_phase;
            let lag=1000-pose_phase;
            let len=as_min(4700,age-410);
            if load64(b+BOUNCES) {len=as_min(len,980);}
            frost_wake(game_x(b+8)-load64(b+32)*lag/1000,game_y(b+8)-load64(b+40)*lag/1000,
                game_z(b+8)-load64(b+48)*lag/1000,b+32,len,203,palm_shift(b,life),age);
        }
        i=i+1;
    }
    i=0;
    while i<max_fighters {
        let p=actor(i);
        if living(p) && chill(p)>300 && showing(p) {
            let j=0;
            while j<6 {
                let a=clock_fx*1600+j*97000;
                let t=(clock_fx+j*23)%74;
                let r=215+t*6;let alpha=chill(p)*as_min(t,74-t)/402;
                frost_puff(game_x(p)+render__cos(a)*r/1000000,game_y(p)+t*5+65,
                    game_z(p)+render__sin(a)*r/1000000,316+t*4,139+t*3,alpha,0);j=j+1;
            }
        }
        i=i+1;
    }
}
