import "geometry.flex";

// The robe is built over the same moving shoulders, pelvis and feet used
// by the gloves and gear. Cloth strips trail the body in its local frame.
global cloth=0;
global lining=0;
global mantle=0;
global light_trim=0;
global magic=0;
global brass=0x09ecad51;
global leather=0x08302036;
global hem_sway=0;
global hem_lift=0;
global shoulder_y=0;
global right_x=0;
global right_y=0;
global right_z=0;
fn palette(p) {
    cloth=0x08353784;lining=0x08182352;mantle=0x084f69bb;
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
    if load64(p+ROBE)==CLOAK {mantle=0x08624482;cloth=0x08413263;}
    if load64(p+ROBE)==PLATE {mantle=0x095b7395;cloth=0x083d446e;}
}
fn drape_x(i,t) {
    return (i-4)*(252+139*t/1000)/4+hem_sway*t/1000;
}
fn drape_y(i,t) {
    let edge=game_abs(i-4);
    return shoulder_y+18-(1220-hem_lift-edge*35)*t/1000-i%2*13*t/1000;
}
fn drape_z(i,t) {
    return 222-(i-4)*(i-4)*6+(170+hem_lift)*t/1000+
        render__sin((i*104000+clock_fx*3400+t*140)%360000)*(16+t/38)/1000000;
}
fn drape_point(j,i,t) {return point(j,drape_x(i,t),drape_y(i,t),drape_z(i,t));}
fn cloak() {
    let i=0;
    while i<8 {
        let t=0;
        while t<1000 {
            let b=t+240;
            if t==960 {b=1000;}
            let col=cloth;
            if i==0 || i==7 {col=lining;}
            if t==960 {col=brass;}
            face(drape_point(0,i,t),drape_point(1,i,b),drape_point(2,i+1,b),drape_point(3,i+1,t),col);
            if i==1 || i==7 {
                thread(drape_x(i,t),drape_y(i,t),drape_z(i,t)+6,drape_x(i,b),drape_y(i,b),drape_z(i,b)+6,8,brass);
            }
            t=b;
        }
        i=i+1;
    }
    // Eight-pointed inlay suspended between the two clasps.
    let x=hem_sway/3;let y=shoulder_y-378;let z=328+hem_lift/3;
    halo(x,y,z,131,144,10,0,brass);
    i=0;
    while i<8 {
        let a=i*45000;let r=162;
        if i%2 {r=93;}
        let u=x+render__sin(a)*r/1000000;let v=y+render__cos(a)*r*14/10000000;
        let dx=render__cos(a)*28/1000000;let dy= -render__sin(a)*28/1000000;
        plane(x-dx,y-dy,z+6,u,v,z+6,x+dx,y+dy,z+6,x,y,z+22,brass);
        i=i+1;
    }
    jewel(x,y,z+23,37,67,magic);
    jewel(x,y-288,z+76,13,35,light_trim);
}
fn hat(p,y) {
    let h=y+316;
    // Mask, hood, illuminated eyes and turned-up scarf.
    loft(0,y,-32,145,140,0,y+225,-40,199,179,12,lining);
    loft(0,y+34,-76,126,133,0,y+280,-70,151,170,10,0x0815122b);
    loft(0,y+160,-9,195,186,0,h+25,-20,187,172,12,cloth);
    let s= -1;
    while s<=1 {
        jewel(65*s,y+155,-228,17,31,magic);
        rod(128*s,y+179,-145,147*s,y+24,-145,32,14,6,brass);
        s=s+2;
    }
    loft(0,y-18,0,228,207,0,y+58,-25,220,210,12,mantle);
    loft(0,y+42,-20,219,207,0,y+62,-23,225,211,12,brass);
    if load64(p+HELMET) {
        loft(0,h-146,-20,222,230,0,h,-20,205,206,12,0x0998a5c8);
        loft(0,h,-20,207,207,0,h+125,-20,0,0,12,0x09656e92);
        band(0,h-146,-20,24,230,238,brass);
        jewel(0,h-104,-250,38,70,magic);
        return 0;
    }
    // A broad, slightly tilted brim, bent tip and brass moon on the hatband.
    h=h-68;
    loft(12,h,5,493,415,0,h+44,0,237,222,16,cloth);
    loft(0,h+15,0,191,186,12,h-18,5,493,415,16,lining);
    loft(12,h-18,5,493,415,12,h+2,5,495,417,16,brass);
    loft(0,h+44,0,243,226,-20,h+183,14,193,188,12,cloth);
    loft(-20,h+183,14,194,188,8,h+354,44,114,126,12,cloth);
    loft(8,h+354,44,114,126,94,h+463,65,58,66,10,cloth);
    loft(94,h+463,65,58,66,235,h+426,66,0,0,10,mantle);
    loft(-2,h+61,0,245,230,-15,h+136,10,219,209,12,leather);
    loft(-2,h+56,0,246,231,-3,h+74,2,245,231,12,brass);
    loft(-15,h+124,9,227,217,-17,h+143,13,221,211,12,brass);
    loft(-2,h+289,30,154,158,4,h+307,34,144,152,12,light_trim);
    jewel(216,h+401,68,31,56,magic);
    jewel(-6,h+104,235,48,57,brass);jewel(-6,h+104,266,25,32,magic);
    jewel(-6,h+104,-219,48,57,brass);jewel(-6,h+104,-250,25,32,magic);
}
fn staff(x,y,z,cast_amt,color) {
    let u=x+132;let v=y+802-cast_amt/5;let w=z-112-cast_amt/2;
    rod(x-104,y-872,z+96,u,v,w,25,34,8,0x08583535);
    rod(x-105,y-876,z+96,x-93,y-800,z+89,16,30,8,brass);
    rod(x+20,y+94,z-16,u,v,w,30,34,8,brass);
    rod(x+39,y+237,z-36,u,v-120,w+14,38,31,8,leather);
    let s= -1;
    while s<=1 {
        rod(u,v-82,w,u+154*s,v+128,w,44,22,6,brass);
        rod(u+154*s,v+128,w,u+91*s,v+276,w,24,5,6,brass);
        s=s+2;
    }
    halo(u,v+171,w,145,165,11,0,brass);
    jewel(u,v+171,w,83,145,0x06000000|(color&0xffffff));
    jewel(u,v+171,w+65,43,91,color);
    jewel(u,v+171,w-65,43,91,color);
    let j=0;
    while j<5 {
        let a=(clock_fx*5200+j*72000)%360000;
        jewel(u+render__sin(a)/5800,v+168+render__cos(a)/4900,w+render__cos(a)/7100,13,26,color);
        j=j+1;
    }
}
fn handheld(p,k,x,y,z,cast_amt) {
    if k==KATANA || k==METHUSELAH || k==PULSE || k==ARC || k==REPLAY || k==GRAV_GUN {return 0;}
    if k==SPEAR {
        let tip= -load64(p+SWING)*6;
        rod(x,y-155,z+948,x,y+241,z-1410+tip,24,24,7,leather);
        rod(x,y+241,z-1410+tip,x,y+319,z-1850+tip,81,1,7,light_trim);return 1;
    }
    if k==BOMB {jewel(x,y+64,z,100,132,0x09d06731);return 1;}
    if k==BOW {
        let i= -1;
        while i<=1 {
            rod(x,y,z,x,y+i*479,z+72,27,42,6,brass);
            rod(x,y+i*479,z+72,x,y+i*732,z+284,42,5,6,leather);
            thread(x,y+i*732,z+284,x,y,z+284+load64(p+CHARGE)*4,6,magic);
            i=i+2;
        }
        return 1;
    }
    let glow=magic;
    if k==CAST_FLAME {glow=0x03ff952c;}
    if k==LASSO {glow=0x03ffe990;}
    if k==GRAVITY || k==VEIL {glow=0x03f183ff;}
    staff(x,y,z,cast_amt,glow);
}
fn arms(p,walk,cast_amt) {
    let s= -1;let k=ability(p);
    while s<=1 {
        let elbow=shoulder_y-273;let reach= -148-s*walk/3;
        let hand_y=elbow-107;let hand_z=reach-179;let hand_x=405*s;
        if s>0 {
            hand_y=shoulder_y-271+cast_amt/4;hand_z= -273-cast_amt/3;
            if k==PULSE || k==REPLAY || k==GRAV_GUN || k==ARC {
                hand_x=265;hand_y=shoulder_y-88;hand_z= -354;
            }
            if load64(p+SWING) {
                let swing=render__sin((load64(p+SWING)-7)*9000);
                hand_x=104+swing/3000;hand_z= -515;hand_y=shoulder_y-73+swing/4100;
            }
            right_x=hand_x;right_y=hand_y;right_z=hand_z;
        }else if guarding(p) || parrying(p) || cast_amt {
            hand_x= -334;hand_y=shoulder_y+26;hand_z= -592;
        }else if k==PULSE || k==REPLAY || k==GRAV_GUN || k==ARC {
            hand_x=113;hand_y=shoulder_y-136;hand_z= -652;
        }
        let ex=s*391;let ez=(hand_z+119)/2;
        rod(258*s,shoulder_y-36,4,ex,elbow,ez,139,92,8,cloth);
        rod(ex,elbow,ez,hand_x,hand_y,hand_z,95,118,8,mantle);
        rod((hand_x+ex)/2,(hand_y+elbow)/2,(hand_z+ez)/2,hand_x,hand_y,hand_z,116,124,8,lining);
        rod((hand_x*4+ex)/5,(hand_y*4+elbow)/5,(hand_z*4+ez)/5,hand_x,hand_y,hand_z,124,124,8,brass);
        jewel(hand_x,hand_y,hand_z-36,91,105,leather);
        loft(s*286,shoulder_y-131,0,168,180,s*248,shoulder_y+36,0,95,136,9,mantle);
        band(s*284,shoulder_y-140,0,22,170,182,brass);
        loft(s*248,shoulder_y+36,0,95,136,s*230,shoulder_y+84,0,0,0,9,light_trim);
        if s>0 {handheld(p,k,hand_x,hand_y,hand_z,cast_amt);}
        else if cast_amt && k==CAST_FLAME {jewel(hand_x,hand_y+70,hand_z-158,92,172,0x03ff8132);}
        s=s+2;
    }
}
fn legs(p,walk,bend) {
    let s= -1;
    while s<=1 {
        let stride=walk*s;let lift=as_max(0,render__cos(load64(p+WALK))*s/6400);
        if !walk {lift=0;}
        if !game_grounded(p) {lift=125+s*65;stride=s*153;}
        let hip=899-bend;let knee=461-bend/2+lift/2;
        let mid=stride/2-89-bend/2;
        rod(145*s,hip,0,157*s,knee,mid,116,98,8,lining);
        rod(157*s,knee,mid,169*s,lift+130,stride,93,76,8,leather);
        rod(157*s,knee,mid,161*s,knee-55,mid,109,108,8,brass);
        loft(169*s,lift+5,stride-47,99,176,168*s,lift+148,stride-3,93,122,8,leather);
        loft(169*s,lift+5,stride-47,99,176,169*s,lift+6,stride-47,0,0,8,lining);
        s=s+2;
    }
}
fn wizard(p) {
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
    let phase=(clock_fx*1550+seat(p)*31000)%360000;
    shoulder_y=1398-bend+render__sin(phase)/62000+game_abs(walk)/8;
    hem_sway=render__sin(phase)/21000-walk/4;
    hem_lift=bend/3+game_abs(walk)/3;
    if !game_grounded(p) {hem_lift=235;}
    let waist=901-bend;
    legs(p,walk,bend);
    loft(0,270-bend/2,36,365,301,0,waist,0,214,177,14,cloth);
    band(0,254-bend/2,36,30,368,303,brass);
    loft(0,waist,0,212,177,0,shoulder_y,0,303,190,12,mantle);
    loft(0,shoulder_y,0,303,190,0,shoulder_y+64,0,130,130,12,lining);
    band(0,waist-33,0,110,239,197,leather);
    band(0,waist-31,0,16,242,199,brass);
    jewel(0,waist+26,-199,65,68,brass);
    jewel(0,waist+26,-249,30,37,magic);
    thread(-195,shoulder_y,-157,157,waist+71,-153,37,leather);
    jewel(-230,waist-11,-83,85,113,0x08683c40);
    jewel(233,waist-11,-111,48,81,magic);
    cloak();
    arms(p,walk,as_min(12,load64(p+CAST))*75);
    hat(p,shoulder_y);
    if load64(p+BOSS) {
        let j=0;
        while j<6 {
            let a=(clock_fx*1450+j*60000)%360000;
            jewel(render__sin(a)/2200,shoulder_y+730,render__cos(a)/2200,56,141,0x03ffc850);j=j+1;
        }
    }
    bytes_copy(grips+seat(p)*24,point(0,right_x,right_y,right_z),24);
}
