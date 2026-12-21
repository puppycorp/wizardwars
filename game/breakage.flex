// Expose diagonal facets on a broken edge. Local +Z points into a higher
// tile. Keep all loose faces against the step the controller walks on.
fn broken_lip(i,j,heading) {
    let high=load8(terrain+j);let low=load8(terrain+i);
    if low<=high {return 0;}
    let fall=(low-high)*ledge;
    let h=fracture_hash(i*1187+j*397+seed);
    basis(cell_x(i),-high*ledge,cell_z(i),heading,0);
    let mid=h%349-174;let peak=18+h/349%119;
    let toe=116+h/739%290;let end=448-h/47%113;
    let dark=0x31443335;let cut=0x31625148;
    if high {cut=0x314a3540;dark=0x3135252c;}
    // An angled shelf of flagstone, a pale sheared face, then the
    // dark underside disappearing into the loose rock on the next step.
    plane(-457,2,519,mid,peak,441,end,2,518,mid+78,3,762,cut);
    plane(-457,2,519,-331,-fall,337,mid-35,-fall,toe,mid,peak,441,dark);
    plane(mid,peak,441,mid-35,-fall,toe,409,-fall,410,end,2,518,cut);
    if !high {
        let turn=mid+244-h/103%511;
        plane(mid-40,9,640,mid+30,9,640,turn+22,9,960,turn-26,9,960,0x31201619);
        plane(turn-26,9,960,turn+22,9,960,mid+62,9,1470,mid+54,9,1470,0x31201619);
        if h%3 {plane(turn,9,960,turn+31,9,966,388,9,1091,388,9,1091,0x31201619);}
    }
    return 1;
}
fn draw_fractures() {
    if !crater_cells || rules==DUNGEON {return 0;}
    let i=102;let count=0;
    // Leave room for a full party and every building even on a completely
    // excavated sandbox map. Collision always uses every tile.
    while i<10099 && count<1600 {
        if load8(terrain+i) && i%101 && i%101!=100 {
            count=count+broken_lip(i,i+101,0)+broken_lip(i,i-101,180000);
            count=count+broken_lip(i,i-1,90000)+broken_lip(i,i+1,-90000);
        }
        i=i+1;
    }
}
// The visible size, spin, airborne trajectory and settlement are taken
// from the live body, including a stone caught in a gravity beam.
fn draw_shard(p,i) {
    let life=load64(p+64);let age=fragment_life-life;
    let r=as_min(load64(p+24),life*9);let k=load64(p+56);
    let h=fracture_hash(i*6451+91);
    let spin=age*(4890+h%6261);
    let flying=load64(p+40) || !game_grounded(p) || load64(p+96);
    if !flying {spin=h%28000-14000;}
    basis(game_x(p),game_y(p)+r,game_z(p),h%360000+spin/2,spin);
    roll_sin=render__sin(spin/3);roll_cos=render__cos(spin/3);
    if k==WOOD || k==PIER || k==BRIDGE || k==DECK {
        // A sawn end and two long splinters on the torn end.
        let w=r*3/5;
        loft(0,-r,0,0,0,0,-r+18,0,w,w,4,0x0aba8752);
        loft(0,-r+18,0,w,w,0,r/2,0,w,w,4,0x0a8c542d);
        loft(0,r/2,0,w,w,w,r*7/4,0,0,0,4,0x0ab88451);
        loft(-w/2,r/3,0,w/2,w/2,-w,r,0,0,0,4,0x0ad59f63);
    }else {
        let face=0x318e7361;let cut=0x31524448;let edge=0x31a6947c;
        if k==BRICK {face=0x31cdaa82;edge=0x31f4d5a9;cut=0x31805d43;}
        if k==ICE {face=0x0ca6f5ff;edge=0x0ce4f8ff;cut=0x0c79bade;}
        let sides=4+h%3;let width=r*(70+h/31%40)/100;
        loft(r/4,-r,0,0,0,0,-r/3,0,r,width,sides,cut);
        loft(0,-r/3,0,r,width,-r/4,r/2,r/6,r*3/4,width*2/3,sides,face);
        loft(-r/4,r/2,r/6,r*3/4,width*2/3,r/3,r,0,0,0,sides,edge);
    }
    if flying && age<32 {
        // Loose grit streaks out behind each large piece.
        basis(game_x(p),game_y(p)+r,game_z(p),0,0);
        let x= -load64(p+72);let y= -load64(p+40);let z= -load64(p+80);
        let s=r*(32-age)/114;
        jewel(x*2+72,y*2-74,z*2-83,s,s*2,0x31695749);
        jewel(x*3-95,y*3+84,z*3+39,s,s,0x319c8670);
    }
}
fn draw_debris() {
    let i=0;
    while i<128 {
        let p=chunk(i);
        if load64(p+64) {draw_shard(p,i);}
        i=i+1;
    }
}

// Fresh splits remain on the part that was actually hit, including a
// battered support still carrying the upper storeys of a building.
fn draw_splits(c,face) {
    let damage=100-load8(c+1);let side=0;
    while side<4 {
        let a=side*90000;
        let x=cx(c)/1000-render__sin(a)/1000000;
        let z=cz(c)/1000+render__cos(a)/1000000;
        if !load8(site(x,cy(c)/1000,z)) {
            let hash=fracture_hash(index_of(c)*339+side);
            let u=hash%483-241;let sign=1;
            if hash%2 {sign= -1;}
            let end=u+sign*114;
            let w=6+damage/5;let dark=0x31191112;
            basis(cx(c),cy(c),cz(c),a,0);
            plane(u,802,face,end+w,583,face,end-w,583,face,u,802,face,dark);
            plane(end-w,583,face,end+w,583,face,u+w,493,face,u-w,493,face,dark);
            plane(u-w,493,face,u+w,493,face,end,380-damage*2,face,end,380-damage*2,face,dark);
            if damage>40 {
                plane(u-w,499,face,u+w,484,face,u-sign*157,403,face,u-sign*146,419,face,dark);
                plane(u-sign*157,403,face,u-sign*146,419,face,-sign*389,251,face,-sign*389,251,face,dark);
            }
        }
        side=side+1;
    }
}
// A brief bloom of dust at each piece's departure point uses the
// existing depth-tested transparent batch, leaving the view origin clean.
fn dust_clouds() {
    let i=0;
    let sn=render__sin(load64(observed+YAW));let cs=render__cos(load64(observed+YAW));
    while i<128 {
        let v=dust_origin+i*32;
        let age=clock_fx-load64(v+24);let p=chunk(i);
        if load64(p+64) && age>=0 && age<65 {
            let h=fracture_hash(i*667);
            let x=game_x(v)+age*(h%41-11);let z=game_z(v)+age*(h/43%31-15);
            let y=game_y(v)+age*(12+h%25);
            let r=load64(p+24)*2+age*(17+h%15);
            let a=cs*r/1000000;let b=sn*r/1000000;
            let alpha=as_min(178,load64(p+24))*(65-age)/65;
            if dist2(x-camera_x,z-camera_z)>2400*2400 {
                let base=game_count(scene);
                game_quad(scene,(x-a)/2,(y-r)/2,(z-b)/2,(x-a)/2,(y+r)/2,(z-b)/2,
                    (x+a)/2,(y+r)/2,(z+b)/2,(x+a)/2,(y-r)/2,(z+b)/2,0x33000000|(alpha<<16));
                encode_uv(base);
            }
        }
        i=i+1;
    }
}
