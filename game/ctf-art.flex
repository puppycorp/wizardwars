// 3D Capture the Flag pedestals, billowing double-sided swallowtail banners,
// carrier back-mounted flags, dropped return rings and vertical beacons.
fn ctf_cloth_color(side) {
    if side==2 {return 0x05a82438;}
    return 0x051a62b8;
}
fn ctf_glow_color(side) {
    if side==2 {return 0x03ff5442;}
    return 0x034ee8ff;
}
fn ctf_floor_ring(radius,width,y,col) {
    let i=0;let a=1000000;let b=0;let unit=section(24);
    let inner=radius-width;
    while i<24 {
        let f=load64(unit+i*16);let g=load64(unit+i*16+8);
        plane(a*inner/1000000,y,b*inner/1000000,
              a*radius/1000000,y,b*radius/1000000,
              f*radius/1000000,y,g*radius/1000000,
              f*inner/1000000,y,g*inner/1000000,col);
        plane(f*inner/1000000,y,g*inner/1000000,
              f*radius/1000000,y,g*radius/1000000,
              a*radius/1000000,y,b*radius/1000000,
              a*inner/1000000,y,b*inner/1000000,col);
        i=i+1;a=f;b=g;
    }
}
fn draw_ctf_pedestal(side) {
    let bz=ctf_base_z(side);let by=ground_y(0,bz);
    let glow=ctf_glow_color(side);
    let home=load64(flag_at(side-1)+FLAG_STATE)==FLAG_HOME;
    let ring_col=0x09605060;
    if home {ring_col=glow;}
    basis(0,by,bz,0,0);
    band(0,0,0,65,980,980,0x02464152);
    band(0,65,0,48,790,790,0x098e6a3c);
    band(0,113,0,45,620,620,0x02595368);
    band(0,158,0,26,480,480,brass);
    ctf_floor_ring(1620,105,34,ring_col);
    ctf_floor_ring(1120,42,42,0x09ffd678);
    let i=0;
    while i<4 {
        let a=i*90000+45000;
        let rx=render__sin(a)*1560/1000000;let rz=render__cos(a)*1560/1000000;
        jewel(rx,120,rz,64,96,ring_col);
        i=i+1;
    }
}
fn draw_ctf_banner(cloth,glow,pole_h,sway_seed) {
    let top=pole_h;
    // Brass pole, collar and crystal finial.
    rod(0,0,0,0,top,0,34,26,6,brass);
    band(0,top-950,0,38,52,52,0x09ffd678);
    band(0,top-120,0,38,52,52,0x09ffd678);
    jewel(0,top+105,0,72,115,glow);
    jewel(0,top+105,0,36,56,0x03fff5c2);
    // Double-sided 5-segment billowing swallowtail cloth.
    let segs=5;let span=920;let upper=top-130;let lower=top-920;
    let i=0;let px=28;let pz=0;
    while i<segs {
        let nx=28+(i+1)*span/segs;
        let wave=render__sin((clock_fx*9000+i*62000+sway_seed)%360000)*85*(i+1)/(1000000*segs);
        let droop0=i*18;let droop1=(i+1)*18;
        let lo0=lower-droop0;let lo1=lower-droop1;
        if i==segs-1 {
            // Swallowtail notch at the trailing tip.
            let mid=(upper-droop1+lo1)/2;
            let back=nx-180;
            plane(px,upper-droop0,pz,nx,upper-droop1,wave,back,mid,wave,px,lo0,pz,cloth);
            plane(px,lo0,pz,back,mid,wave,nx,upper-droop1,wave,px,upper-droop0,pz,cloth);
            plane(px,lo0,pz,back,mid,wave,nx,lo1,wave,px,lo0,pz,cloth);
            plane(px,lo0,pz,nx,lo1,wave,back,mid,wave,px,lo0,pz,cloth);
            plane(px,upper-droop0-24,pz,nx,upper-droop1-24,wave,nx,upper-droop1+14,wave,px,upper-droop0+14,pz,0x09ffd678);
            plane(px,upper-droop0+14,pz,nx,upper-droop1+14,wave,nx,upper-droop1-24,wave,px,upper-droop0-24,pz,0x09ffd678);
        }else {
            plane(px,upper-droop0,pz,nx,upper-droop1,wave,nx,lo1,wave,px,lo0,pz,cloth);
            plane(px,lo0,pz,nx,lo1,wave,nx,upper-droop1,wave,px,upper-droop0,pz,cloth);
            // Gold top and bottom trim strips.
            plane(px,upper-droop0-24,pz,nx,upper-droop1-24,wave,nx,upper-droop1+14,wave,px,upper-droop0+14,pz,0x09ffd678);
            plane(px,upper-droop0+14,pz,nx,upper-droop1+14,wave,nx,upper-droop1-24,wave,px,upper-droop0-24,pz,0x09ffd678);
            plane(px,lo0-14,pz,nx,lo1-14,wave,nx,lo1+24,wave,px,lo0+24,pz,0x09ffd678);
            plane(px,lo0+24,pz,nx,lo1+24,wave,nx,lo1-14,wave,px,lo0-14,pz,0x09ffd678);
            if i==1 {
                let cy=(upper+lower)/2-droop0-10;
                plane(px+10,cy,pz+12,(px+nx)/2,cy-150,(pz+wave)/2+12,nx-10,cy,wave+12,(px+nx)/2,cy+150,(pz+wave)/2+12,0x09ffd678);
                plane(px+10,cy,pz-12,(px+nx)/2,cy+150,(pz+wave)/2-12,nx-10,cy,wave-12,(px+nx)/2,cy-150,(pz+wave)/2-12,0x09ffd678);
            }
        }
        px=nx;pz=wave;
        i=i+1;
    }
}
fn draw_ctf() {
    draw_ctf_pedestal(1);
    draw_ctf_pedestal(2);
    let max_beam=11500;
    if indoor_arena() {max_beam=vault_height-300;}
    let f=0;
    while f<2 {
        let fl=flag_at(f);let st=load64(fl+FLAG_STATE);
        let side=f+1;
        let cloth=ctf_cloth_color(side);let glow=ctf_glow_color(side);
        if st==FLAG_HOME {
            let x=load64(fl+FLAG_X);let y=load64(fl+FLAG_Y)+180;let z=load64(fl+FLAG_Z);
            let spin=(clock_fx*1200+f*90000)%360000;
            basis(x,y,z,spin,0);
            draw_ctf_banner(cloth,glow,2550,f*110000);
            let beam_top=as_max(y+2900,max_beam);
            if indoor_arena() {beam_top=as_min(beam_top,max_beam);}
            if beam_top>y+2700 {
                basis(x,0,z,0,0);
                thread(0,y+2680,0,0,beam_top,0,38,glow);
            }
        }else if st==FLAG_CARRIED {
            let cid=load64(fl+FLAG_CARRIER);
            if cid>=0 && cid<ctf_roster() {
                let c=actor(cid);
                if living(c) {
                    let yaw=load64(c+YAW);
                    let sn=render__sin(yaw);let cs=render__cos(yaw);
                    let h=load64(c+32);
                    let base_y=game_y(c)+h*42/100;
                    if !(hide_body && c==observed) {
                        let ox=game_x(c)-sn*260/1000000;
                        let oz=game_z(c)+cs*260/1000000;
                        basis(ox,base_y,oz,(yaw+90000)%360000,-12000);
                        draw_ctf_banner(cloth,glow,1950,f*110000+40000);
                    }
                    let bx=game_x(c);let bz=game_z(c);
                    let start_y=game_y(c)+h+750;
                    let beam_top=max_beam;
                    if arena_id==VAULT {beam_top=as_min(beam_top,vault_height-250);}
                    if beam_top>start_y {
                        basis(bx,0,bz,0,0);
                        thread(0,start_y,0,0,beam_top,0,34,glow);
                    }
                }
            }
        }else {
            let x=load64(fl+FLAG_X);let y=load64(fl+FLAG_Y);let z=load64(fl+FLAG_Z);
            let spin=(clock_fx*2100+f*70000)%360000;
            basis(x,y+120,z,spin,15000);
            draw_ctf_banner(cloth,glow,2150,f*110000+80000);
            basis(x,y,z,0,0);
            let frac=load64(fl+FLAG_RETURN);
            let ring_r=450+frac*900/ctf_return_ticks;
            let pulse=glow;if ((clock_fx/8)&1) {pulse=0x03ffe877;}
            ctf_floor_ring(ring_r,68,36,pulse);
            let beam_top=max_beam;
            if arena_id==VAULT {beam_top=as_min(beam_top,vault_height-250);}
            if beam_top>y+2300 {
                thread(0,y+2300,0,0,beam_top,0,46,pulse);
            }
        }
        f=f+1;
    }
    basis(0,0,0,0,0);
}
