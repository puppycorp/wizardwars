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
fn crossbow_model(p,x,y,z,charge,crank_deg) {
    crank_deg=(crank_deg%360000+360000)%360000;
    let pull=ease_ticks(charge,60);
    let flex=pull*95/1000;
    let str_z=z-445+pull*245/1000;
    let oak=0x2556341e;let steel=0x099ea8b8;
    rod(x,y-28,z+165,x,y,z-140,34,26,7,oak);
    rod(x,y,z-140,x,y+14,z-520,28,22,7,oak);
    band(x,y-20,z-28,22,30,44,brass);
    rod(x-28,y+12,z-520,x-32,y+12,z-595,8,8,6,steel);
    rod(x+28,y+12,z-520,x+32,y+12,z-595,8,8,6,steel);
    rod(x-32,y+12,z-595,x+32,y+12,z-595,8,8,6,steel);
    let s= -1;
    while s<=1 {
        let tx=x+s*345;let tz=z-445+flex;
        rod(x,y+18,z-492,x+s*185,y+20,z-475+flex/3,16,13,6,steel);
        rod(x+s*185,y+20,z-475+flex/3,tx,y+22,tz,13,8,6,steel);
        jewel(tx,y+22,tz,11,11,brass);
        thread(tx,y+22,tz,x,y+22,str_z,5,0x08d3b88c);
        s=s+2;
    }
    if load64(hand(p)+AMMO)>0 {
        rod(x,y+24,str_z,x,y+24,str_z-355,8,8,6,0x0ab97939);
        rod(x,y+24,str_z-350,x,y+24,str_z-415,24,0,6,0x09d6e5ec);
        rod(x,y+24,str_z,x,y+24,str_z-68,18,8,4,0x08bc4b39);
    }
    rod(x-28,y+6,z-160,x-76,y+6,z-160,32,32,8,brass);
    let cy=y+6+render__cos(crank_deg)*95/1000000;
    let cz=z-160+render__sin(crank_deg)*95/1000000;
    rod(x-76,y+6,z-160,x-86,cy,cz,10,9,6,brass);
    rod(x-82,cy,cz,x-142,cy,cz,12,12,6,oak);
    let ind=0x0366edff;
    if charge>=60 {ind=0x03ffe36b;}
    else if charge>0 {ind=0x03ff952c;}
    jewel(x,y+30,z-175,14,18,ind);
}
fn handheld(p,k,x,y,z,cast_amt) {
    if k==STAFF {return cast_wand(p,x,y,z);}
    if k==KATANA || k==METHUSELAH || k==PULSE || k==ARC || k==REPLAY {return 0;}
    if k==SPEAR {
        if p==observed && vr_hand_mode_r>0 {
            rod(x,y,z+620,x,y,z-1650,24,24,7,leather);
            rod(x,y,z-1650,x,y,z-2150,81,1,7,light_trim);return 1;
        }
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
        if p==observed && vr_bow_active {
            nock=as_clamp(150+vr_bow_pull_mm,199,560);
            draw=as_max(draw,as_clamp(vr_bow_pull_mm*1000/310,0,1000));
        }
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
        if load64(p+CHARGE) || (p==observed && vr_bow_active && load64(hand(p)+AMMO)>0) {
            bow_segment(x,y,z,0,nock,0,nock-856,9,9,0x0ab97939);
            bow_segment(x,y,z,0,nock-824,0,nock-957,35,0,light_trim);
            bow_segment(x,y,z,0,nock-19,0,nock-159,29,9,0x08bc4b39);
        }
        return 1;
    }
    if k==CROSSBOW {
        let crank_deg=(load64(p+CHARGE)*12000)%360000;
        if p==observed && (vr_hand_mode_l || vr_hand_mode_r) {crank_deg=vr_crank_angle;}
        crossbow_model(p,x,y,z,load64(p+CHARGE),crank_deg);
        return 1;
    }
    let glow=magic;
    if k==CAST_FLAME {glow=0x03ff952c;}
    if k==FROST && ice_physics {glow=0x0396edff;}
    if k==LASSO {glow=0x03ffe990;}
    if k==GRAVITY || k==VEIL {glow=0x03f183ff;}
    staff(x,y,z,cast_amt,glow);
    let power=actor_fire_ticks(seat(p));
    if k==CAST_FLAME && power {
        charge_orb(x+132,y+1050+power*2-cast_amt/5,z-112-cast_amt/2,power,p==observed && hide_body && first_person);
    }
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
        if ice_physics {rime_needles(p,s*252,shoulder_y+6,0,s,0);}
        let elbow=shoulder_y-273;let reach= -148-s*walk/3;
        let hand_y=elbow-107;let hand_z=reach-179;let hand_x=405*s;
        if s<0 {hand_y=elbow-243;hand_z=reach-68;hand_x= -343;}
        if s>0 {
            hand_y=shoulder_y-271+cast_amt/4;hand_z= -273-cast_amt/3;
            if k==PULSE || k==REPLAY || k==ARC {
                hand_x=265;hand_y=shoulder_y-88;hand_z= -354;
            }
            if k==STAFF {
                if display_hand(p) {
                    let g=grip_local(local_points,drawn_blade(p));
                    hand_x=game_x(g);hand_y=game_y(g);hand_z=game_z(g);
                }else {
                    let t=wand_flick(p);let wrist=wand_ray(p,602,185,158);
                    hand_x=blend_thousand(379,game_x(wrist),t);
                    hand_y=blend_thousand(shoulder_y-246,game_y(wrist),t);
                    hand_z=blend_thousand(-334,game_z(wrist),t);
                }
            }
            if k==BOW {
                hand_x=blend_thousand(294,411,raised);
                hand_y=shoulder_y-266+347*raised/1000;
                hand_z= -347-318*raised/1000;
            }
            if k==CROSSBOW {
                hand_x=220;hand_y=shoulder_y-125;hand_z= -375;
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
        }else if k==CROSSBOW && !guarding(p) && !parrying(p) {
            if (load64(p+HELD)&ALT) && load64(p+CHARGE)<60 {
                let ca=(load64(p+CHARGE)*12000)%360000;
                hand_x=78;hand_y=shoulder_y-119+render__cos(ca)*95/1000000;
                hand_z= -535+render__sin(ca)*95/1000000;
            }else {
                hand_x=120;hand_y=shoulder_y-145;hand_z= -590;
            }
        }else if pose_charge(p) {
            let t=pose_charge(p);
            let a=t*5400;
            hand_x= -271+render__sin(a)/12000;
            hand_y=shoulder_y-109+t*3+render__cos(a)/16000;
            hand_z= -473-t;
        }else if guarding(p) || parrying(p) || cast_amt {
            hand_x= -334;hand_y=shoulder_y+26;hand_z= -592+ward_flex(p)*143/1000;
        }else if k==PULSE || k==REPLAY || k==ARC {
            hand_x=113;hand_y=shoulder_y-136;hand_z= -652;
        }
        let ex=s*342;let ez=(hand_z+119)/2;
        if sword(k) || k==SPEAR || k==BOW || k==CROSSBOW || cast_amt || (s<0 && (guarding(p) || parrying(p))) {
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
        else if k==FROST && ice_physics && cast_amt {frost_palm(p,hand_x,hand_y,hand_z-65);}
        else if cast_amt && k==CAST_FLAME && !(ice_physics && frozen(p)) {fire_in_hand(hand_x,hand_y+70,hand_z-158,114);}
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
        if load64(p+LEVITATING)>0 {
            lift=160+render__sin((clock_fx*9000+s*90000)%360000)/16000;
            stride=render__cos((clock_fx*7500+s*90000)%360000)/9000;
        }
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
        if ice_physics {rime_needles(p,foot,lift+31,stride-45,s,1);}
        s=s+2;
    }
}
fn wizard(p) {
    if tumbling(p) || fallen(p) {return fallen_wizard(p);}
    let stance=load64(p+STANCE);let bend=0;let tilt=0;
    let x=game_x(p);let y=game_y(p);let z=game_z(p);let yaw=load64(p+YAW);
    if stance==1 {bend=466;}
    bend=bend+vault_stair_bend(p);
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
    if pose_charge(p) {cast_amt=124+pose_charge(p)*6;}
    arms(p,walk,cast_amt);
    if load64(p+BOSS) {
        let j=0;
        while j<6 {
            let a=(clock_fx*1450+j*60000)%360000;
            jewel(render__sin(a)/2200,shoulder_y+730,render__cos(a)/2200,56,141,0x03ffc850);j=j+1;
        }
    }
    bytes_copy(grips+seat(p)*24,point(0,right_x,right_y,right_z),24);
    wizard_holsters_body(p,waist);
    dress(p);
}
fn draw_stowed_gear(p,k,s) {
    if sword(k) {
        let trim=brass;
        if k==METHUSELAH {trim=0x03ff7e2e;}
        rod(0,-560*s/1000,0,0,160*s/1000,0,26*s/1000,32*s/1000,6,lining);
        band(0,160*s/1000,0,24*s/1000,68*s/1000,28*s/1000,brass);
        rod(0,184*s/1000,0,0,340*s/1000,0,22*s/1000,24*s/1000,6,leather);
        jewel(0,355*s/1000,0,28*s/1000,32*s/1000,trim);
    }else if k==SPEAR {
        rod(0,-540*s/1000,0,0,260*s/1000,0,20*s/1000,20*s/1000,6,leather);
        jewel(0,340*s/1000,0,42*s/1000,120*s/1000,light_trim);
    }else if k==PULSE || k==REPLAY || k==ARC {
        rod(0,-240*s/1000,-15*s/1000,0,220*s/1000,15*s/1000,34*s/1000,30*s/1000,6,leather);
        band(0,220*s/1000,15*s/1000,50*s/1000,30*s/1000,30*s/1000,brass);
        jewel(0,40*s/1000,-42*s/1000,26*s/1000,46*s/1000,magic);
    }else if k==BOW {
        rod(0,0,0,0,360*s/1000,95*s/1000,18*s/1000,11*s/1000,6,0x0a925331);
        rod(0,0,0,0,-360*s/1000,95*s/1000,18*s/1000,11*s/1000,6,0x0a925331);
        thread(0,360*s/1000,95*s/1000,0,-360*s/1000,95*s/1000,5,0x08d3b88c);
    }else if k==CROSSBOW {
        rod(0,-240*s/1000,0,0,220*s/1000,0,24*s/1000,20*s/1000,6,0x2556341e);
        rod(-260*s/1000,190*s/1000,0,260*s/1000,190*s/1000,0,15*s/1000,15*s/1000,6,0x099ea8b8);
        thread(-260*s/1000,190*s/1000,0,0,20*s/1000,25*s/1000,5,0x08d3b88c);
        thread(260*s/1000,190*s/1000,0,0,20*s/1000,25*s/1000,5,0x08d3b88c);
        band(-48*s/1000,-35*s/1000,0,20*s/1000,28*s/1000,28*s/1000,brass);
    }else if k==BOMB {
        jewel(0,0,0,68*s/1000,88*s/1000,0x09d06731);
        band(0,-18*s/1000,0,36*s/1000,72*s/1000,72*s/1000,brass);
    }else if k==STAFF {
        let flash=0;
        wand_stick(0,0,0,0,220*s/1000,0,flash,0);
    }else {
        let col=magic;
        if k==CAST_FLAME {col=0x03ff952c;}
        else if k==GRAVITY {col=0x03bd72ff;}
        rod(0,-560*s/1000,0,0,320*s/1000,0,20*s/1000,24*s/1000,6,0x2556341e);
        band(0,-40*s/1000,0,40*s/1000,26*s/1000,26*s/1000,brass);
        band(0,290*s/1000,0,35*s/1000,34*s/1000,34*s/1000,brass);
        jewel(0,390*s/1000,0,44*s/1000,78*s/1000,col);
    }
}
fn wizard_holsters_body(p,waist) {
    let bk=holster_kind(p,HOLSTER_BACK);
    let lk=holster_kind(p,HOLSTER_LEFT);
    let rk=holster_kind(p,HOLSTER_RIGHT);
    if !bk && !lk && !rk {return 0;}
    let sbx=base_x;let sby=base_y;let sbz=base_z;
    let sy_s=yaw_sin;let sy_c=yaw_cos;let st_s=tilt_sin;let st_c=tilt_cos;
    let sr_s=roll_sin;let sr_c=roll_cos;
    let hyaw=angle_toward(yaw_sin,yaw_cos);
    let bp=point(0,0,waist+195,200);let bwx=load64(bp)*2;let bwy=load64(bp+8)*2;let bwz=load64(bp+16)*2;
    let lp=point(0,-215,waist-20,15);let lwx=load64(lp)*2;let lwy=load64(lp+8)*2;let lwz=load64(lp+16)*2;
    let rp=point(0,215,waist-20,15);let rwx=load64(rp)*2;let rwy=load64(rp+8)*2;let rwz=load64(rp+16)*2;
    if bk {
        basis(bwx,bwy,bwz,hyaw,0);roll_sin=669131;roll_cos=743145;
        draw_stowed_gear(p,bk,420);
    }
    if lk {
        basis(lwx,lwy,lwz,hyaw,-35000);roll_sin=150000;roll_cos=988686;
        draw_stowed_gear(p,lk,520);
    }
    if rk {
        basis(rwx,rwy,rwz,hyaw,-35000);roll_sin= -150000;roll_cos=988686;
        draw_stowed_gear(p,rk,520);
    }
    base_x=sbx;base_y=sby;base_z=sbz;
    yaw_sin=sy_s;yaw_cos=sy_c;tilt_sin=st_s;tilt_cos=st_c;roll_sin=sr_s;roll_cos=sr_c;
}
fn wizard_holsters_fp(p,byaw) {
    let bk=holster_kind(p,HOLSTER_BACK);
    let lk=holster_kind(p,HOLSTER_LEFT);
    let rk=holster_kind(p,HOLSTER_RIGHT);
    let hv=holster_hover;
    if !bk && !lk && !rk && hv<0 {return 0;}
    let rx=game_x(p);let ry=view_eye(p);let rz=game_z(p);
    basis(rx,ry,rz,byaw,0);
    let lp=point(0,-215,-385,-245);let lhx=load64(lp)*2;let lhy=load64(lp+8)*2;let lhz=load64(lp+16)*2;
    let rp=point(0,215,-385,-245);let rhx=load64(rp)*2;let rhy=load64(rp+8)*2;let rhz=load64(rp+16)*2;
    let bp=point(0,185,-125,135);let bhx=load64(bp)*2;let bhy=load64(bp+8)*2;let bhz=load64(bp+16)*2;
    if lk {
        basis(lhx,lhy,lhz,byaw,-45000);roll_sin=160000;roll_cos=987118;
        draw_stowed_gear(p,lk,620);
    }
    if rk {
        basis(rhx,rhy,rhz,byaw,-45000);roll_sin= -160000;roll_cos=987118;
        draw_stowed_gear(p,rk,620);
    }
    if bk {
        basis(bhx,bhy,bhz,byaw,0);roll_sin=642788;roll_cos=766044;
        draw_stowed_gear(p,bk,520);
    }
    if hv==HOLSTER_LEFT {
        basis(lhx,lhy,lhz,byaw,0);
        band(0,-18,0,36,88,88,0x0366edff);jewel(0,0,0,28,44,0x0366edff);
    }else if hv==HOLSTER_RIGHT {
        basis(rhx,rhy,rhz,byaw,0);
        band(0,-18,0,36,88,88,0x03ffd25a);jewel(0,0,0,28,44,0x03ffd25a);
    }else if hv==HOLSTER_BACK {
        basis(bhx,bhy,bhz,byaw,0);
        band(0,-18,0,36,88,88,0x03ffd25a);jewel(0,0,0,28,44,0x03ffd25a);
    }
}
fn vr_bone(joints,a,b,col) {
    let ja=joints+a*32;let jb=joints+b*32;
    let ra=load64(ja+24);let rb=load64(jb+24);
    if !ra || !rb {return 0;}
    if ra<7 {ra=7;}else if ra>22 {ra=22;}
    if rb<7 {rb=7;}else if rb>22 {rb=22;}
    rod(load64(ja),load64(ja+8),load64(ja+16),load64(jb),load64(jb+8),load64(jb+16),ra,rb,6,col);
}
// Two-link elbow solve in tracking space. The elbow bends down and out
// from the shoulder even as a high backhand crosses the player's face.
// Beyond normal reach keep the tracked wrist exactly on the hilt.
fn tracked_sleeve(s,x,y,z) {
    let ax=225*s;let ay=shoulder_y-36;let az=4;
    let dx=x-ax;let dy=y-ay;let dz=z-az;
    let d2=as_max(1,dx*dx+dy*dy+dz*dz);
    let u=as_clamp(500+(350*350-320*320)*500/d2,500,700);
    let bend=render_root(as_max(30*30,350*350-u*u*d2/1000000));
    let px=s*760;let py= -1000;let pz=460;
    let proj=(px*dx+py*dy+pz*dz)*1000/d2;
    px=px-proj*dx/1000;py=py-proj*dy/1000;pz=pz-proj*dz/1000;
    let length=as_max(1,render_root(px*px+py*py+pz*pz));
    gauntlet(s,ax+dx*u/1000+px*bend/length,ay+dy*u/1000+py*bend/length,
        az+dz*u/1000+pz*bend/length,x,y,z);
}
fn vr_skeleton_hand(p,h,side) {
    let joints=vr_hand_joints+h*VR_HAND_JOINTS*32;
    let wrist=joints+VR_JOINT_WRIST*32;
    let wx=load64(wrist);let wy=load64(wrist+8);let wz=load64(wrist+16);
    if !load64(wrist+24) {
        let hp=vr_hand_pos+h*24;
        wx=load64(hp);wy=load64(hp+8)-60;wz=load64(hp+16)+55;
    }
    tracked_sleeve(side,wx,wy,wz);
    // Palm and metacarpals.
    vr_bone(joints,1,0,leather);
    vr_bone(joints,1,2,leather);vr_bone(joints,1,6,leather);vr_bone(joints,1,11,leather);
    vr_bone(joints,1,16,leather);vr_bone(joints,1,21,leather);
    vr_bone(joints,7,12,brass);vr_bone(joints,12,17,brass);vr_bone(joints,17,22,brass);
    // Articulated fingers (thumb, index, middle, ring, little).
    let skin=0x26c58760;
    vr_bone(joints,2,3,skin);vr_bone(joints,3,4,skin);vr_bone(joints,4,5,skin);
    vr_bone(joints,6,7,skin);vr_bone(joints,7,8,skin);vr_bone(joints,8,9,skin);vr_bone(joints,9,10,skin);
    vr_bone(joints,11,12,skin);vr_bone(joints,12,13,skin);vr_bone(joints,13,14,skin);vr_bone(joints,14,15,skin);
    vr_bone(joints,16,17,skin);vr_bone(joints,17,18,skin);vr_bone(joints,18,19,skin);vr_bone(joints,19,20,skin);
    vr_bone(joints,21,22,skin);vr_bone(joints,22,23,skin);vr_bone(joints,23,24,skin);vr_bone(joints,24,25,skin);

    let g=vr_hand_gest+h*32;
    let flags=load64(g);let pinch=load64(g+8);
    let tt=joints+VR_JOINT_THUMB_TIP*32;let it=joints+VR_JOINT_INDEX_TIP*32;
    if pinch>450 && load64(tt+24) && load64(it+24) && !(vr_bow_active && ability(p)==BOW) {
        jewel((load64(tt)+load64(it))/2,(load64(tt+8)+load64(it+8))/2,(load64(tt+16)+load64(it+16))/2,
            16+pinch/45,28+pinch/35,magic);
    }
    if h==0 && !vr_bow_active && ((flags&VR_GESTURE_GRAB) || guarding(p) || parrying(p)) {
        let palm=joints+VR_JOINT_PALM*32;
        if load64(palm+24) {
            jewel(load64(palm),load64(palm+8)+10,load64(palm+16)-38,48,74,0x0366edff);
        }
    }
}
fn wizard_vr_hands(p) {
    let k=ability(p);
    let rx=game_x(p);let ry=eye(p);let rz=game_z(p);
    let byaw=vr_playspace_yaw;
    if !byaw && !vr_has_head && !vr_session {byaw=load64(p+YAW);}
    basis(rx,ry,rz,byaw,0);
    palette(p);ghost=load64(p+HIDDEN);shoulder_y= -260;body_turn=0;
    wizard_holsters_fp(p,byaw);
    basis(rx,ry,rz,byaw,0);
    let cast_amt=as_min(12,load64(p+CAST))*55;
    if actor_fire_ticks(seat(p)) {cast_amt=95+actor_fire_ticks(seat(p))*4;}

    let lm=vr_hand_mode(0);
    if lm==2 {
        vr_skeleton_hand(p,0,-1);
    }else if lm==1 {
        let lp=vr_hand_pos;
        let lx=load64(lp);let ly=load64(lp+8);let lz=load64(lp+16);
        tracked_sleeve(-1,lx,ly,lz);
        glove(-1,lx,ly,lz);
        if guarding(p) || parrying(p) {jewel(lx,ly+10,lz-40,48,74,0x0366edff);}
    }

    let rm=vr_hand_mode(1);
    if rm==2 {
        vr_skeleton_hand(p,1,1);
    }else if rm==1 {
        let rp=vr_hand_pos+24;
        let hx=load64(rp);let hy=load64(rp+8);let hz=load64(rp+16);
        tracked_sleeve(1,hx,hy,hz);
        glove(1,hx,hy,hz);
    }

    if k==BOW && lm>0 && rm>0 {
        let fh=vr_bow_front_hand;
        if !vr_bow_active {
            let lz=load64(vr_hand_pos+16);let rz=load64(vr_hand_pos+40);
            if lz<rz-60 {fh=0;}else {fh=1;}
        }
        let fp=vr_hand_pos+fh*24;
        let wp=point(0,load64(fp),load64(fp+8),load64(fp+16));
        let wx=load64(wp)*2;let wy=load64(wp+8)*2;let wz=load64(wp+16)*2;
        bytes_copy(grips+seat(p)*24,wp,24);
        let hyaw=load64(p+YAW);let hpitch=load64(p+PITCH);
        if vr_bow_active && (vr_bow_aim_x || vr_bow_aim_y || vr_bow_aim_z) {
            let hh=as_max(1,render_root(vr_bow_aim_x*vr_bow_aim_x+vr_bow_aim_z*vr_bow_aim_z));
            hyaw=(byaw+angle_toward(vr_bow_aim_x,-vr_bow_aim_z)+360000)%360000;
            hpitch=angle_toward(vr_bow_aim_y,hh);
        }else {
            let fb=vr_hand_basis+fh*72;
            let fx=load64(fb);let fy=load64(fb+8);let fz=load64(fb+16);
            if fx || fy || fz {
                let hh=as_max(1,render_root(fx*fx+fz*fz));
                hyaw=(byaw+angle_toward(fx,-fz)+360000)%360000;
                hpitch=angle_toward(fy,hh);
            }
        }
        basis(wx,wy,wz,hyaw,-hpitch);
        handheld(p,BOW,0,0,0,cast_amt);
        if !vr_bow_active && load64(hand(p)+AMMO)>0 {jewel(0,0,199,14,18,0x03ffd25a);}
    }else if rm>0 {
        let rp=vr_hand_pos+24;
        let hx=load64(rp);let hy=load64(rp+8);let hz=load64(rp+16);
        let wp=point(0,hx,hy,hz);
        let wx=load64(wp)*2;let wy=load64(wp+8)*2;let wz=load64(wp+16)*2;
        bytes_copy(grips+seat(p)*24,wp,24);
        let rb=vr_hand_basis+72;
        let fx=load64(rb);let fy=load64(rb+8);let fz=load64(rb+16);
        let hyaw=load64(p+YAW);let hpitch=load64(p+PITCH);
        if k==CROSSBOW && vr_bow_aim_set && (vr_bow_aim_x || vr_bow_aim_y || vr_bow_aim_z) {
            let hh=as_max(1,render_root(vr_bow_aim_x*vr_bow_aim_x+vr_bow_aim_z*vr_bow_aim_z));
            hyaw=(byaw+angle_toward(vr_bow_aim_x,-vr_bow_aim_z)+360000)%360000;
            hpitch=angle_toward(vr_bow_aim_y,hh);
        }else if fx || fy || fz {
            let hh=as_max(1,render_root(fx*fx+fz*fz));
            hyaw=(byaw+angle_toward(fx,-fz)+360000)%360000;
            hpitch=angle_toward(fy,hh);
        }
        basis(wx,wy,wz,hyaw,-hpitch);
        if sword(k) || k==PULSE || k==REPLAY || k==ARC {return 1;}
        if k==STAFF {
            if display_hand(p) {
                let sbx=base_x;let sby=base_y;let sbz=base_z;
                let sys=yaw_sin;let syc=yaw_cos;let sts=tilt_sin;let stc=tilt_cos;
                let srs=roll_sin;let src=roll_cos;
                let wb=drawn_blade(p);
                let flash=as_clamp((load64(p+CAST)-7)*200,0,1000);
                let deflect=0;
                if load64(p+WAND_FLICK)>0 {
                    deflect=as_clamp(load64(p+WAND_FLICK)*110,0,1000);
                    if load64(p+WAND_FLICK)>=4 && load64(p+WAND_FLICK_POWER)>=2 {deflect=1000;}
                }
                basis(0,0,0,0,0);
                wand_stick(game_x(wb),game_y(wb),game_z(wb),
                    game_x(wb+B_TIP)-game_x(wb),game_y(wb+B_TIP)-game_y(wb),game_z(wb+B_TIP)-game_z(wb),
                    flash,deflect);
                base_x=sbx;base_y=sby;base_z=sbz;
                yaw_sin=sys;yaw_cos=syc;tilt_sin=sts;tilt_cos=stc;
                roll_sin=srs;roll_cos=src;
            }else {
                let flash=as_clamp((load64(p+CAST)-7)*200,0,1000);
                let deflect=0;if load64(p+WAND_FLICK)>0 {deflect=as_clamp(load64(p+WAND_FLICK)*110,0,1000);}
                wand_stick(0,0,0,0,0,-220,flash,deflect);
            }
        }else if k==SPEAR || k==BOW || k==CROSSBOW || k==BOMB {handheld(p,k,0,0,0,cast_amt);}
        else {handheld(p,k,-45,-460,20,cast_amt);}
        if k==CROSSBOW && load64(p+CHARGE)<60 && load64(hand(p)+AMMO)>0 {
            band(-108,6,-160,22,58,58,0x03ffd25a);
        }
    }
    return 1;
}
fn wizard_viewmodel(p) {
    let k=ability(p);
    if sword(k) || k==SPEAR {set_weapon_pose(p);}
    if vr_hand_mode_l || vr_hand_mode_r {return wizard_vr_hands(p);}
    let walk=0;
    if (load64(p+HELD)&15) && game_grounded(p) {walk=render__sin(load64(p+WALK))/6000;}
    let bob_x=walk/4;let bob_y=game_abs(walk)/3;
    let cast_amt=as_min(12,load64(p+CAST))*55;
    if ice_physics && frozen(p) {cast_amt=as_min(12,load64(p+ICE_CAST))*55;}
    let charge_pose=pose_charge(p);
    if charge_pose {cast_amt=95+charge_pose*4;}
    let rx=game_x(p);let ry=view_eye(p);let rz=game_z(p);
    basis(rx,ry,rz,load64(p+YAW),-load64(p+PITCH));
    palette(p);ghost=load64(p+HIDDEN);
    shoulder_y= -260;body_turn=0;
    wizard_holsters_fp(p,load64(p+YAW));
    basis(rx,ry,rz,load64(p+YAW),-load64(p+PITCH));

    let hx=295+bob_x;let hy= -270+bob_y+cast_amt/4;let hz= -470-cast_amt/3;
    if sword(k) {
        let g=grip_local(local_points,drawn_blade(p));
        let sx=game_x(g);let sy=game_y(g);let sz=game_z(g);
        gauntlet(1,290,-380,-190,sx,sy,sz);
        glove(1,sx,sy,sz);
        bytes_copy(grips+seat(p)*24,point(0,sx,sy,sz),24);
    }else if k==SPEAR {
        let g=grip_local(local_points,drawn_blade(p));
        let sx=game_x(g);let sy=game_y(g);let sz=game_z(g);
        gauntlet(1,290,-380,-190,sx,sy,sz);
        glove(1,sx,sy,sz);
        handheld(p,k,sx,sy,sz,cast_amt);
        bytes_copy(grips+seat(p)*24,point(0,sx,sy,sz),24);
    }else if k==PULSE || k==REPLAY || k==ARC {
        hx=245+bob_x;hy= -180+bob_y;hz= -460-cast_amt/4;
        gauntlet(1,290,-360,-180,hx,hy-40,hz+40);
        glove(1,hx,hy-40,hz+40);
        bytes_copy(grips+seat(p)*24,point(0,hx,hy,hz),24);
    }else if k==BOW {
        hx=275+bob_x;hy= -170+bob_y;hz= -520;
        gauntlet(1,290,-360,-180,hx,hy,hz);
        glove(1,hx,hy,hz);
        handheld(p,k,hx,hy,hz,cast_amt);
        bytes_copy(grips+seat(p)*24,point(0,hx,hy,hz),24);
    }else if k==CROSSBOW {
        hx=185+bob_x;hy= -215+bob_y;hz= -390;
        gauntlet(1,290,-360,-180,hx,hy,hz);
        glove(1,hx,hy,hz);
        handheld(p,k,hx,hy,hz,cast_amt);
        bytes_copy(grips+seat(p)*24,point(0,hx,hy,hz),24);
    }else if k==STAFF {
        let flick=load64(p+WAND_FLICK);
        let flash=as_clamp((load64(p+CAST)-7)*200,0,1000);
        let deflect=0;
        if flick>0 {
            deflect=as_clamp(flick*110,0,1000);
            if flick>=4 && load64(p+WAND_FLICK_POWER)>=2 {deflect=1000;}
        }
        if display_hand(p) {
            let b=drawn_blade(p);
            let g=grip_local(local_points,b);
            let sx=game_x(g);let sy=game_y(g);let sz=game_z(g);
            gauntlet(1,290,-380,-180,sx,sy,sz);
            glove(1,sx,sy,sz);
            let tip=grip_local(local_points,b+B_TIP);
            wand_stick(sx,sy,sz,game_x(tip)-sx,game_y(tip)-sy,game_z(tip)-sz,flash,deflect);
            bytes_copy(grips+seat(p)*24,point(0,sx,sy,sz),24);
        }else {
            hx=240+bob_x;hy= -210+bob_y+cast_amt/6;hz= -420-cast_amt/5;
            if flick>0 {
                let swp=render__sin(flick*40000);
                hx=hx-swp*85/1000000;hy=hy+swp*45/1000000;
            }
            gauntlet(1,290,-380,-180,hx,hy,hz);
            glove(1,hx,hy,hz);
            let wdx= -55;let wdy=115;let wdz= -179;
            if flick>0 {wdx=wdx-render__sin(flick*40000)*110/1000000;wdy=wdy+40;}
            let wlen=as_max(1,render_root(dist2(wdx,wdz)+wdy*wdy));
            wand_stick(hx,hy,hz,wdx*220/wlen,wdy*220/wlen,wdz*220/wlen,flash,deflect);
            bytes_copy(grips+seat(p)*24,point(0,hx,hy,hz),24);
        }
    }else if k==BOMB {
        hx=275+bob_x;hy= -220+bob_y+cast_amt/4;hz= -490-cast_amt/3;
        gauntlet(1,290,-380,-180,hx,hy,hz);
        glove(1,hx,hy,hz);
        handheld(p,k,hx,hy,hz,cast_amt);
        bytes_copy(grips+seat(p)*24,point(0,hx,hy,hz),24);
    }else {
        hx=265+bob_x;hy= -255+bob_y+cast_amt/5;hz= -485-cast_amt/4;
        gauntlet(1,285,-380,-180,hx,hy,hz);
        glove(1,hx,hy,hz);
        handheld(p,k,hx+30,hy-595,hz-45,cast_amt);
        bytes_copy(grips+seat(p)*24,point(0,hx,hy,hz),24);
    }
    if k==CROSSBOW || guarding(p) || parrying(p) || charge_pose || cast_amt {
        let lx= -275;let ly= -220+bob_y;let lz= -490;
        if charge_pose {
            lx= -250;ly= -205+charge_pose*2;lz= -510-charge_pose;
            if !frozen(p) {fire_in_hand(lx,ly+65,lz-85,73);}
        }else if guarding(p) || parrying(p) {
            lx= -245;ly= -155;lz= -520;
        }else if k==CROSSBOW {
            if (load64(p+HELD)&ALT) && load64(p+CHARGE)<60 {
                let ca=(load64(p+CHARGE)*12000)%360000;
                lx=hx-142;ly=hy+6+render__cos(ca)*95/1000000;
                lz=hz-160+render__sin(ca)*95/1000000;
            }else {
                lx=hx-65;ly=hy-35;lz=hz-330;
            }
        }
        gauntlet(-1,-285,-380,-180,lx,ly,lz);
        glove(-1,lx,ly,lz);
        if k==FROST && ice_physics && cast_amt {frost_palm(p,lx,ly,lz-55);}
    }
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
    return (living(p) || (fallen(p) && fall_fade(p)<1000)) &&
        !(load64(p+HIDDEN) && p!=self()) && !(p==observed && hide_body);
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
    if ice_physics && chill(p) {
        render_float(record+92,seat(p)+2,1);render_float(record+172,seat(p)+2,1);
    }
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
