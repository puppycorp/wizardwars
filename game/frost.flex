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
    rod(x,y,z,u,v,w,2,114,6,0x0c87e7ff);
    rod(u,v,w,x-dx*length/1000,y-dy*length/1000,z-dz*length/1000,113,2,6,0x0348cfff);
    jewel(u,v,w,124,125,0x03dcffff);
    let i=1;
    while i*250<length {
        let a=(clock_fx*7400+i*137500)%360000;
        let r=116+i*13;let size=35-i*2;
        let sx=x-dx*i/4+render__sin(a)*r/1000000;
        let sy=y-dy*i/4+render__cos(a)*r/1000000;
        let sz=z-dz*i/4+render__cos(2*a)*r/1000000;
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
