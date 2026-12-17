import "geometry.flex";

// The Hollow King. One articulated frame in millimetres, facing local -Z.
// Basalt, horn and the fissures in the hollow shell use distinct materials.
global basalt=0x2e252435;
global obsidian=0x2e151522;
global flint=0x2e49485f;
global antler=0x2fbda17e;
global enamel=0x2ffce6b8;
global old_gold=0x09996432;
global hot_gold=0x09ecad50;
global lava=0x30ff4512;
global coal=0x30ff9a32;

// Rounded cross sections blend into the sharp edges of the armour.
fn carapace(x,y,z,rx,ry,rz,c) {
    let a=rx*68/100;let b=rz*68/100;let h=ry*72/100;
    loft(x,y-ry,z,0,0,x,y-h,z,a,b,12,c);
    loft(x,y-h,z,a,b,x,y,z,rx,rz,12,c);
    loft(x,y,z,rx,rz,x,y+h,z,a,b,12,c);
    loft(x,y+h,z,a,b,x,y+ry,z,0,0,12,c);
}
// A swept crown of split, recurved horns. The roots have iron collars.
fn king_horn(s) {
    rod(620*s,297,80,1300*s,635,140,432,405,12,obsidian);
    rod(1090*s,520,113,1190*s,578,120,437,428,12,old_gold);
    rod(1190*s,578,120,1230*s,600,128,430,422,12,coal);
    carapace(1290*s,650,138,398,405,396,basalt);
    rod(1270*s,600,137,1870*s,1020,246,403,334,12,basalt);
    rod(1550*s,796,193,1660*s,878,210,384,369,12,hot_gold);
    carapace(1852*s,1010,235,350,367,349,basalt);
    rod(1840*s,995,237,2120*s,1730,120,345,239,11,flint);
    rod(1940*s,1260,193,1980*s,1366,178,327,311,11,old_gold);
    rod(2022*s,1468,174,2033*s,1510,166,286,277,11,lava);
    carapace(2111*s,1710,120,243,256,236,flint);
    rod(2114*s,1709,125,2030*s,2325,-242,243,141,10,antler);
    rod(2032*s,2285,-231,1610*s,2940,-742,149,2,10,enamel);
    // Short curved prong inside the taller horn.
    rod(1683*s,953,123,1362*s,1607,-175,191,104,8,basalt);
    rod(1362*s,1579,-151,1433*s,2046,-457,111,0,8,antler);
}
fn king_mask(open) {
    carapace(0,39,0,970,1114,915,obsidian);
    carapace(0,-333,-538,660,700,479,0x2e100b15);
    // A red-hot throat opens between two rows of uneven fangs.
    let low= -636-open;
    carapace(0,low,-767,495,open+128,212,lava);
    carapace(0,low,-863,469,open+71,195,0x2e150b14);
    loft(0,low-439,-625,213,220,0,low-84,-733,627,443,10,basalt);
    loft(0,low-84,-733,627,443,0,low+54,-674,565,425,10,flint);
    rod(0,low-39,-1112,0,low-656,-877,132,0,6,old_gold);
    let s= -1;
    while s<=1 {
        king_horn(s);
        // Strakes sweep back from the temple. The two ivory halves of
        // the face leave an opening around each ember eye.
        rod(s*743,92,87,s*1571,220,513,288,4,8,flint);
        rod(s*805,-220,83,s*1480,-391,435,241,0,7,basalt);
        rod(s*843,-488,174,s*1140,-960,205,202,0,7,old_gold);
        rod(s*476,337,-541,s*787,1320,-70,350,0,8,old_gold);
        rod(s*598,639,-498,s*748,1270,-145,157,4,7,hot_gold);
        // Hooked orbital ridges, slitted eyes and cheekbones.
        rod(s*81,131,-896,s*739,517,-666,199,230,8,antler);
        rod(s*677,459,-705,s*1013,823,-365,218,10,8,enamel);
        rod(s*109,51,-1058,s*825,492,-812,86,52,7,enamel);
        rod(s*122,-51,-942,s*730,188,-775,48,135,9,lava);
        rod(s*207,-52,-991,s*603,108,-912,19,64,7,0x30fff59c);
        rod(s*649,237,-621,s*751,-268,-591,209,192,9,antler);
        rod(s*803,-157,-605,s*238,-389,-1036,192,102,8,enamel);
        rod(s*809,-184,-630,s*724,-736,-514,174,33,7,antler);
        rod(s*290,-368,-958,s*614,-244,-846,103,116,8,antler);
        rod(s*179,-320,-1004,s*600,-627,-969,144,65,6,antler);
        // Tusks curve out from the jaw past the corners of the eyes.
        rod(s*470,low-147,-849,s*681,low+250,-1130,162,119,9,antler);
        rod(s*676,low+231,-1118,s*777,low+693,-1377,121,3,9,enamel);
        let j=0;
        while j<4 {
            let tx=s*(61+117*j);
            rod(tx,-425-j*33,-1070+j*9,tx+s*18,-601-84*(j%2)-j*38,-1110,81,1,6,enamel);
            rod(tx,low-74,-1070+j*14,tx-s*20,low+90+64*(j%2),-1128,71,1,6,antler);
            j=j+1;
        }
        rod(92*s,177,-938,405*s,913,-512,129,122,8,flint);
        rod(405*s,913,-512,661*s,1751,-364,135,0,7,basalt);
        thread(89*s,155,-1052,422*s,934,-618,27,hot_gold);
        s=s+2;
    }
    // A central blade splits the mask from the brow down to the teeth.
    rod(0,-319,-1013,0,348,-926,68,192,6,antler);
    rod(0,348,-926,0,1192,-557,192,272,7,basalt);
    rod(0,1094,-601,0,2023,-679,260,5,7,flint);
    jewel(0,643,-1119,109,348,coal);
    jewel(0,649,-1205,39,206,enamel);
}
fn king_leg(s,bend) {
    let x=s*1660;let z=s*312;
    let knee_z=z-598-bend*3/4;let hip=3590-bend;
    // The heels stay planted as the King drives his knees forward.
    loft(x,42,z-336,778,1077,x,435,z-170,703,853,10,basalt);
    loft(x,435,z-170,703,853,x,993,z,439,401,10,obsidian);
    let toe= -1;
    while toe<=1 {
        rod(x+toe*357,342,z-748,x+toe*515,0,z-1676+game_abs(toe)*177,226,6,8,antler);
        toe=toe+1;
    }
    let k=2036-bend/3;
    rod(x,545,z,s*1520,k,knee_z,392,527,10,obsidian);
    rod(x,821,z-153,s*1517,k-172,knee_z-100,472,617,10,flint);
    band(x,655,z,203,610,645,old_gold);
    band(x,693,z,55,619,654,lava);
    rod(s*1520,k,knee_z,s*750,hip,0,510,681,12,basalt);
    carapace(s*1510,k,knee_z-240,639,688,525,basalt);
    rod(s*1510,k-430,knee_z-548,s*1550,k+465,knee_z-599,201,275,6,old_gold);
    rod(s*1550,k+344,knee_z-574,s*1776,k+1112,knee_z-938,275,1,6,flint);
    jewel(s*1510,k,knee_z-819,73,226,coal);
    rod(s*850,hip-100,0,s*1773,hip+570,128,676,58,8,flint);
}
// Hanging tassets flex in the wake of a strike. A break in their lower
// edge exposes the swinging central chain and the molten seal at the belt.
fn king_belt(y) {
    loft(0,y-688,0,1521,914,0,y+163,0,1202,757,12,basalt);
    band(0,y,0,340,1223,837,obsidian);
    band(0,y+314,0,91,1262,851,old_gold);
    band(0,y,0,65,1259,856,hot_gold);
    let j=0;
    while j<11 {
        let a=j*32727;
        let x=render__sin(a)*13/10000;let z= -render__cos(a)*89/100000;
        let u=render__cos(a)*32/100000;let v=render__sin(a)*32/100000;
        let w=render__sin((clock_fx*2410+j*69100)%360000)/8880;
        let ex=x*127/100+w;let ez=z*126/100-96;
        let h=y-1280-(j*119)%658;
        plane(x-u,y+26,z-v,x+u,y+26,z+v,ex+u,h+242,ez+v,ex-u,h,ez-v,0x05843125);
        thread(x-u,y+26,z-v,ex-u,h,ez-v,25,old_gold);
        j=j+1;
    }
    jewel(0,y+201,-881,442,509,old_gold);
    jewel(0,y+210,-1091,244,326,obsidian);
    jewel(0,y+210,-1209,116,187,lava);
}
fn king_ribs(y,z,heat) {
    let r=535+render__sin((clock_fx*4110)%360000)/12400+heat/9;
    // The shell closes behind the hollow sternum. Heat is visible through
    // the gaps between the ribs and the split outlines of the shoulder pads.
    carapace(0,y,z+197,1930,1283,1101,basalt);
    loft(0,y-1680,z+242,809,688,0,y+186,z,1845,953,14,obsidian);
    fire_core(0,y-299,z-943,r);
    halo(0,y-299,z-1468,r+147,r+204,45,0,hot_gold);
    let s= -1;
    while s<=1 {
        let j=0;
        while j<4 {
            let h=y+496-j*488;let w=1980-174*j;
            let tx=528+(j-2)*(j-2)*86;
            let tz=z-1182+j*71;
            // Each rib is a curved, armoured claw around the core.
            rod(w*s,h+27,z+44,w*s,h-121,z-552,243,207,8,flint);
            rod(w*s,h-107,z-509,(w-536)*s,h-277,z-1040,218,178,9,flint);
            rod((w-552)*s,h-276,z-1035,tx*s,h-283,tz,180,112,8,antler);
            rod(tx*s,h-280,tz,(tx-171)*s,h-108,tz-105,115,0,7,enamel);
            thread((w-522)*s,h-126,z-1120,(tx+38)*s,h-156,tz-64,34,lava);
            j=j+1;
        }
        // The dorsal blades are visible when a player flanks the King.
        j=0;
        while j<4 {
            let x=(1132+j*210)*s;let hh=y+655-j*301;
            let spine_x=(2000+j*1060)*s;
            rod(x,hh,z+653,spine_x,hh+1511-j*42,z+1425,339,191,8,basalt);
            rod(spine_x,hh+1480-j*42,z+1401,(2372+j*1100)*s,hh+2722-j*201,z+1384,206,1,8,flint);
            thread(spine_x,hh+1452-j*42,z+1192,(2200+j*1073)*s,hh+2041-j*141,z+1297,40,lava);
            j=j+1;
        }
        s=s+2;
    }
    let j=0;
    while j<8 {
        jewel(0,y-1478+j*387,z+921,276,409,flint);
        jewel(0,y-1478+j*387,z+1140,99,211,coal);j=j+1;
    }
}
fn king_pauldron(s,y,z) {
    let x=s*2460;
    carapace(x,y,z,1136,958,1190,obsidian);
    let i=0;
    while i<3 {
        let r=1311-i*207;let h=y-298+i*302;
        loft(x,h,z,r,r-49,x,h+94,z,r+27,r-30,10,old_gold);
        loft(x,h+94,z,r+27,r-30,x,h+314,z,r-171,r-175,10,flint);
        loft(x,h+330,z,r-192,r-183,x,h+374,z,r-233,r-219,10,lava);
        i=i+1;
    }
    // A fan of fluted spikes, with a large central blade.
    i= -1;
    while i<=1 {
        let a=x+(209+game_abs(i)*108)*s;let b=z+632*i;
        let u=a+(1593-551*game_abs(i))*s;let v=y+2102-645*game_abs(i);
        rod(a,y+429,b,u,v,b+i*640,390,5,7,basalt);
        rod(a+s*158,y+514,b,u,v,b+i*640,213,0,5,flint);
        rod(a,y+391,b,a+480*s,y+899,b+i*243,423,294,9,old_gold);
        i=i+1;
    }
    jewel(x,y+116,z-1260,355,505,old_gold);
    jewel(x,y+116,z-1442,225,323,basalt);
    jewel(x,y+116,z-1545,92,190,lava);
}
fn king_claw(s,x,y,z,curl) {
    carapace(x,y,z,766,751,638,basalt);
    let i=0;
    while i<4 {
        let n=2*i-3;let u=x+s*n*175;let v=y-264+game_abs(n)*46;
        let length=607-25*game_abs(n);
        let a=u+n*s*48;let b=v-length+curl/3;let c=z-366-curl/2;
        carapace(u,v,z-289,233,302,307,flint);
        rod(u,v,z-280,a,b,c,212,166,8,basalt);
        rod(a,b+93,c,a,b-41,c,187,172,8,hot_gold);
        let ty=b-444+curl/2;let tz=c-456+curl/2;
        rod(a,b,c,a-n*s*14,ty,tz,170,102,7,antler);
        rod(a-n*s*14,ty+28,tz+19,u-s*135,ty-216+curl/3,tz-442+curl/3,107,0,7,enamel);
        i=i+1;
    }
    rod(x-421*s,y+98,z-219,x-907*s,y-274,z-513,324,223,9,flint);
    rod(x-887*s,y-247,z-484,x-816*s,y-516,z-976,237,85,7,antler);
    rod(x-824*s,y-493,z-955,x-534*s,y-691,z-1180,89,0,7,enamel);
}
// Solve the elbow on the intersection of two spheres. Project a rearward
// pole onto its plane so both arms bend out, including above the crown.
fn king_arm(s,sy,sz,x,y,z,curl,power) {
    let sx=2460*s;let dx=x-sx;let dy=y-sy;let dz=z-sz;
    let d=as_max(1,render_root(dist2(dx,dz)+dy*dy));
    let reach=as_min(6120,d);
    dx=dx*reach/d;dy=dy*reach/d;dz=dz*reach/d;
    x=sx+dx;y=sy+dy;z=sz+dz;
    let span=reach*reach;
    let along=(span+2980*2980-3190*3190)/(2*reach);
    let radius=render_root(as_max(0,2980*2980-along*along));
    let dot=dx*s*850+dz*1130-dy*284;
    let px=850*s-dx*dot/span;let py= -284-dy*dot/span;let pz=1130-dz*dot/span;
    let h=as_max(1,render_root(dist2(px,pz)+py*py));
    let ex=sx+dx*along/reach+px*radius/h;
    let ey=sy+dy*along/reach+py*radius/h;
    let ez=sz+dz*along/reach+pz*radius/h;
    rod(sx,sy,sz,ex,ey,ez,737,466,12,obsidian);
    rod(sx+s*251,sy,sz-130,ex,ey,ez-75,599,366,9,basalt);
    rod(sx,sy,sz-365,ex,ey,ez-339,275,138,8,flint);
    carapace(ex,ey,ez,708,747,729,obsidian);
    rod(ex,ey,ez,ex+s*1148,ey+452,ez+998,498,0,7,flint);
    // Expanding vambraces are locked together with three bronze bands.
    let j=0;
    while j<3 {
        let a=125+j*248;let b=a+241;
        let u=blend_thousand(ex,x,a);let v=blend_thousand(ey,y,a);let w=blend_thousand(ez,z,a);
        let tx=blend_thousand(ex,x,b);let ty=blend_thousand(ey,y,b);let tz=blend_thousand(ez,z,b);
        let r=924-j*63;
        rod(u,v,w,tx,ty,tz,r,r-124,10,basalt);
        rod(u,v,w,blend_thousand(u,tx,124),blend_thousand(v,ty,124),blend_thousand(w,tz,124),
            r+21,r+9,10,old_gold);
        rod(u,v,w,blend_thousand(u,tx,197),blend_thousand(v,ty,197),blend_thousand(w,tz,197),
            r+1,r-3,10,lava);
        rod(u+s*r*2/3,v,w,u+s*(r+511-j*104),v+432,w+207,313,6,6,flint);
        j=j+1;
    }
    rod(ex,ey,ez,x,y,z,681,473,11,obsidian);
    king_claw(s,x,y,z,curl);
    if power>0 {
        let r=power*847/1000;
        fire_core(x,y+31,z-442,r);
        let i=0;
        while i<8 {
            let a=clock_fx*2310+i*45000;let d=r+126;
            let tx=x+render__sin(a)*d/1000000;let ty=y+render__cos(a)*d/1000000;
            jewel(tx,ty,z-461,36+power/27,72+power/12,coal);i=i+1;
        }
    }
}
// The same age drives motion and damage. Load the legs, sweep the
// hands out in two large arcs, hold, then accelerate into the impact.
// The wrists linger on the ground while the shoulders take the weight.
fn king_pose_arm(s,sy,sz,move,t,fall) {
    let a=clock_fx*1160+s*27000;
    let x=3930*s+s*render__sin(a)/5010;
    let y=sy-3840+render__cos(a)/5400;let z=sz-1260+render__sin(a)/4300;
    let curl=80;let power=0;
    let delta=t-king_impact(move);let rest=0;
    if move==1 {
        let arc= -76000+ease_ticks(t-19,87)*171;
        let load=ease_ticks(t,32);
        x=blend_thousand(x,s*(2460+render__cos(arc)*5530/1000000),load);
        y=blend_thousand(y,sy+render__sin(arc)*5530/1000000,load);
        z=blend_thousand(z,sz-1100,load);
        let swing=as_clamp(delta+37,0,37);
        let strike=swing*swing*1000/(37*37);
        let pitch=strike*151;
        y=blend_thousand(y,sy+render__cos(pitch)*5490/1000000,ease_ticks(swing,9));
        z=z-render__sin(pitch)*4210/1000000;
        let land=ease_ticks(delta+11,11);
        x=blend_thousand(x,s*1460,land);
        y=blend_thousand(y,720,land);z=blend_thousand(z,-4430,land);
        curl=load*9/10;power=ease_ticks(t-37,80)-ease_ticks(delta+1,19);
        rest=ease_ticks(delta-32,101);
    }else if move==2 {
        let open=ease_ticks(t,91);let hurl=ease_ticks(delta+46,46);
        let arc= -72000+open*107;
        x=blend_thousand(x,s*(2460+render__cos(arc)*4980/1000000),open);
        y=blend_thousand(y,sy+render__sin(arc)*5190/1000000,open);
        x=blend_thousand(x,s*1900,hurl);
        y=blend_thousand(y,sy-590,hurl);z=blend_thousand(z,-5750,hurl);
        power=ease_ticks(t,107)-ease_ticks(delta+1,69);
        rest=ease_ticks(delta-70,75);
    }else if move==3 {
        let gather=ease_ticks(t,67);
        let lift=ease_ticks(t-66,58);
        let drive=ease_ticks(delta+24,24);
        x=blend_thousand(x,1860*s,gather);
        y=blend_thousand(y,sy-1474,gather);z=blend_thousand(z,-3726,gather);
        x=blend_thousand(x,5240*s,lift);y=blend_thousand(y,sy+3430,lift);
        x=blend_thousand(x,4610*s,drive);y=blend_thousand(y,1050,drive);
        z=blend_thousand(z,-2019,drive);
        curl=drive;power=ease_ticks(t-23,96)-ease_ticks(delta,22);
        rest=ease_ticks(delta-22,80);
    }else if move==4 {
        let load=ease_ticks(t,103);let swing=ease_ticks(delta+32,66);
        let arc=105000-swing*196;
        let reach=6490;
        x=blend_thousand(x,s*(1300+render__sin(arc)*reach/1000000),load);
        y=blend_thousand(y,sy-1627+s*356-render__cos(arc)*1230/1000000,load);
        z=blend_thousand(z,sz-render__cos(arc)*5760/1000000,load);
        power=ease_ticks(t-26,74)-ease_ticks(delta+1,42);
        rest=ease_ticks(delta-36,71);
    }
    rest=as_max(rest,fall);
    x=blend_thousand(x,3930*s+s*render__sin(a)/5010,rest);
    y=blend_thousand(y,sy-3840+render__cos(a)/5400,rest);
    z=blend_thousand(z,sz-1260+render__sin(a)/4300,rest);
    y=as_max(720,y);
    king_arm(s,sy,sz,x,y,z,curl*(1000-rest)/1000,power*(1000-rest)/1000);
}
fn draw_king() {
    let p=sovereign();let id=seat(p);let age=actor_windup(id);let move=actor_heavy(id);
    let elapsed=age-king_impact(move);
    let heading=load64(p+YAW);let death=ease_ticks(king_fall,48);
    let sink=ease_ticks(king_fall-77,41);if sink==1000 {return 0;}
    let load=0;let down=0;let pull=0;let roar=0;
    let sway=render__sin(clock_fx*1060%360000)/6960;
    if move==1 {
        load=ease_ticks(age,29)-ease_ticks(age-29,46);
        pull=ease_ticks(age-30,65)-ease_ticks(elapsed+32,32);
        down=ease_ticks(elapsed+31,31)-ease_ticks(elapsed-18,94);
        roar=ease_ticks(age-6,40)-ease_ticks(elapsed+15,24);
    }else if move==2 {
        pull=ease_ticks(age,78)-ease_ticks(elapsed+36,36);
        down=(ease_ticks(elapsed+31,31)-ease_ticks(elapsed-27,93))/3;
        roar=ease_ticks(elapsed+52,46)-ease_ticks(elapsed-41,54);
    }else if move==3 {
        load=ease_ticks(age,61)-ease_ticks(age-61,55);
        pull=ease_ticks(age-60,64)-ease_ticks(elapsed+27,27);
        down=(ease_ticks(elapsed+28,28)-ease_ticks(elapsed-16,89))*9/10;
        roar=ease_ticks(age-72,46)-ease_ticks(elapsed+13,42);
    }else if move==4 {
        pull=ease_ticks(age,91)-ease_ticks(elapsed+34,34);
        down=(ease_ticks(elapsed+37,37)-ease_ticks(elapsed-36,74))*7/10;
        roar=ease_ticks(elapsed+78,52)-ease_ticks(elapsed-15,41);
    }
    down=blend_thousand(down,1310,death);load=load*(1000-death)/1000;
    pull=pull*(1000-death)/1000;roar=blend_thousand(roar,1000,death);
    let recoil=load64(p+HURT)*8;
    let bend=load*7/10+down*12/10-pull/3-sway/2;
    let sy=6630-bend+sway-down*9/10+pull/4;
    let sz= -205-down*16/10+pull/2+recoil;
    let root= -sink*10;
    basis(0,root,0,heading,0);
    king_leg(-1,bend);king_leg(1,bend);
    loft(0,3410-bend,0,1090,742,0,sy,sz+299,1570,871,14,obsidian);
    king_belt(3600-bend);king_ribs(sy-382,sz,roar);
    let s= -1;
    while s<=1 {
        king_pose_arm(s,sy,sz,move,age,death);
        king_pauldron(s,sy,sz);s=s+2;
    }
    let h=sy+1378-down/2+pull/5;
    let z=sz-870-down*3/4+recoil;
    rod(0,sy-80,sz+342,0,h,z,990,748,12,obsidian);
    let pivot=point(0,0,h,z);
    let tilt=14500+down*11-pull*16+death*14-recoil*31;
    basis(game_x(pivot)*2,game_y(pivot)*2,game_z(pivot)*2,heading,tilt);
    king_mask(149+roar/4+render__sin(clock_fx*1930%360000)/26000);
}
