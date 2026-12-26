// Both halves use the same cut station. The short taper at the exposed end
// is perpendicular to the actual bone, even during a tumble or a VR swing.
fn wound_cap(x,y,z,u,v,w,r) {
    let dx=x-u;let dy=y-v;let dz=z-w;
    let d=as_max(1,render_root(dist2(dx,dz)+dy*dy));
    let a=dx*13/d;let b=dy*13/d;let c=dz*13/d;
    rod(x-a,y-b,z-c,x,y,z,r+4,r+2,11,0x09812b23);
    rod(x,y,z,x+a,y+b,z+c,r+3,r*3/4,11,0x09570912);
    rod(x+a,y+b,z+c,x+2*a,y+2*b,z+2*c,r*3/4,0,9,0x09ad1b1b);
    rod(x+a,y+b,z+c,x+2*a,y+2*b,z+2*c,18,14,7,0x26ebc3a0);
}
fn cut_sleeve(x,y,z,u,v,w,f,r,t,c) {
    let a=blend_thousand(x,u,f);let b=blend_thousand(y,v,f);let d=blend_thousand(z,w,f);
    let radius=blend_thousand(r,t,f);
    rod(x,y,z,a,b,d,r,radius,12,c);
    wound_cap(a,b,d,x,y,z,radius);
}
// Return true for a physical hand. A surviving caster can still aim and
// channel through a spark of magic at the grip after losing an arm.
fn sleeve(p,s,ex,ey,ez,x,y,z,focus) {
    let cut=arm_cut(load64(p+SEVERED),2+(s>0));
    if cut<1000 {
        cut_sleeve(225*s,shoulder_y-36,4,ex,ey,ez,cut,99,74,cloth);
    }else {
        rod(225*s,shoulder_y-36,4,ex,ey,ez,99,74,12,cloth);
        elbow_fold(ex,ey,ez);
        if cut>=2000 {bracer(ex,ey,ez,x,y,z);return 1;}
        cut_sleeve(ex,ey,ez,x,y,z,cut-1000,77,55,mantle);
    }
    if focus {
        jewel(x,y,z,32,55,magic);
        let a=clock_fx*7400;
        halo(x,y,z,61,61,7,a,magic);
        jewel(x+render__cos(a)/16000,y+render__sin(a)/16000,z,12,19,0x03fff3cd);
    }
    return 0;
}
fn loose_sleeve(piece,part) {
    let cut=load64(piece+S_PROFILE);
    let a=piece+S_MARK;let b=a+24;let c=b+24;
    let x=game_x(a);let y=game_y(a);let z=game_z(a);
    let u=game_x(b);let v=game_y(b);let w=game_z(b);
    if cut<1000 {
        let r=blend_thousand(99,74,cut);
        rod(x,y,z,u,v,w,r,74,12,cloth);wound_cap(x,y,z,u,v,w,r);
        elbow_fold(u,v,w);
        bracer(u,v,w,game_x(c),game_y(c),game_z(c));
    }else {
        let r=blend_thousand(77,55,cut-1000);
        let hx=game_x(c);let hy=game_y(c);let hz=game_z(c);
        rod(x,y,z,hx,hy,hz,r,48,12,leather);
        rod(x,y,z,(x*4+hx)/5,(y*4+hy)/5,(z*4+hz)/5,r+4,r+1,12,brass);
        wound_cap(x,y,z,hx,hy,hz,r);
    }
    glove((part-2)*2-1,game_x(c),game_y(c),game_z(c));
}
// The broken ice keeps the hat, boots and gauntlets as recognisable
// silhouettes. Bake the frost into these fragments once the body dissolves.
fn ice_fragment(p,s,part) {
    let h=load64(s+S_PROFILE);let r=load64(s+24);
    let first=game_count(scene);
    if part==6 {hat(p,-135);}
    if part==8 || part==12 {glove((part-10)/2,0,0,0);}
    if part==10 || part==14 {boot(0,-71,40);}
    let v=game_vertices(scene)+first*16;let end=game_vertices(scene)+game_count(scene)*16;
    while v<end {
        let shade=(load8(v+12)+load8(v+13)+load8(v+14))/6;
        store8(v+12,69+shade);store8(v+13,137+shade*3/4);
        store8(v+14,186+shade/2);store8(v+15,12);v=v+16;
    }
    let sides=4+h%4;let lean=(h/71%77-38)*r/100;
    let height=r*(108+h/193%69)/100;
    let w=r*(77+h/13%44)/100;
    loft(-lean,-r,0,0,0,0,-r/3,0,w,r,sides,0x0c346c9e);
    loft(0,-r/3,0,w,r,lean,r/2,lean,w*4/5,r*2/3,sides,0x0c78bddc);
    loft(lean,r/2,lean,w*4/5,r*2/3,-lean,height,lean,0,0,sides,0x0cc2f6ff);
    rod(w,-r/3,0,lean+w*4/5,r/2,lean,7,4,4,0x03bbecff);
    rod(lean+w*4/5,r/2,lean,-lean,height,lean,4,1,4,0x03efffff);
}
fn throw_trail(s) {
    let vx=load64(s+72);let vy=load64(s+40);let vz=load64(s+80);
    if dist2(vx,vz)+vy*vy<6400 {return 0;}
    let x=piece_coord(s,0);let y=piece_coord(s,8);let z=piece_coord(s,16);
    let r=load64(s+24)*2/3;let tint=0x03eb85ff;
    if load64(s+56)==WIZARD && load64(s+64)>3 {tint=0x03a2ecff;}
    let speed=as_max(1,render_root(dist2(vx,vz)));
    let a=r*vz/speed;let b= -r*vx/speed;
    let n=as_min(40-load64(s+IMPACT_TIME),4);
    basis(x,y,z,0,0);
    rod(a,0,b,a-vx*n,-vy*n,b-vz*n,13,1,5,tint);
    rod(-a,0,-b,-a-vx*n/2,-vy*n/2,-b-vz*n/2,10,1,5,0x03fff1ff);
}
fn draw_impact_pieces() {
    if !impacts {return 0;}
    let i=0;
    while i<loose_max {
        let s=severed_piece(i);let life=load64(s+120);
        if life && load64(s+IMPACT_TIME) {throw_trail(s);}
        if i>=severed_max && life {
            let p=actor(load64(s+S_SEAT));let part=load64(s+64);
            palette(p);
            let fade=0;if loose_enabled && life<20 {fade=(20-life)*18;}
            basis(piece_coord(s,0),piece_coord(s,8)-fade,piece_coord(s,16),piece_angle(s,0),piece_angle(s,8));
            roll_sin=render__sin(piece_angle(s,16));roll_cos=render__cos(piece_angle(s,16));
            if part==1 {
                hat(p,-135);wound_cap(0,-143,0,0,-30,0,69);
            }else if part<=3 {loose_sleeve(s,part);}
            else {ice_fragment(p,s,part);}
        }
        i=i+1;
    }
}
