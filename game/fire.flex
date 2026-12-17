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
fn blast_fx(flash) {
    let radius=load64(flash+32);let age=clock_fx-load64(flash+24);
    if !radius || age<0 || age>=30 {return 0;}
    let x=game_x(flash);let y=game_y(flash);let z=game_z(flash);
    let scale=radius/100;let rush=1000-ease_ticks(18-age,18);
    let wave=radius*(180+820*rush/1000)/1000;
    if age<15 {
        let r=radius*(15-age)/48;
        fire_core(x,y+age*43,z,r);
    }
    if age<19 {
        let base=game_count(scene);
        let floor=as_max(y-radius/6,61);
        game_quad(scene,(x-wave)/2,floor/2,(z-wave)/2,(x-wave)/2,floor/2,(z+wave)/2,
             (x+wave)/2,floor/2,(z+wave)/2,(x+wave)/2,floor/2,(z-wave)/2,
             0x1a000000|((255-age*13)<<16));
        encode_uv(base);
    }
    let i=0;
    while i<13 {
        let angle=i*137500+(x+z)%360000;
        let d=wave*(430+i*47%540)/1000;
        let dx=render__cos(angle)*d/1000000;let dz=render__sin(angle)*d/1000000;
        let h=scale*(30-age)*(24+(i*31)%29)/72;
        let v=y+age*scale/3;
        if age<24 {
            fire_sprite(x+dx*3/4,v-h*3/4,z+dz*3/4,h*4/5,h*3,i*39,1);
        }
        let rise=age*(53+(i*37)%86+scale)-age*age*5;
        if rise>0 {
            let r=as_max(7,scale*(30-age)/22);
            if i%3==0 && y<radius/2 {
                jewel(x+dx,y+rise,z+dz,r*2,r*3,0x183e2d38);
            }else {
                rod(x+dx,y+rise,z+dz,x+dx*4/5,y+rise*4/5,z+dz*4/5,r,1,5,0x03ffce63);
            }
        }
        i=i+1;
    }
}
