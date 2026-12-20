import "geometry.flex";

// A hot core with two visible latitudes on either side of the equator.
// The same material grows on the staff, flies with the bolt and flashes
// at detonation. These effects have no influence on the combat RNG.
fn fire_core(x,y,z,r) {
    let first=game_count(scene);let i= -3;
    while i<3 {
        let a=i*30000;let b=a+30000;
        let u=render__cos(a)*r/1000000;let v=render__cos(b)*r/1000000;
        loft(x,y+render__sin(a)*r/1000000,z,u,u,
             x,y+render__sin(b)*r/1000000,z,v,v,12,0x19000000);
        i=i+1;
    }
    spell_uv(first,x,y,z,r);
}
fn charge_orb(x,y,z,power) {
    let r=75+power*4;
    let spin=clock_fx*5100%360000;
    fire_core(x,y,z,r);
    halo(x,y,z,r+39,r+39,10+power/8,spin,0x03ffd271);
    let i=0;
    while i<12 {
        let a=spin+i*30000;
        let h=(clock_fx*17+i*53)%660;
        let d=r+33+(660-h)*2/5;
        let u=x+render__cos(a)*d/1000000;
        let v=y+render__sin(a)*d/1000000;
        let w=z+render__sin(a*2+spin)*d/1800000;
        let size=7+h/40;
        jewel(u,v,w,size,size*2,0x03ff9c30);
        i=i+1;
    }
    if power==fire_limit() {
        let pulse=(clock_fx*11)%155;
        halo(x,y,z,r+55+pulse,r+55+pulse,17-pulse/10,spin,0x03ffe793);
    }
}
fn blast_billboard(x,y,z,r,h,tag_alpha) {
    if r<12 || h<12 {return 0;}
    let rrx=render__cos(load64(observed+YAW))*r/1000000;
    let rry=0;
    let rrz=render__sin(load64(observed+YAW))*r/1000000;
    let ux=0;let uy=h;let uz=0;
    if view && (load64(view+160) || load64(view+168) || load64(view+176)) {
        rrx=load64(view+160)*r/1000000;
        rry=load64(view+168)*r/1000000;
        rrz=load64(view+176)*r/1000000;
        ux=load64(view+184)*h/1000000;
        uy=load64(view+192)*h/1000000;
        uz=load64(view+200)*h/1000000;
    }
    if game_abs(x)+r+h>64000 || game_abs(y)+r+h>64000 || game_abs(z)+r+h>64000 {return 0;}
    let base=game_count(scene);
    game_quad(scene,
        (x-rrx-ux)/2,(y-rry-uy)/2,(z-rrz-uz)/2,
        (x-rrx+ux)/2,(y-rry+uy)/2,(z-rrz+uz)/2,
        (x+rrx+ux)/2,(y+rry+uy)/2,(z+rrz+uz)/2,
        (x+rrx-ux)/2,(y+rry-uy)/2,(z+rrz-uz)/2,tag_alpha);
    encode_uv(base);
}
fn blast_flat_quad(x,y,z,r,tag_alpha) {
    if r<16 || game_abs(x)+r>64000 || game_abs(z)+r>64000 {return 0;}
    let floor=as_max(y,55);
    if game_abs(floor)>64000 {return 0;}
    let base=game_count(scene);
    game_quad(scene,(x-r)/2,floor/2,(z-r)/2,(x-r)/2,floor/2,(z+r)/2,
        (x+r)/2,floor/2,(z+r)/2,(x+r)/2,floor/2,(z-r)/2,tag_alpha);
    encode_uv(base);
}
fn blast_angled_ring(x,y,z,r,yaw,tilt,tag_alpha) {
    if r<16 || game_abs(x)+r>64000 || game_abs(y)+r>64000 || game_abs(z)+r>64000 {return 0;}
    let cy=render__cos(yaw);let sy=render__sin(yaw);
    let ct=render__cos(tilt);let st=render__sin(tilt);
    let ux=cy*r/1000000;let uz=sy*r/1000000;
    let vx=(-sy*ct/1000000)*r/1000000;
    let vy=st*r/1000000;
    let vz=(cy*ct/1000000)*r/1000000;
    let base=game_count(scene);
    game_quad(scene,
        (x-ux-vx)/2,(y-vy)/2,(z-uz-vz)/2,
        (x-ux+vx)/2,(y+vy)/2,(z-uz+vz)/2,
        (x+ux+vx)/2,(y+vy)/2,(z+uz+vz)/2,
        (x+ux-vx)/2,(y-vy)/2,(z+uz-vz)/2,tag_alpha);
    encode_uv(base);
}
fn blast_shake() {
    if !explosions {return 0;}
    let total=0;let i=0;
    while i<explosion_max {
        let f=explosion(i);let radius=load64(f+32);let age=clock_fx-load64(f+24);
        if radius>0 && age>=0 && age<22 {
            let dx=camera_x-game_x(f);let dy=camera_y-game_y(f);let dz=camera_z-game_z(f);
            let d=render_root(dist2(dx,dz)+dy*dy);
            let reach=as_max(18000,radius*5);
            if d<reach {
                let rem=22-age;
                let t=rem*rem*1000/(22*22);
                let fall=(reach-d)*1000/reach;
                let atten=fall*fall/1000;
                total=total+(radius*155/4500)*t*atten/1000000;
            }
        }
        i=i+1;
    }
    return as_min(185,total);
}
fn blast_fx(flash) {
    let radius=load64(flash+32);let age=clock_fx-load64(flash+24);
    if !radius || age<0 || age>=32 {return 0;}
    let x=game_x(flash);let y=game_y(flash);let z=game_z(flash);
    let style=load64(flash+40);
    if style==1 {
        if age<16 {
            let i=0;
            while i<14 {
                let h=fracture_hash(i*313+x+z);
                let ang=(i*25700+h%23000)%360000;
                let elev=(h/17%120000)-40000;
                let reach=radius*(200+age*72)/1000;
                let ct=render__cos(elev);
                let dx=(render__cos(ang)*ct/1000000)*reach/1000000;
                let dy=render__sin(elev)*reach/1000000;
                let dz=(render__sin(ang)*ct/1000000)*reach/1000000;
                let r=as_max(8,radius*(16-age)/1100);
                let col=0x0368f2ff;if i%2==0 {col=0x03c4ffff;}
                rod(x+dx,y+dy,z+dz,x+dx*2/3,y+dy*2/3,z+dz*2/3,r,1,4,col);
                i=i+1;
            }
        }
        return 0;
    }
    let scale=radius/100;
    let rush=1000-ease_ticks(18-age,18);
    let wave=radius*(180+820*rush/1000)/1000;
    if age<14 {
        let r=0;
        if age<4 {r=radius*(120+age*100)/1000;}
        else {r=radius*(14-age)/38;}
        if r>25 {fire_core(x,y+age*48,z,r);}
    }
    let i=0;
    while i<14 {
        let hsh=fracture_hash(i*197+x*3+z*7);
        let angle=(i*137500+(x+z)%360000)%360000;
        let d=wave*(460+(hsh%520))/1000;
        let h=scale*(24-as_min(23,age))*(20+(i*29)%23)/74;
        let v=y+age*scale/4;
        if age<22 {
            let fx_d=d*4/5;
            let sx=x+render__cos(angle)*fx_d/1000000;
            let sz=z+render__sin(angle)*fx_d/1000000;
            fire_sprite(sx,v-h*2/3,sz,h*3/4,h*11/5,(i*47+hsh)%255,1);
        }
        i=i+1;
    }
    i=0;
    while i<22 {
        let hsh=fracture_hash(i*353+x+z*5);
        let angle=(i*16360+(hsh%19000)+(x+z)%360000)%360000;
        let speed=55+(hsh%95)+scale;
        let horiz=age*(speed*9/10)+radius/8;
        let dx=render__cos(angle)*horiz/1000000;
        let dz=render__sin(angle)*horiz/1000000;
        let v0=60+(hsh/13%98)+scale*6/5;
        let rise=age*v0-age*age*5;
        if rise>0 {
            let r=as_max(7,scale*(32-age)/24);
            if i%4==0 && y<radius/2 {
                jewel(x+dx,y+rise,z+dz,r*2,r*3,0x183e2d38);
            }else {
                let prev=as_max(0,age-2);
                let ph=prev*(speed*9/10)+radius/8;
                let pr=as_max(0,prev*v0-prev*prev*5);
                let px=x+render__cos(angle)*ph/1000000;
                let pz=z+render__sin(angle)*ph/1000000;
                let col=0x03ffe078;if i%2==0 {col=0x03ff9b30;}
                rod(x+dx,y+rise,z+dz,px,y+pr,pz,r,1,4,col);
            }
        }
        i=i+1;
    }
}
fn blast_clouds() {
    if !explosions {return 0;}
    let idx=0;
    while idx<explosion_max {
        let f=explosion(idx);let radius=load64(f+32);let age=clock_fx-load64(f+24);
        if radius>0 && age>=0 && age<42 {
            let x=game_x(f);let y=game_y(f);let z=game_z(f);
            let style=load64(f+40);
            if style==1 {
                if age<18 {
                    let rush=1000-ease_ticks(18-age,18);
                    let ring_r=radius*(260+880*rush/1000)/1000;
                    let power=as_clamp((18-age)*255/18,0,255);
                    blast_flat_quad(x,as_max(y-350,55),z,ring_r,0x99000000|(power<<16));
                    let bx=x;let by=y;let bz=z;
                    if view {
                        let d=render_root(dist2(x-camera_x,z-camera_z)+(y-camera_y)*(y-camera_y));
                        let shift=as_min(radius/3,d/3);
                        bx=x-load64(view+136)*shift/1000000;
                        by=y-load64(view+144)*shift/1000000;
                        bz=z-load64(view+152)*shift/1000000;
                    }
                    let burst_r=radius*(340+age*38)/1000;
                    blast_billboard(bx,by,bz,burst_r,burst_r,0x99000000|(power<<16));
                }
            }else {
                // 1. Outer billowing ember-lit smoke plumes (age 2..41).
                if age>=2 && age<41 {
                    let sm_age=age-2;
                    let life=255;
                    if sm_age<3 {life=sm_age*255/3;}
                    else {life=(39-sm_age)*255/36;}
                    life=as_clamp(life,0,255);
                    let i=0;
                    while i<12 {
                        let hsh=fracture_hash(i*263+x*5+z*11+idx*97);
                        let ang=(i*30000+hsh%19000)%360000;
                        let spread=radius*(340+(hsh%460))/1000+sm_age*(radius*(12+(hsh/7%10))/1000);
                        let sx=x+render__cos(ang)*spread/1000000;
                        let sz=z+render__sin(ang)*spread/1000000;
                        let lift=sm_age*(48+(hsh/13%46))+radius*(i/4)/4;
                        if i<4 {lift=lift+sm_age*44+radius*2/5;}
                        let sr=radius*(330+(hsh/19%130))/1000+sm_age*(radius*13/1000);
                        let puff_life=as_clamp(life*(86+i*2)/100,0,255);
                        blast_billboard(sx,y+lift,sz,sr,sr,0x66000000|(puff_life<<16));
                        i=i+1;
                    }
                }
                // 2. Smooth expanding pressure shockwave ring (age 0..22).
                if age<22 {
                    let rush=1000-ease_ticks(22-age,22);
                    let ring_r=radius*(280+1320*rush/1000)/1000;
                    let power=as_clamp((22-age)*225/22,0,255);
                    let floor=as_max(y-radius/6,55);
                    blast_flat_quad(x,floor,z,ring_r,0x77000000|(power<<16));
                    if radius>=3400 && age<14 {
                        let rush2=1000-ease_ticks(14-age,14);
                        let ring2_r=radius*(260+760*rush2/1000)/1000;
                        let power2=as_clamp((14-age)*105/14,0,255);
                        let yaw2=(idx*71000+(x+z)%360000)%360000;
                        blast_angled_ring(x,y+radius/10+age*26,z,ring2_r,yaw2,18000,0x77000000|(power2<<16));
                    }
                }
                // 3. Multi-puff boiling volumetric fireball plasma clouds (age 0..28).
                if age<28 {
                    let heat=255;
                    if age>4 {heat=(28-age)*255/24;}
                    heat=as_clamp(heat,0,255);
                    let i=0;
                    while i<10 {
                        let hsh=fracture_hash(i*173+x*7+z*3+idx*53);
                        let ang=(i*40000+hsh%22000)%360000;
                        let out_d=0;let lift=age*62;let pr=radius*(340+age*15)/1000;
                        let puff_scale=100;
                        if i>0 {
                            out_d=radius*(190+(hsh%340))/1000+age*(radius*(11+(hsh/11%9))/1000);
                            lift=age*(28+(hsh/17%46))+radius*(i%3)/7;
                            pr=radius*(230+(hsh/23%120))/1000+age*(radius*11/1000);
                            if i%3==0 {puff_scale=74;}
                            else if i%2==0 {puff_scale=88;}
                        }else {
                            lift=lift+radius/5;
                        }
                        let px=x+render__cos(ang)*out_d/1000000;
                        let pz=z+render__sin(ang)*out_d/1000000;
                        let puff_heat=as_clamp(heat*puff_scale/100,0,255);
                        blast_billboard(px,y+lift,pz,pr,pr,0x44000000|(puff_heat<<16));
                        i=i+1;
                    }
                }
                // 4. Tight incandescent detonation flash / volumetric flare (age 0..9).
                if age<9 {
                    let rem=9-age;
                    let power=as_clamp(rem*rem*235/81,0,255);
                    let fr=radius*(340+age*48)/1000;
                    let bx=x;let by=y+radius/10;let bz=z;
                    if view {
                        let d=render_root(dist2(x-camera_x,z-camera_z)+(by-camera_y)*(by-camera_y));
                        let shift=as_min(radius*32/100,d/3);
                        bx=x-load64(view+136)*shift/1000000;
                        by=by-load64(view+144)*shift/1000000;
                        bz=z-load64(view+152)*shift/1000000;
                    }
                    blast_billboard(bx,by,bz,fr,fr,0x88000000|(power<<16));
                }
            }
        }
        idx=idx+1;
    }
}
