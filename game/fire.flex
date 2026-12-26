import "geometry.flex";
import "smoke.flex";

// Queue world-space emitters while building the opaque scene. One depth
// bucket per 25 cm gives back-to-front blending without a per-frame sort.
// No persistent particles or random draws: replay seeks rebuild the fire.
global fire_start=0;
global fire_bins=0;
global fire_nodes=0;
global fire_count=0;
global fire_capacity=0;
fn fire_flicker(salt) {
    let t=clock_fx;
    return 1000+render__sin((t*16000+salt*13)%360000)/13000+
        render__sin((t*38200+salt*47)%360000)/22000+render__sin((t*68000+salt*19)%360000)/42000;
}
// Half extents are (r,h,r) in mm. The three low bits of the material
// byte identify room air, plume, timber, charge, bolt, blast, ring or jet (0..7).
// Red/green carry seed and strength or age, except on moving projectiles.
fn fire_volume(x,y,z,r,h,params) {
    if r<8 || h<8 || game_abs(x)+r>65532 || game_abs(y)+h>65532 || game_abs(z)+r>65532 {return 0;}
    if !fire_bins {
        // One per timber, spell, blast and shock crest, plus each wizard's
        // sea of fire, staff and free hand.
        fire_capacity=2048+shot_max+explosion_max+64+max_fighters*3+625;
        fire_nodes=alloc(fire_capacity*56);
        fire_bins=gui__zero(alloc(512*8),512*8);
    }
    if fire_count>=fire_capacity {return 0;}
    let d=render_root(dist2(x-camera_x,z-camera_z)+(y-camera_y)*(y-camera_y));
    let bin=fire_bins+as_min(511,d/250)*8;
    let v=fire_nodes+fire_count*56;fire_count=fire_count+1;
    game_vector(v,x/2,y/2,z/2);store64(v+24,r/2);store64(v+32,h/2);
    store64(v+40,params);store64(v+48,load64(bin));store64(bin,v);
}
fn fire_boxes() {
    fire_start=game_count(scene);
    if !fire_count {return 0;}
    let bucket=511;
    while bucket>=0 {
        let bin=fire_bins+bucket*8;
        let v=load64(bin);store64(bin,0);
        while v {
            let x=game_x(v);let y=game_y(v);let z=game_z(v);
            let r=load64(v+24);let h=load64(v+32);
            let p=game_vertices(scene)+game_count(scene)*16;
            game_box(scene,x-r,y-h,z-r,x+r,y+h,z+r,load64(v+40));
            let end=game_vertices(scene)+game_count(scene)*16;
            // The spare normal is the signed vector from centre to corner,
            // in the same 2 mm units as position. Works for either VR eye.
            while p<end {
                game_short(p+6,signed_short(p)-x);
                game_short(p+8,signed_short(p+2)-y);
                game_short(p+10,signed_short(p+4)-z);
                p=p+16;
            }
            v=load64(v+48);
        }
        bucket=bucket-1;
    }
    fire_count=0;
}
fn fire_plume(x,y,z,r,height,salt) {
    fire_volume(x,y+height/2,z,r,height/2,0x01000000|((salt&255)<<16));
}
fn burning_fx(c) {
    let seed_fx=fracture_hash(index_of(c));
    let age=load8(c+4);let height=2200+as_min(age,20)*31+seed_fx%370;
    let x=cx(c);let y=cy(c);let z=cz(c);
    let wind=0;
    if air_live {wind=air_flow(room_piece(c)+air_dy(room_air));}
    fire_volume(x,y+height/2,z,1130,height/2,0x02000000|((seed_fx&255)<<16)|(as_min(age*21,255)<<8));
    let i=0;
    while i<4 {
        let n=fracture_hash(seed_fx+i*977);
        let life=43+n%31;let t=(age+n/13)%life;
        let a=n%360000+t*1500;
        let d=410+n%290+t*4;
        let px=x+d*render__sin(a)/1000000;let pz=z+d*render__cos(a)/1000000;
        let py=y+550+t*(23+n%23);
        px=px+gas_u(wind)*t*t/8200;pz=pz+gas_w(wind)*t*t/8200;
        py=py+gas_v(wind)*t/124;
        let s=as_min(8,as_min(t,life-t));
        if s && t<=age {
            rod(px,py,pz,px-render__cos(a)/90000,py-5*s,pz+render__sin(a)/90000,s,1,3,0x03ff8b29);
        }
        i=i+1;
    }
}
fn fire_in_hand(x,y,z,r) {
    let v=point(0,x,y,z);
    fire_volume(game_x(v)*2,game_y(v)*2+r/2,game_z(v)*2,r*17/10,r*2,0x03000000);
}
fn fire_in_flight(id,x,y,z,dx,dy,dz,r) {
    let d=as_max(1,render_root(dist2(dx,dz)+dy*dy));
    let direction=((128+dx*127/d)<<16)|((128+dy*127/d)<<8)|(128+dz*127/d);
    // The head stays at the simulated bolt, even after a reflection. The
    // remaining five tag bits hold wake length and a stable flow variant.
    let b=bolt(id);
    let kind=4;let reach=r*7/2;let shift=r;
    if load64(b+KIND)==FLAME_JET {
        kind=7;reach=1150;shift=735;
    }
    // The king, a wizard and a reflected jet have different lifetimes.
    // Limit the wake to the space between the current caster and the bolt.
    let travelled=reach+shift;
    let owner=bolt_owner(b);
    if owner {
        let height=y-eye(owner);
        travelled=render_root(dist2(x-game_x(owner),z-game_z(owner))+height*height);
        if load64(b+BOUNCES) {travelled=as_max(0,travelled-810-r);}
    }
    let wake=as_min(7,travelled*7/(reach+shift));
    let tag=kind|(wake<<3)|((id&3)<<6);
    fire_volume(x-dx*shift/d,y-dy*shift/d,z-dz*shift/d,reach,reach,(tag<<24)|direction);
    if kind==7 {return 0;}
    let i=0;
    while i<15 {
        let hash=fracture_hash(i*173+id*379);
        let t=(clock_fx+hash%13)%13;
        let a=hash%360000;
        let tail=t*r/2;
        let spread=r*(13+t)/12;
        let px=x-dx*tail/d+render__sin(a)*spread/1000000;
        let py=y-dy*tail/d+render__cos(a)*spread/1000000+t*t;
        let pz=z-dz*tail/d+render__sin(a*3)*spread/1000000;
        let size=as_max(3,r*(14-t)/530);
        if travelled>tail {
            rod(px,py,pz,px-dx*r/(d*4),py-dy*r/(d*4),pz-dz*r/(d*4),size,1,3,0x03ffaf54);
        }
        i=i+1;
    }
}

// The boss's solid firestone is also a readable wind-up indicator.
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
fn charge_orb(x,y,z,power,close) {
    let r=75+power*4;
    // Leave the aiming line clear in the first-person view model.
    if close {r=r*3/5;}
    let spin=clock_fx*5100%360000;
    fire_in_hand(x,y,z,r);
    halo(x,y,z,r+39,r+39,5+power/15,spin,0x03ffd271);
    let i=0;
    while i<12 {
        let a=spin+i*30000;
        let h=(clock_fx*17+i*53)%660;
        let d=r+33+(660-h)*r/1100;
        let u=x+render__cos(a)*d/1000000;
        let v=y+render__sin(a)*d/1000000;
        let w=z+render__sin(a*2+spin)*d/1800000;
        let size=4+h/87;
        jewel(u,v,w,size,size*2,0x03ff9c30);
        i=i+1;
    }
    if power==fire_limit() {
        let t=(clock_fx*11)%155;
        let pulse=r+43+t*r/435;
        halo(x,y,z,pulse,pulse,12-t/14,spin,0x03ffe793);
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
    let i=0;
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
            let r=as_max(4,scale*(32-age)/66);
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
        if radius>0 && age>=0 && age<66 {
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
                // The expanding front slows while the hot gas rises.
                // Keep the fire and its cooling smoke in one volume.
                let expansion=1000-(1000*49)/((7+age)*(7+age));
                let r=radius*(413+expansion*42/100+age*3)/1000;
                let rise=radius*(63+age*13)/1000;
                let salt=fracture_hash(x*3+z*13+idx*709)&255;
                fire_volume(x,y+rise,z,r,r,0x05000000|(salt<<16)|(age<<8));
                // Brief pressure front at the base of the fire.
                if age<22 {
                    let rush=1000-ease_ticks(22-age,22);
                    let ring_r=radius*(280+1320*rush/1000)/1000;
                    let power=as_clamp((22-age)*75/22,0,255);
                    let floor=as_max(y-radius/6,55);
                    blast_flat_quad(x,floor,z,ring_r,0x77000000|(power<<16));
                }
            }
        }
        idx=idx+1;
    }
}
