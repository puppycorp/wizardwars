import "wizard.flex";

fn matter_color(k) {
    if k==WOOD {return 0x0aa06139;}
    if k==ICE {return 0x0c87e7ff;}
    if k==WATER {return 0x0b3693bf;}
    return 0x027b748b;
}
fn draw_piece(c) {
    let x=cx(c);let z=cz(c);let y=cy(c);
    let kind=load8(c);let color=matter_color(kind);
    if kind==WATER {
        column(x,z,y,145,500,color);return 1;
    }
    if kind==ICE {
        column(x,z,y,997,499,color);return 1;
    }
    if kind==WOOD {
        if load8(c+4) {color=0x0a582d26;}
        column(x,z,y,990,484,color);
        column(x,z,y+38,65,501,0x09524557);
        column(x,z,y+878,65,501,0x09524557);
        if y==3000 {column(x,z,y+916,29,505,0x03e99739);}
    }else {
        column(x,z,y,123,500,0x02514c65);
        column(x,z,y+123,750,469,color);
        column(x,z,y+873,127,500,0x02958993);
        if y>=4000 {
            column(x,z,y+970,64,395,0x09d9a958);
            column(x,z,y+1034,96,260,0x025a4a69);
            taper(x,z,y+1450,498,202,0x0654ffff);
            taper(x,z,y+1450,-292,202,0x0635aeee);
        }
    }
    if load8(c+1)<45 {
        column(x,z,y+477,34,486,0x0229213c);
    }
}
fn fire_sprite(x,y,z,r,h,salt) {
    // Pack vertical billboard coordinates in the two low colour bytes,
    // just like floor decals. The shader shapes and animates each flame.
    let a=render__cos(load64(observed+YAW))*r/1000000;
    let b=render__sin(load64(observed+YAW))*r/1000000;
    let base=game_count(scene);
    game_quad(scene,(x-a)/2,y/2,(z-b)/2,(x-a)/2,(y+h)/2,(z-b)/2,(x+a)/2,(y+h)/2,(z+b)/2,
        (x+a)/2,y/2,(z+b)/2,0x11000000|((salt&255)<<16));
    encode_uv(base);
}
fn burning_fx(c) {
    let i=0;
    while i<6 {
        let a=i*60000;let h=1120+render__sin((clock_fx*9100+a)%360000)/3300;
        let x=cx(c)+render__sin(a)/1650;let z=cz(c)+render__cos(a)/1650;
        fire_sprite(x,cy(c)+84,z,334,h+300,index_of(c)+i*39);i=i+1;
    }
}
fn draw_debris() {
    let i=0;
    while i<128 {
        let p=chunk(i);
        if load64(p+64) {
            let r=as_min(126,load64(p+64)*5);
            column(game_x(p),game_z(p),game_y(p),r*2,r,matter_color(load64(p+56)));
        }
        i=i+1;
    }
}
fn draw_spider(p) {
    basis(game_x(p),game_y(p),game_z(p),load64(p+YAW),0);
    let walk=render__sin(load64(p+WALK))/7600;
    let col=0x08302047;
    if species(p)==CREEP {
        if team(p)==1 {col=0x082b75ca;}else {col=0x08d33a48;}
    }
    if load64(p+HURT)>10 {col=0x03ff8c4a;}
    loft(0,177,170,155,201,0,510,132,425,453,9,col);
    loft(0,510,132,425,453,0,826,161,82,150,9,0x08603166);
    jewel(0,724,184,165,148,0x09d85d74);
    jewel(0,409,-323,329,309,col);
    let s= -1;
    while s<=1 {
        jewel(s*104,471,-566,61,72,0x03ff6241);
        rod(109*s,318,-538,116*s,119,-664,57,0,5,0x09fff0b0);
        let i=0;
        while i<4 {
            let d=i*292-435;let gait=(i%2*2-1)*s*walk;
            rod(235*s,420,d/2,648*s,645+gait/2,d,64,46,5,col);
            rod(648*s,645+gait/2,d,915*s,30+as_max(0,gait),d*3/2+gait,55,7,5,col);
            i=i+1;
        }
        s=s+2;
    }
}
fn draw_guard(p) {
    let guard=guarding(p);let parry=parrying(p);
    if !guard && !parry {return 0;}
    let c=0x0363cfff;
    if parry {c=0x03fffba7;}
    basis(game_x(p),eye(p)-443,game_z(p),load64(p+YAW),0);
    if guard==2 {
        let i=0;
        while i<5 {
            let y=i*472-954;
            let a=render_root(1410*1410-y*y);let b=render_root(1410*1410-(y+472)*(y+472));
            loft(0,y,0,a,a,0,y+472,0,b,b,20,0x1062ceff);
            band(0,y,0,18,a+5,a+5,c);i=i+1;
        }
    }else {
        let z= -845;let r=956+parry*14;
        halo(0,0,z,r,r,24,0,c);halo(0,0,z,r-78,r-78,12,0,c);
        let j=0;
        while j<8 {
            let a=(clock_fx*1150+j*45000)%360000;
            let b=a+90000;
            let x=render__sin(a)*r/1000000;let y=render__cos(a)*r/1000000;
            let u=render__sin(b)*r/1000000;let v=render__cos(b)*r/1000000;
            thread(x,y,z,u,v,z,10,c);j=j+1;
        }
        halo(0,0,z-2,r,r,r,0,0x106fe1ff);
    }
}
fn draw_tether(p) {
    let id=load64(p+GRAB);
    if !load64(p+ROPE) && !id {return 0;}
    basis(0,0,0,0,0);
    let x=game_x(p);let y=eye(p)-298;let z=game_z(p);
    let tx=load64(p+ANCHOR_X);let ty=load64(p+ANCHOR_Y);let tz=load64(p+ANCHOR_Z);
    let color=0x03ffcf69;
    if id {
        if id>0 {let v=chunk(id-1);tx=game_x(v);ty=game_y(v)+129;tz=game_z(v);}
        else {let v=pickup(-id-1);tx=load64(v+48);ty=load64(v+64)+433;tz=load64(v+56);}
        color=0x03ef86ff;
    }
    let sag=as_max(0,load64(p+LENGTH)-render_root(dist2(tx-x,tz-z)+(ty-y)*(ty-y)))/3+92;
    if id {sag=30;}
    draw_cable(x,y,z,tx,ty,tz,sag,color);
}
fn draw_cable(x,y,z,tx,ty,tz,sag,color) {
    let i=1;let a=x;let b=y;let c=z;
    while i<=12 {
        let u=x+(tx-x)*i/12;let v=y+(ty-y)*i/12-sag*i*(12-i)/36;let w=z+(tz-z)*i/12;
        thread(a,b,c,u,v,w,23,color);a=u;b=v;c=w;i=i+1;
    }
    jewel(tx,ty,tz,84,119,color);
}
fn draw_loot(d,i) {
    let k=load64(d);let x=load64(d+48);let z=load64(d+56);
    let dist=dist2(x-game_x(observed),z-game_z(observed));
    if dist>30000*30000 || overview || mode==MENU {return 0;}
    let a=(clock_fx*1200+i*21000)%360000;
    let col=0x03ffd079;
    if k>=TONIC {col=0x0371efc9;}
    if k==POTION || k==TONIC {col=0x035fd6ff;}
    let h=load64(d+64)+408+render__sin(a)/14700;
    basis(x,h,z,a,0);
    if !load64(d+64) {
        band(0,21-h,0,23,368,368,col);
        band(0,27-h,0,18,310,310,brass);
    }
    if dist>15400*15400 {jewel(0,0,0,105,182,col);return 0;}
    if k==POTION || k==TONIC {
        loft(0,-153,0,95,95,0,-13,0,145,145,8,col);
        loft(0,-13,0,145,145,0,108,0,64,64,8,0x0cb1deff);
        band(0,108,0,97,68,68,brass);
        jewel(0,198,0,62,47,leather);
    }else if k==CLOAK || k==PLATE {
        loft(0,-232,0,211,95,0,165,0,265,151,8,0x08675da5);
        loft(0,165,0,265,151,0,199,0,123,94,8,brass);
        jewel(0,65,152,45,91,col);
    }else if k==HELM {
        loft(0,-108,0,199,207,0,99,0,182,178,10,0x0998a5c8);
        loft(0,99,0,182,178,0,213,0,0,0,10,0x0998a5c8);
        band(0,-127,0,40,204,213,brass);jewel(0,32,202,43,52,col);
    }else if k==BOMB {jewel(0,-30,0,170,200,0x09a95a2e);band(0,140,0,53,78,78,brass);}
    else if k==BOW {
        rod(0,0,0,133,355,0,33,12,5,brass);rod(0,0,0,133,-355,0,33,12,5,brass);
        thread(133,-355,0,133,355,0,7,col);
    }else if k==STAFF || k==KATANA || k==METHUSELAH || k==SPEAR {
        rod(-235,-309,0,265,282,0,31,24,6,brass);
        if k==STAFF {jewel(265,292,0,102,152,col);}
        else {rod(-92,-142,0,373,428,0,63,5,5,0x09b0e8ff);thread(-195,-60,0,31,-237,0,24,brass);}
    }else {
        rod(-282,-47,0,193,32,0,124,91,5,0x09464d6b);
        rod(150,29,0,405,78,0,43,27,6,col);
        rod(-98,-39,0,-163,-227,0,64,49,6,brass);
    }
}
fn projectiles() {
    basis(0,0,0,0,0);
    let i=0;
    while i<shot_max {
        let b=bolt(i);
        if load64(b) {
            let x=load64(b+8);let y=load64(b+16);let z=load64(b+24);
            let k=load64(b+KIND);let c=0x03000000|bolt_color(k);
            let r=79;
            if k==CAST_FLAME {r=211;}
            if k==FLAME_JET {r=138;}
            if k==PULSE || k==REPLAY {r=32;}
            let dx=load64(b+32);let dy=load64(b+40);let dz=load64(b+48);
            rod(x,y,z,x-dx*2,y-dy*2,z-dz*2,r,3,7,c);
            jewel(x,y,z,r+6,r+7,0x03fff2a1);
            if k==CAST_FLAME || k==FLAME_JET {
                fire_sprite(x,y-r,z,r*2,r*4,i*67);
            }
            let j=0;
            while j<7 && r>=74 {
                let a=(j*128000+clock_fx*6900)%360000;
                let tx=x-dx*j/3+render__sin(a)*r/840000;
                let ty=y-dy*j/3+render__cos(a)*r/840000;
                let tz=z-dz*j/3+render__cos(a)*r/910000;
                jewel(tx,ty,tz,r/(2+j),r/(2+j),c);j=j+1;
            }
        }
        i=i+1;
    }
    i=0;
    while i<32 {
        let p=spark(i);
        if load64(p) {
            let age=17-load64(p);let j=0;
            while j<15 {
                let x=load64(p+8)+age*render__sin(j*137500)/18000;
                let z=load64(p+24)+age*render__cos(j*137500)/18000;
                let y=load64(p+16)+age*((j*19)%120-30)-age*age*3;
                jewel(x,y,z,47-age*2,101-age*5,0x03000000|load64(p+32));j=j+1;
            }
        }
        i=i+1;
    }
}
fn effects() {
    game_scene_reset(scene);
    let i=0;
    while i<piece_count {draw_piece(piece(i));i=i+1;}
    draw_debris();
    i=0;
    while i<max_fighters {
        let p=actor(i);
        if living(p) && !(load64(p+HIDDEN) && p!=self()) && !(p==observed && hide_body) {
            if species(p)==WIZARD {wizard(p);}
            let kind=species(p);
            if kind==SPIDER || kind==CREEP {draw_spider(p);}
            if kind==CORE || kind==TOWER {draw_fort(p);}
        }
        i=i+1;
    }
    let casters=game_count(scene);
    i=0;
    while i<piece_count {
        if load8(piece(i)+4) {burning_fx(piece(i));}
        i=i+1;
    }
    stone(-51000,-500,-51000,51000,0,51000,0x01685e78);
    i=0;
    while i<max_fighters {
        let p=actor(i);
        if living(p) && !load64(p+HIDDEN) {
            if game_y(p)<=500 {decal(game_x(p),game_z(p),854,0x04000000);}
            else if game_y(p)>2200 {decal(game_x(p),game_z(p),1100,0x07000000);}
            draw_guard(p);draw_tether(p);magic_fx(p);
        }
        i=i+1;
    }
    basis(0,0,0,0,0);
    i=0;
    while i<humans {
        let a=cord(actor(i));let b=a+40;
        if load64(a+80) {
            draw_cable(load64(a),load64(a+8),load64(a+16),load64(b),load64(b+8),load64(b+16),115,0x03ffe777);
            jewel(load64(a),load64(a+8),load64(a+16),84,119,0x03ffe777);
        }
        i=i+1;
    }
    i=0;
    while i<loot_max {if load64(pickup(i)) {draw_loot(pickup(i),i);}i=i+1;}
    if rules==ESCAPE {
        let x=rune_x(mission);let z=rune_z(mission);
        if mission==1 {
            let s= -1;
            while s<=1 {
                if load8(site(13+s*2,1,-1))==ICE {
                    basis(x+s*2000,2210,-1000,0,0);jewel(0,0,0,112,219,0x03ffcc65);
                    halo(0,0,0,265,265,24,0,0x03ffcc65);
                }
                s=s+2;
            }
        }
        beacon(x,z,3270);
    }
    if rules==CAMPAIGN && chapter==2 {
        if gate_open() {beacon(0,-14500,3800);}
        else {
            let sign= -1;
            while sign<=1 {
                if gate_locked(sign) {
                    basis(2000*sign,1800,-3440,0,0);
                    halo(0,0,0,462,462,39,0,0x03ffb645);jewel(0,0,0,162,362,0x03fff56a);
                }
                sign=sign+2;
            }
        }
    }
    projectiles();
    return casters;
}
fn magic_fx(p) {
    let time=load64(p+SEA_TIME);
    if time {
        let r=as_min(7700,(96-time)*323);
        let y=load64(p+SEA_Y);let i=0;
        while i<72 {
            let a=i*5000;let d=r*(7+(i*19)%9)/15;
            let x=load64(p+SEA_X)+render__cos(a)*d/1000000;
            let z=load64(p+SEA_Z)+render__sin(a)*d/1000000;
            let h=(1340+render__sin((clock_fx*7000+i*93000)%360000)/1300)*time/95;
            fire_sprite(x,y,z,as_min(710,time*24),h*3/2,i*53);
            if i%2==0 {
                let ember=(clock_fx*36+i*77)%1500;
                column(x,z,y+h/2+ember,47,19,0x03ffbc48);
            }
            i=i+1;
        }
    }
    if load64(p+CHANNEL)==FLIGHT {
        basis(game_x(p),game_y(p),game_z(p),load64(p+YAW),0);
        let i=0;
        while i<12 {
            let a=(clock_fx*7300+i*30000)%360000;
            let x=render__sin(a)/3300;let z=render__cos(a)/3300;
            let back=(i*101+clock_fx*63)%1300;
            rod(x,-back/3,z+back,x*3/2,-232-back/3,z+back+400,24,1,4,0x0395faff);i=i+1;
        }
    }
    if load64(p+ARC_HEAT)>5 || stunned(p) {
        basis(game_x(p),eye(p)+238,game_z(p),0,0);
        let i=0;
        while i<7 {
            let a=(clock_fx*6300+i*51428)%360000;
            let x=render__sin(a)/2200;let z=render__cos(a)/2200;
            if stunned(p) {jewel(x,140,z,41,90,0x03ffe699);}
            else {
                let t=(i+clock_fx/3)%7*195;
                thread(x,-t,z,x/2,-t-247,z/2,15,0x035afcff);
            }
            i=i+1;
        }
    }
}
fn draw_fort(p) {
    let core=species(p)==CORE;let col=0x0366ecff;let pigment=0x0653bff9;
    if team(p)==2 {col=0x03ff6b45;pigment=0x06ff595c;}
    let x=game_x(p);let z=game_z(p);let y=game_y(p);
    let r=990;if core {r=1310;}
    basis(x,y,z,0,0);
    loft(0,0,0,r,r,0,278,0,r-120,r-120,8,0x02584c68);
    band(0,275,0,85,r-106,r-106,brass);
    loft(0,360,0,r-160,r-160,0,510,0,r-228,r-228,8,0x09655f82);
    loft(0,510,0,r-228,r-228,0,541,0,0,0,8,0x09473961);
    let i=0;
    while i<6 {
        let a=i*60000;
        let u=render__sin(a)*(r-295)/1000000;let w=render__cos(a)*(r-295)/1000000;
        loft(u,388,w,181,181,u,1570,w,124,124,6,0x094a415d);
        band(u,1479,w,91,145,145,brass);
        loft(u,1568,w,130,130,u,2087,w,0,0,6,col);
        i=i+1;
    }
    let h=2480+render__sin(clock_fx*1850%360000)/6400;
    basis(x,y+h,z,clock_fx*760%360000,0);
    jewel(0,0,0,r*65/100,r+350,pigment);
    band(0,-201,0,64,r*59/100,r*59/100,brass);
    band(0,141,0,64,r*59/100,r*59/100,brass);
    halo(0,0,0,r+113,r+599,38,0,col);
    if core && living(tower(team(p))) {
        basis(x,y+1870,z,0,0);
        loft(0,-1830,0,1570,1570,0,1940,0,1510,1510,20,0x1098eeff);
        loft(0,1940,0,1510,1510,0,2930,0,0,0,20,0x1098eeff);
    }
}
fn beacon(x,z,radius) {
    decal(x,z,radius,0x07000000);
    basis(x,0,z,clock_fx*1300%360000,0);
    let h=2490;
    if dist2(x-game_x(observed),z-game_z(observed))<4100*4100 {h=4900;}
    jewel(0,h,0,403,955,0x0666ffef);
    thread(0,h-768,0,0,13400,0,51,0x037bffe3);
    band(0,h-1089,0,27,461,461,brass);
}
