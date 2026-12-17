// The wave, impact marks and player contacts all read the same actor
// clock. Geometry and lighting never mutate the match or consume RNG.
fn king_shake() {
    let move=actor_heavy(humans);let t=actor_windup(humans)-king_impact(move);
    let scale=178;
    if move==2 || move==4 {scale=66;}
    if king_fall {
        t=king_fall-48;
        if king_fall>=87 {t=king_fall-87;}
    }
    if t<0 || t>=34 {return 0;}
    return scale*(34-t)*(34-t)/(34*34);
}
fn king_light() {
    let move=actor_heavy(humans);let t=actor_windup(humans)-king_impact(move);
    let p=sovereign();
    if king_fall {
        if king_fall<120 {emit_light(0,3200,0,1800+as_max(0,28-game_abs(king_fall-89))*440);}
        return 0;
    }
    let glow=2100+render__cos(tick*5100)/3400;
    let flash=as_max(0,28-game_abs(t));
    emit_light(load64(p+AIM_X)/520,5590,load64(p+AIM_Z)/520,glow+flash*122);
    if move==1 && t>=0 && t<82 {
        let d=as_max(1,render_root(range2(observed,p)));let r=t*king_wave_speed;
        let x=game_x(observed)*r/d;let z=game_z(observed)*r/d;
        emit_light(x,ground_y(x,z)+580,z,4090);
    }
    if move==3 && flash {
        let a=king_mark(seat(observed));
        if game_y(a) {emit_light(game_x(a),1500,game_z(a),flash*254);}
    }
}
// Follow the same excavated floor as the shock front. A low leading
// ridge and a ragged crest make its approach readable from either side.
fn shock_front(r,age) {
    if r<1 || r>51500 {return 0;}
    let i=0;let segments=128;
    let px=0;let pz=r;let py=ground_y(0,r)+159;
    while i<segments {
        let a=(i+1)*360000/segments;
        let sn=render__sin(a);let cs=render__cos(a);
        let x=sn*r/1000000;let z=cs*r/1000000;
        let h=fracture_hash(i*197);
        let y=ground_y(x,z)+138+render__sin(age*12600+a*9)/13700;
        let width=as_min(580,r/2);
        let u=x-sn*width/1000000;let w=z-cs*width/1000000;
        plane(px,py+83,pz,x,y+83,z,x,y-86,z,px,py-86,pz,coal);
        plane(px,py+83,pz,x,y+83,z,u,y-82,w,px*(r-width)/r,py-82,pz*(r-width)/r,lava);
        if i%2==0 {
            let f=420+render__sin(age*12600+a*29)/5820+h%627;
            fire_sprite(x,y-180,z,269+r/68,f,h%255,1);
            let d=as_max(0,r-(age*139+h)%2134);
            let bx=sn*d/1000000;let bz=cs*d/1000000;
            let v=y+210+(age*54+h)%980;
            rod(bx,v,bz,bx-sn/5600,v-280,bz-cs/5600,28,2,4,0x30ffc867);
        }
        px=x;py=y;pz=z;i=i+1;
    }
}
fn king_embers(elapsed,limit,radius,y,color) {
    let i=0;
    while i<limit {
        let h=fracture_hash(i*237+53);
        let life=48+h%64;
        let age=(elapsed+h/101)%life;
        let a=137510*i+clock_fx*861;
        let d=radius*(617+h%382)/1000;
        let x=render__sin(a)*d/1000000;let z=render__cos(a)*d/1000000;
        let v=y+age*61;
        let r=as_min(43,as_min(age,life-age)*3);
        if r {rod(x,v,z,x+z/55,v-6*r,z-x/55,r,1,4,color);}
        i=i+1;
    }
}
// Shorten only the afterimage between the player's back and their
// camera. The complete warning and the eruption remain visible to
// everyone else, including when a ward absorbs a direct hit.
fn spire_clearance(x,z) {
    if overview {return 1000;}
    let dx=game_x(observed)-camera_x;let dz=game_z(observed)-camera_z;
    let u=x-camera_x;let w=z-camera_z;
    let fraction=as_clamp((dx*u+dz*w)*1000/as_max(1,dist2(dx,dz)),0,1100);
    let d=render_root(dist2(u-dx*fraction/1000,w-dz*fraction/1000));
    return 80+ease_ticks(d-1210,1890)*92/100;
}
fn king_pillar(mark,age,impact,index) {
    let x=game_x(mark);let z=game_z(mark);
    let t=age-impact;
    attack_mark(x,0,z,king_pit,0,1,age,impact);
    basis(x,ground_y(x,z),z,0,0);
    if t<0 {
        let j=0;
        while j<14 {
            let a=clock_fx*340+j*360000/14;
            let d=king_pit*age/impact;
            let u=render__sin(a)*d/1000000;let w=render__cos(a)*d/1000000;
            let v=210+age*5+(j*191+clock_fx*42)%440;
            rod(u,0,w,u,v,w,32,1,4,coal);j=j+1;
        }
        return 0;
    }
    let i=0;
    while i<9 {
        let h=fracture_hash(i+index*61);
        let a=i*137500+index*21000;
        let scale=ease_ticks(t+5-i,13)-ease_ticks(t-31-i,44);
        let r=i*292;
        let dx=render__sin(a);let dz=render__cos(a);
        let u=dx*r/1000000;let w=dz*r/1000000;
        scale=scale*spire_clearance(x+u,z+w)/1000;
        let v=scale*(5800-r+h%931)/1000;
        let tx=u+dx*v/4400000;let tz=w+dz*v/4400000;
        let b=scale*(660+h%285)/1000;
        if scale>0 {
            rod(u,-310,w,tx,v,tz,b,2,6,basalt);
            rod(u,-290,w,tx,v*7/10,tz,b+31,1,5,lava);
            rod(tx-dx/13200,v*87/100,tz-dz/13200,tx,v+158,tz,b/7,1,5,coal);
        }
        i=i+1;
    }
}
fn king_collapse_fx() {
    let t=king_fall-87;
    if t<0 {
        king_embers(king_fall,56,3740,0,coal);
        if t> -33 {fire_core(0,3140,0,(t+33)*73);}
        return 0;
    }
    if t<23 {fire_core(0,3310+t*39,0,(23-t)*209);}
    if t<53 {shock_front(t*720,t);}
    let i=0;
    while i<102 {
        let a=137510*i;let h=fracture_hash(i+613);
        let age=t-i%8;
        if age>=0 {
            let speed=57+h%230;let d=1300+age*speed;
            let x=render__sin(a)*d/1000000;let z=render__cos(a)*d/1000000;
            let y=1520+h%4690+age*(95+h/31%280)-age*age*6;
            if y>0 {
                let r=(75-age)*(90+h%214)/75;
                if i%3 {
                    rod(x,y,z,x*8/9,y-age*11-302,z*8/9,r/2,1,5,coal);
                }else {
                    rod(x,y,z,x+x/22,y+3*r,z+z/22,r,1,5,obsidian);
                    jewel(x,y,z,r/2,r/2,lava);
                }
            }
        }
        i=i+1;
    }
}
fn king_fx() {
    basis(0,0,0,0,0);
    if king_fall {return king_collapse_fx();}
    let style=actor_heavy(humans);let age=actor_windup(humans);
    if !age {return 0;}
    let impact=king_impact(style);let t=age-impact;
    if style==1 {
        if t<0 {
            king_embers(age,18+age/3,4290,0,coal);
            if t> -68 {
                let i=0;
                while i<28 {
                    let h=fracture_hash(i*1377);
                    let d=3030+h%3060;
                    let v=as_max(0,t+67-h%31);
                    let a=i*137500+v*300;
                    jewel(render__sin(a)*d/1000000,v*v/2,render__cos(a)*d/1000000,58+h%89,65+h%106,flint);
                    i=i+1;
                }
            }
        }else {
            shock_front(t*king_wave_speed,t);
            if t<23 {
                let heading=load64(sovereign()+YAW);let s= -1;
                while s<=1 {
                    let a=heading+s*18000;
                    let x=render__sin(a)*4650/1000000;let z= -render__cos(a)*4650/1000000;
                    fire_core(x,531,z,(23-t)*76);
                    s=s+2;
                }
            }
        }
    }else if style==2 && t<63 {
        king_embers(age,45,3730,2100,coal);
    }else if style==3 && t<76 {
        let i=0;
        while i<humans {
            let mark=king_mark(i);
            if game_y(mark) {king_pillar(mark,age,impact,i);}
            i=i+1;
        }
    }else if style==4 {
        let a=load64(sovereign()+YAW);
        attack_mark(0,0,0,king_reach,a,2,age,impact);
        if t>= -16 && t<31 {
            basis(0,0,0,a,0);
            let i=0;
            while i<34 {
                let g=i*4100-69700;let b=g+4100;
                let r=8200+render__cos(g*5)/1900;
                let h=as_max(0,30-game_abs(t)-game_abs(g)/4200);
                if h {
                    let x=render__sin(g)*r/1000000;let z= -render__cos(g)*r/1000000;
                    let y=1440+render__sin(g*3+t*2800)/1950;
                    rod(x,y,z,render__sin(b)*r/1000000,y,-render__cos(b)*r/1000000,h*3,h*3,5,0x30b35cff);
                }
                i=i+1;
            }
        }
    }
}
