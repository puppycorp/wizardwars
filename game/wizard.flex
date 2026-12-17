import "fire.flex";
import "tailoring.flex";
import "choreography.flex";
import "fallen.flex";
import "wand.flex";

// The robe is built over the same moving shoulders, pelvis and feet used
// by the gloves and gear. Cloth strips trail the body in its local frame.
global outfits=0;
global cloth=0;
global lining=0;
global mantle=0;
global light_trim=0;
global magic=0;
global brass=0x09b68541;
global leather=0x253d2618;
global hem_sway=0;
global hem_lift=0;
global shoulder_y=0;
global right_x=0;
global right_y=0;
global right_z=0;
fn palette(p) {
    cloth=0x082b497f;lining=0x0819253d;mantle=0x0837588e;
    light_trim=0x098fe1ef;magic=0x0366edff;
    if team(p)==1 && load64(p+CLASS)==1 {
        cloth=0x08236381;lining=0x08122c52;mantle=0x083b96ac;
        light_trim=0x0998f7fd;magic=0x0383ffe8;
    }
    if team(p)==1 && load64(p+CLASS)==2 {
        cloth=0x086348a0;lining=0x08291650;mantle=0x088b69c1;
        light_trim=0x09ffdcbc;magic=0x03ffafef;
    }
    if team(p)==2 || team(p)==6 {
        cloth=0x08912d4b;lining=0x08471f42;mantle=0x08d74649;
        light_trim=0x09ffca7b;magic=0x03ff8b38;
    }
    if team(p)==3 || team(p)==7 {
        cloth=0x08168582;lining=0x0815394c;mantle=0x0825ad94;
        light_trim=0x09bcf7bc;magic=0x036ef8b4;
    }
    if team(p)==4 || team(p)==8 {
        cloth=0x08653095;lining=0x082e1b54;mantle=0x089958cf;
        light_trim=0x09f1c0ff;magic=0x03ee93ff;
    }
    if (rules==RAID || rules==DUNGEON) && team(p)==1 {
        let seat_id=seat(p);
        if seat_id==0 {cloth=0x08203d9e;lining=0x08172251;mantle=0x083b68cb;magic=0x036eb7ff;}
        if seat_id==1 {cloth=0x08b12734;lining=0x08481029;mantle=0x08ce4338;magic=0x03ff6857;}
        if seat_id==2 {cloth=0x0813724f;lining=0x08133432;mantle=0x0829a777;magic=0x0365ffbf;}
        if seat_id==3 {cloth=0x087a2e9b;lining=0x082e175a;mantle=0x08a647cc;magic=0x03dd91ff;}
        if seat_id==4 {cloth=0x08b3621b;lining=0x08513523;mantle=0x08da9730;magic=0x03ffc051;}
        if seat_id==5 {cloth=0x080e7589;lining=0x08123352;mantle=0x0817bace;magic=0x0383f6ff;}
        if seat_id==6 {cloth=0x08bc9bad;lining=0x08583957;mantle=0x08e9c2c1;magic=0x03ffe5ca;}
        if seat_id==7 {cloth=0x08322e45;lining=0x081c1820;mantle=0x08515361;magic=0x03c4bfff;}
        light_trim=0x09000000|(magic&0xffffff);
    }
    if load64(p+ROBE)==CLOAK {mantle=0x08624482;cloth=0x08413263;}
    if load64(p+ROBE)==PLATE {mantle=0x095b7395;cloth=0x083d446e;}
}
// Locks of hair trail the head. The shorter front layers frame the
// cheekbones, with a second layer over the shoulders behind the collar.
fn elder(y) {
    let skin=0x26c58760;let shadow=0x26815140;
    let ash=0x27676057;let silver=0x27a29f95;
    loft(0,y-18,0,66,74,0,y+106,-28,98,105,14,shadow);
    loft(0,y+32,-64,51,74,0,y+114,-50,103,114,18,skin);
    loft(0,y+114,-50,103,114,0,y+158,-47,107,105,18,skin);
    loft(0,y+158,-47,107,105,0,y+251,-39,109,118,18,skin);
    // Bridge, nose and deep-set eyes beneath the brim.
    loft(0,y+101,-158,19,21,0,y+121,-166,22,32,8,skin);
    loft(0,y+121,-166,22,32,0,y+195,-147,10,14,8,skin);
    let s= -1;
    while s<=1 {
        rod(14*s,y+156,-151,67*s,y+161,-125,11,15,7,0x26301f1a);
        rod(21*s,y+156,-158,54*s,y+158,-140,5,4,6,0x26ded6bc);
        jewel(37*s,y+156,-157,6,6,magic);
        rod(6*s,y+165,-156,49*s,y+187,-148,13,16,6,silver);
        rod(49*s,y+187,-148,103*s,y+177,-111,16,1,6,ash);
        rod(94*s,y+126,-79,74*s,y+112,-133,19,11,8,skin);
        s=s+2;
    }
    let i=0;
    while i<17 {
        let a=i*14500-26000;
        let x=render__cos(a)*121/1000000;let z=render__sin(a)*118/1000000-27;
        let col=ash;
        if i%3==1 {col=0x27887f71;}
        if i%4==3 {col=0x27988f7e;}
        let low=y-52+(i*29%58);
        let curl=render__sin(i*37900%360000)/87000;
        rod(x*4/5,y+259,z,x,y+129,z-8,20,37,7,col);
        rod(x,y+143,z-2,x*7/6,y+48,z+9,37,35,7,col);
        rod(x*7/6,y+61,z+9,x*13/10+curl,low,z+42,37,1,7,col);
        i=i+1;
    }
    // Tapering salt-and-pepper beard. Its tips clear the collar and strap.
    loft(0,y+18,-154,75,60,0,y+107,-111,90,58,14,ash);
    loft(0,y-176,-211,24,16,0,y+21,-155,77,64,14,0x27797570);
    i= -5;
    while i<=5 {
        let edge=game_abs(i);let x=i*17;let z= -182+edge*11;
        let col=0x278c887d;
        if edge%2==0 {col=0x27a19f96;}
        if i%3==1 {col=0x27817b73;}
        let end=y-201+edge*26+(i*17)%24;
        rod(x,y+81+edge*9,z+38,x,y+7,z-14,19,26,6,col);
        rod(x,y+21,z-11,x*4/5,y-64+edge*6,z-46,23,19,6,col);
        rod(x*4/5,y-57+edge*6,z-46,x*3/5+6,end,z-56,20,1,6,col);
        i=i+1;
    }
    s= -1;
    while s<=1 {
        rod(0,y+94,-176,44*s,y+75,-179,11,21,7,silver);
        rod(44*s,y+75,-179,89*s,y+39,-178,21,3,7,silver);
        s=s+2;
    }
}
fn hat(p,y) {
    elder(y);
    let h=y+316;
    if load64(p+HELMET) {
        loft(0,h-146,-20,166,180,0,h,-20,153,159,16,0x09727a7e);
        loft(0,h,-20,153,159,0,h+93,-20,0,0,16,0x09586065);
        band(0,h-146,-20,22,173,190,brass);
        jewel(0,h-108,-193,21,36,magic);
        return 0;
    }
    felt_hat(h-68);
}
fn staff(x,y,z,cast_amt,color) {
    let u=x+132;let v=y+802-cast_amt/5;let w=z-112-cast_amt/2;
    // Carved shaft, wrapped grip and ferrule. Break up the straight line
    // above the hand as the wood divides around the floating firestone.
    let oak=0x2556341e;
    rod(x-104,y-872,z+96,x,y,z,18,29,10,oak);
    rod(x-110,y-904,z+101,x-94,y-786,z+86,12,24,9,brass);
    rod(x-94,y-787,z+86,x-91,y-762,z+83,26,26,9,leather);
    rod(x,y,z,x+62,y+437,z-53-cast_amt/4,28,21,10,oak);
    rod(x+61,y+429,z-52-cast_amt/4,u-32,v-111,w+16,23,42,10,oak);
    rod(u-35,v-127,w+16,u,v+16,w,44,55,10,oak);
    rod(x-18,y-153,z+17,x+23,y+155,z-19,28,31,9,leather);
    rod(x-18,y-166,z+19,x-16,y-141,z+17,30,31,9,brass);
    rod(x+17,y+129,z-15,x+24,y+163,z-19,32,35,9,brass);
    rod(u-21,v-79,w+11,u-15,v-61,w+8,51,51,10,brass);
    rod(u-9,v-38,w+5,u-2,v-5,w,53,61,10,brass);
    let j=0;
    while j<3 {
        let a=j*120000+17000;
        let ax=render__cos(a)/11000;let az=render__sin(a)/11000;
        let bx=render__cos(a+29000)/8600;let bz=render__sin(a+29000)/8600;
        let cx=render__cos(a+69000)/15400;let cz=render__sin(a+69000)/15400;
        let tip=v+239+(j*57)%115;
        rod(u,v-21,w,u+ax,v+76,w+az,47,28,7,oak);
        rod(u+ax,v+70,w+az,u+bx,v+184,w+bz,30,17,7,oak);
        rod(u+bx,v+178,w+bz,u+cx,tip,w+cz,19,3,7,brass);
        thread(u+ax,v+76,w+az,u+bx,v+184,w+bz,7,brass);
        j=j+1;
    }
    let float=render__sin(clock_fx*3300%360000)/79000;
    let core=0x06000000|(color&0xffffff);
    loft(u,v+62+float,w,0,0,u,v+137+float,w,62,56,7,core);
    loft(u,v+137+float,w,62,56,u+8,v+201+float,w,54,49,7,core);
    loft(u+8,v+201+float,w,54,49,u+26,v+279+float,w-10,0,0,7,color);
    j=0;
    while j<5 {
        let a=(clock_fx*2300+j*72000)%360000;
        jewel(u+render__sin(a)/7700,v+167+render__cos(a)/7600,w+render__cos(a)/8300,6,12,color);
        j=j+1;
    }
}
// Map a world-space grip back through the robe's current twist and lean.
fn grip_local(out,v) {
    let x=game_x(v)-base_x;let y=game_y(v)-base_y;let z=game_z(v)-base_z;
    let front=(z*yaw_cos-x*yaw_sin)/1000000;
    let u=(x*yaw_cos+z*yaw_sin)/1000000;
    let vertical=(y*tilt_cos-front*tilt_sin)/1000000;
    return game_vector(out,(u*roll_cos+vertical*roll_sin)/1000000,(vertical*roll_cos-u*roll_sin)/1000000,
        (front*tilt_cos+y*tilt_sin)/1000000);
}
// The archer turns side-on, keeping the arrow pointed down the sightline.
fn bow_segment(x,y,z,h,a,v,b,r,t,color) {
    let sn=render__sin(body_turn);let cs=render__cos(body_turn);
    rod(x+sn*a/1000000,y+h,z+cs*a/1000000,x+sn*b/1000000,y+v,z+cs*b/1000000,r,t,7,color);
}
fn handheld(p,k,x,y,z,cast_amt) {
    if k==STAFF {return cast_wand(p,x,y,z);}
    if k==KATANA || k==METHUSELAH || k==PULSE || k==ARC || k==REPLAY || k==GRAV_GUN {return 0;}
    if k==SPEAR {
        let b=drawn_blade(p);
        let a=grip_local(local_points,b+B_MID);
        let mx=game_x(a);let my=game_y(a);let mz=game_z(a);
        rod(x+(x-mx)/3,y+(y-my)/3,z+(z-mz)/3,mx,my,mz,24,24,7,leather);
        a=grip_local(local_points,b+B_TIP);
        rod(mx,my,mz,game_x(a),game_y(a),game_z(a),81,1,7,light_trim);return 1;
    }
    if k==BOMB {jewel(x,y+64,z,100,132,0x09d06731);return 1;}
    if k==BOW {
        let draw=ease_ticks(load64(p+CHARGE),60);
        let nock=bow_pull(p);
        let pull=draw*106/1000;
        let i= -1;
        while i<=1 {
            let h=i*(716-pull/2);
            bow_segment(x,y,z,0,0,i*216,-23,24,31,leather);
            bow_segment(x,y,z,i*216,-23,i*479,72+pull/3,31,22,0x0a925331);
            bow_segment(x,y,z,i*479,72+pull/3,h,198+pull,22,10,0x0a925331);
            bow_segment(x,y,z,h,198+pull,h+i*56,168+pull,14,6,brass);
            bow_segment(x,y,z,h,198+pull,0,nock,4,4,0x08d3b88c);
            i=i+2;
        }
        if load64(p+CHARGE) {
            bow_segment(x,y,z,0,nock,0,nock-856,9,9,0x0ab97939);
            bow_segment(x,y,z,0,nock-824,0,nock-957,35,0,light_trim);
            bow_segment(x,y,z,0,nock-19,0,nock-159,29,9,0x08bc4b39);
        }
        return 1;
    }
    let glow=magic;
    if k==CAST_FLAME {glow=0x03ff952c;}
    if k==LASSO {glow=0x03ffe990;}
    if k==GRAVITY || k==VEIL {glow=0x03f183ff;}
    staff(x,y,z,cast_amt,glow);
    let power=actor_fire_ticks(seat(p));
    if k==CAST_FLAME && power {charge_orb(x+132,y+1050+power*2-cast_amt/5,z-112-cast_amt/2,power);}
}
fn coat(waist) {
    hat_ring(0,0,waist-12,0,182,143,4,12);
    hat_ring(1,0,waist+67,0,185,149,10,9);
    hat_ring(2,0,waist+98,0,201,156,15,17);
    hat_ring(3,0,waist+139,-4,193,142,8,13);
    hat_ring(4,0,shoulder_y-147,-9,227,169,6,14);
    hat_ring(5,0,shoulder_y-29,0,247,153,4,19);
    hat_ring(6,0,shoulder_y+39,0,150,117,6,6);
    sew(6,1,1,mantle);
    // Cross-body strap follows the outside of the chest.
    plane(-208,shoulder_y,-117,-153,shoulder_y+12,-134,-55,shoulder_y-187,-188,-111,shoulder_y-205,-184,leather);
    plane(-111,shoulder_y-205,-184,-55,shoulder_y-187,-188,54,waist+116,-165,1,waist+100,-172,leather);
    plane(1,waist+100,-172,54,waist+116,-165,91,waist+56,-147,43,waist+31,-166,leather);
    thread(-96,shoulder_y-228,-191,-45,shoulder_y-211,-195,8,brass);
    // A broad leather belt, forged buckle and two hanging pouches.
    loft(0,waist-28,0,216,185,0,waist+69,0,201,164,18,leather);
    loft(0,waist-29,0,218,186,0,waist-21,0,217,186,18,brass);
    loft(0,waist+65,0,204,169,0,waist+74,0,204,169,18,brass);
    let s= -1;
    while s<=1 {
        thread(54*s,waist-14,-189,54*s,waist+59,-173,9,brass);
        thread(-54,waist+22+36*s,-181+8*s,54,waist+22+36*s,-181+8*s,9,brass);
        let px=182*s;let z= -98;
        let bag=0x255f3921;
        loft(px,waist-120,z,51,42,px,waist-65,z,82,73,9,bag);
        loft(px,waist-65,z,82,73,px,waist+26,z,72,65,9,bag);
        loft(px,waist+24,z,76,69,px,waist+43,z,0,0,9,leather);
        loft(px,waist-34,z,83,75,px,waist+27,z,77,71,9,leather);
        jewel(px,waist-26,z-77,11,12,brass);
        jewel(s*105,waist+21,-154,8,8,brass);
        s=s+2;
    }
    thread(-14,waist+23,-193,59,waist+23,-193,6,brass);
    // A folded cowl links the shoulders to the two cape clasps.
    hat_ring(0,0,shoulder_y-93,0,275,165,26,8);
    hat_ring(1,0,shoulder_y-52,0,282,176,23,12);
    hat_ring(2,0,shoulder_y-26,0,227,168,18,14);
    hat_ring(3,0,shoulder_y+21,0,252,150,20,16);
    hat_ring(4,0,shoulder_y+78,0,138,121,13,10);
    sew(4,1,-1,lining);
    s= -1;
    while s<=1 {
        jewel(s*176,shoulder_y-24,180,25,28,brass);
        jewel(s*168,shoulder_y-61,-181,26,28,brass);
        s=s+2;
    }
}
fn gauntlet(s,ex,ey,ez,x,y,z) {
    let u=(ex+x)/2;let v=(ey+y)/2;let w=(ez+z)/2;
    let a=(ex+x*4)/5;let b=(ey+y*4)/5;let c=(ez+z*4)/5;
    rod(225*s,shoulder_y-36,4,ex,ey,ez,99,74,12,cloth);
    // Close the elbow between the independently oriented sleeves. The
    // outside of this fold is visible on the draw and overhead windup.
    loft(ex,ey-79,ez,0,0,ex,ey-46,ez,65,65,10,mantle);
    loft(ex,ey-46,ez,65,65,ex,ey,ez,79,79,10,mantle);
    loft(ex,ey,ez,79,79,ex,ey+46,ez,65,65,10,mantle);
    loft(ex,ey+46,ez,65,65,ex,ey+79,ez,0,0,10,mantle);
    rod(ex,ey,ez,u,v,w,75,86,12,mantle);
    rod((ex*3+x)/4,(ey*3+y)/4,(ez*3+z)/4,u,v,w,93,91,12,lining);
    rod(u,v,w,a,b,c,90,66,12,leather);
    rod(u,v,w,(u*6+a)/7,(v*6+b)/7,(w*6+c)/7,93,92,12,brass);
    rod((a*6+u)/7,(b*6+v)/7,(c*6+w)/7,a,b,c,72,69,12,brass);
    rod(a,b,c,x,y,z,67,48,10,leather);
}
fn glove(s,x,y,z) {
    // Palm, four curled fingers and the opposed thumb.
    loft(x,y-48,z,49,46,x,y+44,z,53,53,9,leather);
    loft(x,y-62,z,0,0,x,y-48,z,49,46,9,leather);
    loft(x,y+44,z,53,53,x,y+60,z,0,0,9,leather);
    let i=0;
    while i<4 {
        let h=y+35-23*i;
        rod(x+34*s,h,z-25,x-22*s,h+3,z-51,14,13,6,0x25503623);
        rod(x-22*s,h+3,z-51,x-44*s,h+3,z-23,13,9,6,leather);
        i=i+1;
    }
    rod(x-33*s,y+47,z-5,x-47*s,y+12,z-40,20,14,7,0x25503623);
}
// Align the closed fist along the hilt. Use the actual edge for the
// wrist roll so a blade pointing straight up still has a stable grasp.
fn grasp(s,x,y,z,b) {
    let at=point(0,x,y,z);
    let ox=base_x;let oy=base_y;let oz=base_z;
    let sn=yaw_sin;let cs=yaw_cos;let st=tilt_sin;let ct=tilt_cos;
    let sr=roll_sin;let cr=roll_cos;
    base_x=game_x(at)*2;base_y=game_y(at)*2;base_z=game_z(at)*2;
    let edge=b+B_EDGE;let axis=b+B_AXIS;
    let h=render_root(dist2(game_x(edge),game_z(edge)));
    if h>5000 {
        yaw_sin=game_x(edge)*1000000/h;yaw_cos= -game_z(edge)*1000000/h;
        tilt_sin= -game_y(edge);tilt_cos=h;
        roll_sin= -(game_x(axis)*yaw_cos+game_z(axis)*yaw_sin)/1000000;
        roll_cos=game_y(axis)*1000000/h;
    }else {
        yaw_cos=game_x(axis);yaw_sin=game_z(axis);
        tilt_sin= -game_y(edge);tilt_cos=0;
        roll_sin= -1000000;roll_cos=0;
    }
    glove(s,0,0,0);
    base_x=ox;base_y=oy;base_z=oz;
    yaw_sin=sn;yaw_cos=cs;tilt_sin=st;tilt_cos=ct;roll_sin=sr;roll_cos=cr;
}
fn pauldron(s) {
    // Overlapping burnished plates at the shoulder.
    let shell=0x0940474c;
    if mantle>>24==9 {shell=mantle;}
    let i=0;
    while i<3 {
        let h=shoulder_y-157+i*52;
        let r=131-i*7;
        let px=(270-i*10)*s;
        loft(px,h,0,r,r+23,px-14*s,h+68,0,r-24,r,12,shell);
        loft(px,h-4,0,r+2,r+24,px,h+7,0,r,r+22,12,brass);
        jewel(px,h+25,r+13,9,9,brass);
        i=i+1;
    }
    loft(236*s,shoulder_y+14,0,102,122,208*s,shoulder_y+65,0,36,55,12,shell);
    loft(208*s,shoulder_y+65,0,36,55,198*s,shoulder_y+70,0,0,0,12,brass);
}
fn spear_grip(b) {
    // Intersect the shaft with the reach sphere about the front shoulder.
    // Slide towards the rear hand until the elbow can bend comfortably.
    let g=grip_local(local_points,b);
    let x=game_x(g)+225;let y=game_y(g)-shoulder_y+36;let z=game_z(g)-4;
    blade_point(b,g,1000,0);grip_local(g,g);
    let along=(x*(game_x(g)+225-x)+y*(game_y(g)-shoulder_y+36-y)+z*(game_z(g)-4-z))/1000;
    let span=render_root(687*687-x*x-y*y-z*z+along*along);
    return as_clamp(span-along,148,665);
}
fn arms(p,walk,cast_amt) {
    let s= -1;let k=ability(p);
    let raised=0;if k==BOW {raised=bow_raise(p);}
    while s<=1 {
        let grasping=0;
        let elbow=shoulder_y-273;let reach= -148-s*walk/3;
        let hand_y=elbow-107;let hand_z=reach-179;let hand_x=405*s;
        if s<0 {hand_y=elbow-243;hand_z=reach-68;hand_x= -343;}
        if s>0 {
            hand_y=shoulder_y-271+cast_amt/4;hand_z= -273-cast_amt/3;
            if k==PULSE || k==REPLAY || k==GRAV_GUN || k==ARC {
                hand_x=265;hand_y=shoulder_y-88;hand_z= -354;
            }
            if k==STAFF {
                let t=wand_flick(p);let wrist=wand_ray(p,602,185,158);
                hand_x=blend_thousand(379,game_x(wrist),t);
                hand_y=blend_thousand(shoulder_y-246,game_y(wrist),t);
                hand_z=blend_thousand(-334,game_z(wrist),t);
            }
            if k==BOW {
                hand_x=blend_thousand(294,411,raised);
                hand_y=shoulder_y-266+347*raised/1000;
                hand_z= -347-318*raised/1000;
            }
            if sword(k) || k==SPEAR {
                grasping=1;
                let g=grip_local(local_points,drawn_blade(p));
                hand_x=game_x(g);hand_y=game_y(g);hand_z=game_z(g);
            }
            right_x=hand_x;right_y=hand_y;right_z=hand_z;
        }else if actor_form(seat(p))>=3 {
            let b=drawn_blade(p);
            let time=strike_time(seat(p));
            let behind= -310;if k==SPEAR {behind=spear_grip(b);}
            blade_point(b,local_points,behind,0);
            let g=grip_local(local_points,local_points);
            let join=pose_weight(time,0,7)-pose_weight(time,30,7);
            if actor_recoil(seat(p)) {join=join*(1000-ease_ticks(actor_recoil(seat(p))-2,7))/1000;}
            let reach2=dist2(game_x(g)+225,game_z(g)-4)+(game_y(g)-shoulder_y+36)*(game_y(g)-shoulder_y+36);
            join=join*(1000-ease_ticks(render_root(reach2)-714,223))/1000;
            grasping=join>650;
            hand_x=blend_thousand(hand_x,game_x(g),join);hand_y=blend_thousand(hand_y,game_y(g),join);
            hand_z=blend_thousand(hand_z,game_z(g),join);
        }else if sword(k) && follow && !guarding(p) && !parrying(p) {
            // Counterbalance the edge. The free hand stays outside the arc.
            let twist=load64(drawn_blade(p)+B_TWIST);
            hand_x=blend_thousand(hand_x,-411-game_abs(twist)/176,follow);
            hand_y=blend_thousand(hand_y,shoulder_y-115+twist/431,follow);
            hand_z=blend_thousand(hand_z,-161-twist/134,follow);
        }else if k==BOW && raised && !guarding(p) {
            let pull=bow_pull(p);
            if !load64(p+CHARGE) {pull=692;}
            hand_x=blend_thousand(hand_x,411+render__sin(body_turn)*pull/1000000,raised);
            hand_y=blend_thousand(hand_y,shoulder_y+81,raised);
            hand_z=blend_thousand(hand_z,-665+render__cos(body_turn)*pull/1000000,raised);
        }else if actor_fire_ticks(seat(p)) {
            let t=actor_fire_ticks(seat(p));
            let a=t*5400;
            hand_x= -271+render__sin(a)/12000;
            hand_y=shoulder_y-109+t*3+render__cos(a)/16000;
            hand_z= -473-t;
        }else if guarding(p) || parrying(p) || cast_amt {
            hand_x= -334;hand_y=shoulder_y+26;hand_z= -592+ward_flex(p)*143/1000;
        }else if k==PULSE || k==REPLAY || k==GRAV_GUN || k==ARC {
            hand_x=113;hand_y=shoulder_y-136;hand_z= -652;
        }
        let ex=s*342;let ez=(hand_z+119)/2;
        if sword(k) || k==SPEAR || k==BOW || cast_amt || (s<0 && (guarding(p) || parrying(p))) {
            // The elbow is on the intersection circle of two equal arm
            // segments. Project its outward/downward pole onto that plane.
            let dx=hand_x-225*s;let dy=hand_y-shoulder_y+36;let dz=hand_z-4;
            let reach2=as_max(1,dx*dx+dy*dy+dz*dz);
            let down= -790;
            if k==BOW && s<0 {down=blend_thousand(down,-361,raised);}
            let dot=dx*s*850+dy*down+dz*511;
            let px=850*s-dx*dot/reach2;let py=down-dy*dot/reach2;let pz=511-dz*dot/reach2;
            let bend=render_root(as_max(0,725*725-reach2))*500/as_max(1,render_root(px*px+py*py+pz*pz));
            ex=(225*s+hand_x)/2+px*bend/1000;
            elbow=(shoulder_y-36+hand_y)/2+py*bend/1000;
            ez=(hand_z+4)/2+pz*bend/1000;
        }
        gauntlet(s,ex,elbow,ez,hand_x,hand_y,hand_z);
        if grasping {grasp(s,hand_x,hand_y,hand_z,drawn_blade(p));}
        else {glove(s,hand_x,hand_y,hand_z);}
        if s>0 {handheld(p,k,hand_x,hand_y,hand_z,cast_amt);}
        else if cast_amt && k==CAST_FLAME {jewel(hand_x,hand_y+70,hand_z-158,92,172,0x03ff8132);}
        s=s+2;
    }
}
fn boot(foot,lift,stride) {
    rod(foot,lift+149,stride,foot,lift+165,stride,69,68,9,0x21413122);
    loft(foot,lift+3,stride-49,79,148,foot,lift+31,stride-49,79,148,12,0x251e1713);
    loft(foot,lift+31,stride-49,79,148,foot,lift+77,stride-45,76,141,12,leather);
    loft(foot,lift+77,stride-45,76,141,foot,lift+139,stride,62,78,12,leather);
    loft(foot,lift+3,stride-49,79,148,foot,lift+4,stride-49,0,0,12,leather);
}
fn legs(p,walk,bend) {
    if !leg_paths {leg_paths=alloc(144);}
    let s= -1;
    while s<=1 {
        let stride=walk*s;let lift=as_max(0,render__cos(load64(p+WALK))*s/6400);
        if !walk {lift=0;}
        if !game_grounded(p) {lift=125+s*65;stride=s*153;}
        if s>0 {stride=stride-lead_step;lift=lift+boot_lift;}
        else {stride=stride+lead_step/4;}
        let hip=899-bend;let knee=461-bend/2+lift/2;
        let mid=(stride-hip_drive)/2-57-bend/2;
        let foot=(144+stance_width)*s;
        let joint=(114+stance_width)*s+hip_shift/2;
        let leg=leg_paths+(s+1)*36;
        game_vector(leg,91*s+hip_shift,hip,-hip_drive);
        game_vector(leg+24,joint,knee,mid);
        game_vector(leg+48,foot,lift+94,stride);
        rod(91*s+hip_shift,hip,-hip_drive,joint,knee,mid,71,61,8,lining);
        rod(joint,knee,mid,foot,lift+94,stride,67,57,9,leather);
        boot(foot,lift,stride);
        s=s+2;
    }
}
fn wizard(p) {
    if tumbling(p) {return fallen_wizard(p);}
    let stance=load64(p+STANCE);let bend=0;let tilt=0;
    let x=game_x(p);let y=game_y(p);let z=game_z(p);let yaw=load64(p+YAW);
    if stance==1 {bend=466;}
    if stance==2 {
        tilt=87500;y=y+327;
        x=x-render__sin(yaw)/1150;z=z+render__cos(yaw)/1150;
    }
    basis(x,y,z,yaw,tilt);
    palette(p);ghost=load64(p+HIDDEN);
    let walk=0;
    if (load64(p+HELD)&15) && game_grounded(p) {walk=render__sin(load64(p+WALK))/3220;}
    transfer(p);
    bend=bend+knee_bend;
    let twist=body_turn;
    if sword(ability(p)) || ability(p)==SPEAR {
        let blade=set_weapon_pose(p);
        if stance!=2 {twist=load64(blade+B_TWIST);}
    }
    let phase=(clock_fx*1550+seat(p)*31000)%360000;
    shoulder_y=1398-bend+render__sin(phase)/62000+game_abs(walk)/8;
    hem_sway=render__sin(phase)/21000-walk/4;
    hem_lift=bend/3+game_abs(walk)/3;
    if !game_grounded(p) {hem_lift=235;}
    let waist=901-bend;
    legs(p,walk,bend);
    // Keep the boots in the travel frame. The upper body pivots around
    // the belt, while the coat hem follows each planted foot.
    if stance!=2 {
        let hip=point(0,hip_shift,0,-hip_drive);
        x=game_x(hip)*2;z=game_z(hip)*2;
        basis(x,y,z,yaw,0);ghost=load64(p+HIDDEN);
    }
    skirt(waist,bend,walk);
    if stance!=2 {
        basis(x,y,z,yaw+twist,chest_lean);ghost=load64(p+HIDDEN);
        roll_sin=render__sin(chest_roll);roll_cos=render__cos(chest_roll);
        let pivot=point(0,0,waist,0);
        base_x=base_x+x-game_x(pivot)*2;
        base_y=base_y+y+waist-game_y(pivot)*2;
        base_z=base_z+z-game_z(pivot)*2;
    }
    cloak();
    let cast_amt=as_min(12,load64(p+CAST))*75;
    if actor_fire_ticks(seat(p)) {cast_amt=124+actor_fire_ticks(seat(p))*6;}
    arms(p,walk,cast_amt);
    if load64(p+BOSS) {
        let j=0;
        while j<6 {
            let a=(clock_fx*1450+j*60000)%360000;
            jewel(render__sin(a)/2200,shoulder_y+730,render__cos(a)/2200,56,141,0x03ffc850);j=j+1;
        }
    }
    bytes_copy(grips+seat(p)*24,point(0,right_x,right_y,right_z),24);
    dress(p);
}


// A single local mesh per character. The head and torso have different
// transforms so the fighter can watch the target through a wide swing.
// Layout: local scene, GPU mesh, outfit key, palette, torso mat4, uploaded
// flag, torso vertex count, head mat4, head vertex count.
fn outfit(i) {
    if !outfits {outfits=gui__zero(alloc(max_fighters*184),max_fighters*184);}
    return outfits+i*184;
}
fn showing(p) {
    return living(p) && !(load64(p+HIDDEN) && p!=self()) && !(p==observed && hide_body);
}
fn shoulder_matrix(m,pivot) {
    let ux=yaw_sin*tilt_sin/1000000;let uz= -yaw_cos*tilt_sin/1000000;
    render_float(m,(yaw_cos*roll_cos+ux*roll_sin)/1000000,1000000);
    render_float(m+4,tilt_cos*roll_sin/1000000,1000000);
    render_float(m+8,(yaw_sin*roll_cos+uz*roll_sin)/1000000,1000000);
    render_float(m+16,(ux*roll_cos-yaw_cos*roll_sin)/1000000,1000000);
    render_float(m+20,tilt_cos*roll_cos/1000000,1000000);
    render_float(m+24,(uz*roll_cos-yaw_sin*roll_sin)/1000000,1000000);
    render_float(m+32,-yaw_sin*tilt_cos/1000000,1000000);
    render_float(m+36,tilt_sin,1000000);render_float(m+40,yaw_cos*tilt_cos/1000000,1000000);
    render_float(m+48,game_x(pivot),500);render_float(m+52,game_y(pivot),500);
    render_float(m+56,game_z(pivot),500);render_float(m+60,1,1);
}
fn dress(p) {
    let record=outfit(seat(p));let pivot=point(0,0,shoulder_y,0);
    shoulder_matrix(record+32,pivot);
    if load64(p+STANCE)!=2 {
        let turn=0;
        if sword(ability(p)) || ability(p)==SPEAR {turn=load64(drawn_blade(p)+B_TWIST)/3;}
        let pitch=as_clamp(-load64(p+PITCH)/2,-25000,27000);
        basis(0,0,0,load64(p+YAW)+turn,pitch+chest_lean/4);
        roll_sin=render__sin(chest_roll/3);roll_cos=render__cos(chest_roll/3);
    }
    shoulder_matrix(record+112,pivot);
    return outfit_mesh(p,record);
}
fn outfit_mesh(p,record) {
    let key=load64(p+HELMET)*2+(load64(p+HIDDEN)!=0);
    let colors=cloth|(mantle<<32);
    if load64(record) && load64(record+16)==key && load64(record+24)==colors {return 1;}
    store64(record+16,key);store64(record+24,colors);
    if !load64(record) {store64(record,game_scene(5600));}
    let world=scene;scene=load64(record);game_scene_reset(scene);
    basis(0,0,0,0,0);ghost=load64(p+HIDDEN);shoulder_y=0;
    coat(-497);pauldron(-1);pauldron(1);
    store64(record+104,game_count(scene));
    hat(p,0);store64(record+176,game_count(scene)-load64(record+104));
    require(game_scene_ok(scene),"Wizard outfit exceeded its vertex budget");
    // A changed outfit is uploaded lazily at the first shadow draw.
    store64(record+96,0);
    scene=world;
}
