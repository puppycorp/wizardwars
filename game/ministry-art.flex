// Visual identity for The Ministry: sculpted 9-wing two-storey wizard palace
// with distinct room palettes, 16 emerald Floo hearths, 9m golden Fountain,
// spinning Time-Room Astrolabe, library stacks, conservatory crystals and 28 memos.

fn ministry_deck_color(ix,iz) {
    let z_id=ministry_zone(ix,iz);
    if z_id==1 {return 0x024c384b;}
    if z_id==2 {return 0x022b426b;}
    if z_id==3 {return 0x02376b5e;}
    if z_id==4 {return 0x024e5666;}
    if z_id==5 {return 0x028e7250;}
    if z_id==6 {return 0x0254917e;}
    if z_id>=7 {return 0x022d5a4e;}
    return 0x0227574c;
}

fn ministry_seal(c) {
    vault_rune(c,374,480,504,0x09896132);
    vault_rune(c,330,439,510,0x21142824);
    vault_rune(c,286,391,516,0x09f0c264);
    vault_rune(c,266,371,522,0x210d352e);
    vault_rune(c,72,304,528,0x032cff9e);
    vault_rune(c,211,74,534,0x032cff9e);
    vault_rune(c,80,113,540,0x03e6fff2);
}

fn ministry_standard(x,y,z) {
    let z_id=ministry_zone(x/1000,z/1000);
    let cloth=0x05124b3c;let gem=0x032cff9e;
    if z_id==1 || z_id==8 {cloth=0x056b1d28;gem=0x03ffb842;}
    else if z_id==2 {cloth=0x05172d59;gem=0x035af1ef;}
    else if z_id==4 {cloth=0x053a3d4c;gem=0x03ffa349;}
    else if z_id==5 {cloth=0x056e4b2a;gem=0x03ffd678;}
    let angle=0;
    while angle<360000 {
        basis(x,y,z,angle,0);
        plane(-340,96,509,340,96,509,340,963,509,-340,963,509,0x09896132);
        plane(-311,120,515,311,120,515,311,942,515,-311,942,515,cloth);
        plane(-410,920,525,410,920,525,410,988,525,-410,988,525,0x09ffd678);
        vault_diamond(0,512,526,265,366,0x09ffc668);
        vault_diamond(0,512,532,220,310,cloth);
        vault_diamond(0,512,538,62,228,gem);
        vault_diamond(0,512,544,156,56,gem);
        angle=angle+180000;
    }
}

fn ministry_books_face(x,y,z,ix,iy,iz,side) {
    let dx=0;let dz=0;let a=0;
    if side==0 {dz=1;a=0;}
    else if side==1 {dx= -1;a=90000;}
    else if side==2 {dz= -1;a=180000;}
    else {dx=1;a=270000;}
    if load8(site(ix+dx,iy,iz+dz)) {return 0;}
    let h=fracture_hash(ix*371+iy*97+iz*131+side*53);
    let c1=0x058b2824;let c2=0x051c4e6b;
    if h%3==0 {c1=0x05185c43;c2=0x05b58435;}
    else if h%3==1 {c1=0x056a2c6b;c2=0x058f3428;}
    basis(x,y,z,a,0);
    plane(-410,180,502,410,180,502,410,430,502,-410,430,502,c1);
    plane(-410,580,502,410,580,502,410,830,502,-410,830,502,c2);
}

fn ministry_piece(c,x,y,z) {
    let k=load8(c);
    let ix=x/1000;let iy=y/1000;let iz=z/1000;
    let a=game_abs(ix);let b=game_abs(iz);
    let z_id=ministry_zone(ix,iz);
    if k==WOOD {
        let wood_col=0x0a6d3f25;let trim=0x09d6a358;
        if z_id==1 {wood_col=0x0a592b1e;}
        else if z_id==5 {wood_col=0x0a4d2f1c;trim=0x09c4914a;}
        else if z_id==6 {wood_col=0x0a5e442c;trim=0x093c8a72;}
        if load8(c+4) {wood_col=0x11493122;}
        column(x,z,y,1000,492,wood_col);
        if z_id==5 {
            column(x,z,y+910,90,504,trim);
            ministry_books_face(x,y,z,ix,iy,iz,0);
            ministry_books_face(x,y,z,ix,iy,iz,1);
            ministry_books_face(x,y,z,ix,iy,iz,2);
            ministry_books_face(x,y,z,ix,iy,iz,3);
        }else if z_id==6 {
            column(x,z,y+860,110,506,trim);
            if !load8(site(ix,iy+1,iz)) {
                column(x,z,y+970,38,440,0x02285442);
                basis(x,y+1040,z,0,0);
                jewel(0,120,0,150,240,0x034bffb4);
            }
        }else {
            column(x,z,y+80,72,504,0x212d211c);
            column(x,z,y+870,96,506,trim);
            if !load8(site(ix,iy+1,iz)) {
                column(x,z,y+966,42,522,0x0a8a5330);
                column(x,z,y+998,18,528,0x09f0c264);
            }
        }
        if load8(c+1)<85 {draw_splits(c,510);}
        return 1;
    }
    if k==ROCK {
        let base_c=0x021d4a41;let cap_c=0x02275c50;let dark_c=0x0213322c;
        if z_id==1 {base_c=0x02272638;cap_c=0x023a354e;dark_c=0x02181724;}
        else if z_id==2 {base_c=0x0218294a;cap_c=0x02243d6e;dark_c=0x020f1c36;}
        else if z_id==4 {base_c=0x02323744;cap_c=0x02444a5c;dark_c=0x021d2028;}
        else if z_id==5 {base_c=0x026e5339;cap_c=0x02896949;dark_c=0x024c3926;}
        else if z_id==6 {base_c=0x02387262;cap_c=0x024e917e;dark_c=0x02224d42;}
        column(x,z,y,1000,500,base_c);
        if y==0 || y==3000 || y==5000 {
            let h=y+676;if !y {h=0;}
            column(x,z,h,268,546,cap_c);
            column(x,z,h+98,48,558,0x09d8aa57);
            course(x,z,h+268,56,546,500,dark_c);
        }
        if y==2000 && ((b==12 && a==5) || (a==12 && b==5) || (b==35 && (a==7 || a==16)) ||
           (b==41 && (a==7 || a==16)) || (a==24 && (b==5 || b==24)) || (a==44 && b==0)) {
            lantern(x,z+596,y+228);lantern(x,z-596,y+228);
        }
        if y==5000 {ministry_standard(x,y,z);}
        if y==6000 {
            column(x,z,y+806,120,552,cap_c);
            column(x,z,y+926,74,556,0x09e2b360);
            if vault_height>9000 {
                let top=vault_height;
                column(x,z,7000,top-7500,455,base_c);
                column(x,z,11200,90,492,0x09d8aa57);
                column(x,z,top-620,240,510,cap_c);
                column(x,z,top-380,90,565,0x09f0c264);
                column(x,z,top-290,290,535,dark_c);
                lantern(x,z+535,10400);lantern(x,z-535,10400);
            }else {
                lantern(x,z,y+1000);
            }
        }
        if load8(c+1)<91 {draw_splits(c,505);}
        return 1;
    }
    let tint=0x02376b5c;let band_c=0x021f4239;let top_c=0x02447c6a;
    if z_id==1 {tint=0x02403a52;band_c=0x02272336;top_c=0x02564a6a;}
    else if z_id==2 {tint=0x022a4575;band_c=0x021a2d4e;top_c=0x023b5e99;}
    else if z_id==4 {tint=0x024e5668;band_c=0x211d222b;top_c=0x02646d82;}
    else if z_id==5 {tint=0x02987856;band_c=0x026a5138;top_c=0x02b3906a;}
    else if z_id==6 {tint=0x02599a86;band_c=0x02387262;top_c=0x0276bfa9;}
    if y==4000 && !load8(site(ix,5,iz)) {
        column(x,z,y,840,500,tint);
        column(x,z,y+840,62,516,0x09cf9e52);
        column(x,z,y+902,98,524,top_c);
        if load8(c+1)<76 {draw_splits(c,505);}
        return 1;
    }
    column(x,z,y,1000,500,tint);
    if y==0 || y==3000 || y==5000 {
        let h=y+820;if !y {h=0;}
        column(x,z,h,176,508,band_c);
        column(x,z,h+72,30,514,0x09e0b262);
    }
    if z_id==4 && y==1000 {
        column(x,z,y+280,110,512,0x211d222b);
        column(x,z,y+640,110,512,0x211d222b);
    }
    if z_id==2 && y==1000 && a<=24 {
        let glow=0x035af1ef;
        if (ix+iz)&1 {glow=0x03b87cff;}
        let side=0;
        while side<4 {
            basis(x,y,z,side*90000,0);
            vault_diamond(0,500,510,165,240,glow);
            side=side+1;
        }
    }
    let seal=(b==12 && a==3) || (a==12 && b==3) || (b==35 && a==15);
    if y==1000 && seal {
        let turn=0;if a==12 {turn=90000;}
        basis(x,y,z,turn,0);ministry_seal(c);
        basis(x,y,z,turn+180000,0);ministry_seal(c);
    }
    if load8(c+1)<76 {draw_splits(c,505);vault_chips(c,x,y,z);}
    return 1;
}

fn ministry_fountain() {
    // Monumental 9m-tall golden Ministry Fountain & concentric astrolabe rings.
    basis(0,0,0,0,0);
    band(0,2950,0,160,920,920,0x09d6a358);
    band(0,3110,0,110,1180,1180,0x09f5c874);
    band(0,3220,0,58,1050,1050,0x02184a40);
    loft(0,3260,0,460,460,0,4450,0,280,280,12,0x09f0c264);
    band(0,4450,0,145,880,880,0x09d8a556);
    loft(0,4595,0,240,240,0,5980,0,140,140,12,0x09ffe08c);
    band(0,5980,0,110,560,560,0x09e2b360);
    loft(0,6090,0,130,130,0,7020,0,62,62,10,0x09ffd678);
    halo(0,7850,0,1340,1340,46,0,0x09ffd678);
    halo(0,7850,0,980,980,32,0,0x032cff9e);
    jewel(0,7850,0,410,590,0x034bffb4);
    jewel(0,7850,0,195,295,0x03e8fff5);
    let i=0;
    while i<8 {
        let a=i*45000;
        let dx=render__sin(a)/1000;let dz=render__cos(a)/1000;
        if i%2==1 {
            rod(dx*35/100,3280,dz*35/100,dx*132/100,5280,dz*132/100,82,34,6,0x09f0c264);
            jewel(dx*136/100,5360,dz*136/100,72,102,0x03ffd678);
        }
        rod(dx*62/100,4560,dz*62/100,dx*340/100,150,dz*340/100,30,14,5,0x035ef2da);
        i=i+1;
    }
}

fn ministry_astrolabe() {
    // Centerpiece Celestial Astrolabe inside the East Department of Mysteries Time-Room.
    basis(33000,0,0,0,0);
    band(0,1950,0,150,860,860,0x0218294a);
    band(0,2100,0,110,980,980,0x09d8aa57);
    loft(0,2210,0,340,340,0,4350,0,190,190,10,0x09f0c264);
    band(0,4350,0,120,560,560,0x09e2b360);
    loft(0,4470,0,175,175,0,6500,0,75,75,8,0x09ffd678);
    halo(0,5800,0,1950,1950,48,0,0x09ffd678);
    halo(0,5800,0,1400,1400,36,0,0x035af1ef);
    jewel(0,5800,0,460,640,0x034d9dff);
    jewel(0,5800,0,220,320,0x03e6f7ff);
    let i=0;
    while i<4 {
        let a=i*45000;
        let dx=render__sin(a)*1650/1000000;
        let dz=render__cos(a)*1650/1000000;
        rod(-dx,4450,-dz,dx,7150,dz,32,32,5,0x09d8aa57);
        i=i+1;
    }
}

fn ministry_fireplace(x,z,facing) {
    basis(x,0,z,facing,0);
    plane(-1850,0,65,-1120,0,65,-1120,4200,65,-1850,4200,65,0x21121d1a);
    plane(1120,0,65,1850,0,65,1850,4200,65,1120,4200,65,0x21121d1a);
    plane(-1850,3350,74,1850,3350,74,1850,4200,74,-1850,4200,74,0x21121d1a);
    plane(-2020,4180,165,2020,4180,165,2020,4560,165,-2020,4560,165,0x09d8aa57);
    plane(-1320,3480,115,1320,3480,115,1320,3600,115,-1320,3600,115,0x09ffd678);
    vault_diamond(0,3840,128,235,285,0x032cff9e);
    plane(-1120,0,30,1120,0,30,1120,3350,30,-1120,3350,30,0x21050c0a);
    plane(-980,0,48,980,0,48,980,2240,48,-980,2240,48,0x0311a858);
    plane(-720,0,64,720,0,64,720,2760,64,-720,2760,64,0x031ce878);
    plane(-860,140,80,-150,140,80,-430,3080,80,-610,3080,80,0x038effb8);
    plane(-310,140,88,310,140,88,105,3260,88,-105,3260,88,0x03e6fff2);
    plane(150,140,80,860,140,80,610,2980,80,430,2980,80,0x038effb8);
    plane(-1480,12,80,1480,12,80,1480,12,1320,-1480,12,1320,0x0319c96c);
    lancet(0,4860,52,1750,5150,0x021b463d);
    lancet(0,5020,66,1380,4820,0x09896132);
    lancet(0,5220,80,1120,4460,0x210f2822);
    vault_diamond(0,8850,98,620,1040,0x032cff9e);
    vault_diamond(0,8850,112,280,520,0x03e6fff2);
}

fn ministry_ring_inlay(cx,cz,r_in,r_out,seg_col,trim_col) {
    let i=0;
    while i<16 {
        basis(cx,0,cz,i*22500,0);
        let tip=r_out;if i%2 {tip=(r_in+r_out)/2;}
        vault_paving(0,tip,-420,r_in,0,r_in/2,0,r_in/2,seg_col);
        vault_paving(0,tip,0,r_in/2,420,r_in,420,r_in,trim_col);
        vault_paving(-1150,r_out,1150,r_out,1190,r_out+180,-1190,r_out+180,trim_col);
        i=i+1;
    }
}

fn ministry_floor() {
    // Grand circular brass Ministry crest beneath the Fountain (r=8.2m).
    let i=0;
    while i<16 {
        basis(0,0,0,i*22500,0);
        let tip=8150;if i%2 {tip=5950;}
        vault_paving(0,tip,-580,2950,0,1280,0,1280,0x099d6b3b);
        vault_paving(0,tip,0,1280,580,2950,580,2950,0x09edbf74);
        vault_paving(-1520,8220,1520,8220,1560,8420,-1560,8420,0x09dbac67);
        i=i+1;
    }
    // Crimson-and-brass judicial ring inside the West Wizengamot Courtroom pit.
    ministry_ring_inlay(-33000,0,2400,4800,0x056b1d28,0x09edbf74);
    // Cyan-and-brass celestial star circle inside the East Department of Mysteries.
    ministry_ring_inlay(33000,0,2600,5200,0x031f7ca8,0x09ffd678);
    // Gilded concourse tracks along the central N-S and E-W naves.
    basis(0,0,0,0,0);
    let s= -1;
    while s<=1 {
        let u=s*5850;
        vault_paving(u-46,-46000,u-46,-8500,u+46,-8500,u+46,-46000,0x09cd9852);
        vault_paving(u-46,8500,u-46,46000,u+46,46000,u+46,8500,0x09cd9852);
        let w=s*3850;
        vault_paving(-25500,w-46,-8500,w-46,-8500,w+46,-25500,w+46,0x09cd9852);
        vault_paving(8500,w-46,25500,w-46,25500,w+46,8500,w+46,0x09cd9852);
        s=s+2;
    }
}

fn ministry_clerestory(i,tint,glass) {
    let x=i*10000;
    let y=11400;let angle=0;
    while angle<360000 {
        let next=angle+30000;
        let a=render__sin(angle)*1850/1000000;let b=render__cos(angle)*1850/1000000;
        let u=render__sin(next)*1850/1000000;let v=render__cos(next)*1850/1000000;
        let col=tint;if angle%60000 {col=glass;}
        plane(x,y,62,x,y,62,x+u,y+v,62,x+a,y+b,62,col);
        plane(x+a,y+b,72,x+u,y+v,72,x+u*118/100,y+v*118/100,72,x+a*118/100,y+b*118/100,72,0x09deae60);
        thread(x,y,90,x+a,y+b,90,34,0x21142824);
        angle=next;
    }
    vault_diamond(x,y,110,620,620,0x09f5b761);
    vault_diamond(x,y,122,420,420,glass);
    lancet(x,1200,24,2550,4200,0x0213322c);
    lancet(x,1420,42,2180,3880,0x098e693e);
    lancet(x,1620,58,1820,3520,tint);
    lancet(x,1820,72,1350,3180,glass);
}

fn ministry_walls(cutaway) {
    let b=vault_bound;let d=vault_depth;let h=vault_height;
    let wall=0x021b463d;
    if cutaway {h=2000;}
    // Sculpted non-rectangular perimeter border blocks matching ministry_outer_solids.
    let z= -48;
    while z<=48 {
        let x= -48;
        while x<=48 {
            if ministry_border(x,z) {
                let x0=x*1000-500;let z0=z*1000-500;
                stone(x0,0,z0,x0+1000,h,z0+1000,wall);
                if cutaway {
                    stone(x0,h,z0,x0+1000,h+120,z0+1000,0x0933ad86);
                }
            }
            x=x+1;
        }
        z=z+1;
    }
    if cutaway {return 1;}
    // 16 inward-facing towering emerald Floo fireplaces on flat wall segments.
    let side= -1;
    while side<=1 {
        let facing=270000;if side>0 {facing=90000;}
        let fz= -12000;
        while fz<=12000 {
            ministry_fireplace(side*47500,fz,facing);
            fz=fz+8000;
        }
        ministry_fireplace(side*37500,-25000,facing);
        ministry_fireplace(side*37500,25000,facing);
        ministry_fireplace(side*23500,-40500,facing);
        ministry_fireplace(side*23500,40500,facing);

        // Clerestory rose windows on North/South Sanctums and West/East apses.
        let i= -1;
        while i<=1 {
            let a_ns=0;if side>0 {a_ns=180000;}
            basis(0,0,side*d,a_ns,0);
            if side>0 {ministry_clerestory(i,0x03b85e24,0x03ffcf68);}
            else {ministry_clerestory(i,0x030e7c6a,0x034bffb4);}
            basis(side*b,0,0,facing,0);
            if side<0 {ministry_clerestory(i,0x03922430,0x03ff9d48);}
            else {ministry_clerestory(i,0x031a489e,0x035af1ef);}
            i=i+1;
        }
        side=side+2;
    }
    return 1;
}

fn ministry_chandelier(x,z,drop_y,scale) {
    let h=vault_height;
    basis(x,0,z,0,0);
    rod(0,h-180,0,0,drop_y,0,36*scale/100,36*scale/100,6,0x09c8964e);
    halo(0,drop_y-110,0,1450*scale/100,1450*scale/100,48*scale/100,0,0x09f0c264);
    halo(0,drop_y-520,0,820*scale/100,820*scale/100,32*scale/100,0,0x09ffd678);
    jewel(0,drop_y-260,0,220*scale/100,320*scale/100,0x03ffe79c);
    let k=0;
    while k<6 {
        let ang=k*60000;
        let r=1450*scale/100;
        jewel(render__sin(ang)*r/1000000,drop_y+20,render__cos(ang)*r/1000000,100*scale/100,138*scale/100,0x03ffcf68);
        k=k+1;
    }
}

fn ministry_roof() {
    let h=vault_height;
    // Merge contiguous Z rows with equal half-width so the sculpted roof fits the walls.
    let z= -47;
    while z<=47 {
        let hx=ministry_half_x(z);
        let z_end=z;
        while z_end<47 && ministry_half_x(z_end+1)==hx {z_end=z_end+1;}
        if hx>=0 {
            let rx=hx*1000+500;
            let lz=z*1000-500;
            let rz=z_end*1000+500;
            stone(-rx,h,lz,rx,h+500,rz,0x02122b26);
        }
        z=z_end+1;
    }
    // Transverse coffered ribs clipped to the palace silhouette.
    let rz= -39000;
    while rz<=39000 {
        let rx=ministry_half_x(rz/1000)*1000+500;
        stone(-rx,h-360,rz-240,rx,h,rz+240,0x021e463d);
        stone(-rx,h-382,rz-52,rx,h-360,rz+52,0x09c8964e);
        rz=rz+13000;
    }
    // Longitudinal ribs within the main nave and side wings.
    let lx= -26000;
    while lx<=26000 {
        let lim=37500;if game_abs(lx)<=13000 {lim=47500;}
        stone(lx-240,h-360,-lim,lx+240,h,lim,0x021e463d);
        stone(lx-52,h-382,-lim,lx+52,h-360,lim,0x09c8964e);
        lx=lx+13000;
    }
    // Octagonal gilded dome rib ring crowning the Central Rotunda.
    basis(0,0,0,0,0);
    halo(0,h-320,0,12500,12500,160,0,0x09c8964e);
    // Chandeliers spanning Central Rotunda, Courtroom, Mysteries, 4 Wings and Sanctums.
    ministry_chandelier(0,0,11500,115);
    ministry_chandelier(0,-38000,11600,90);
    ministry_chandelier(0,38000,11600,90);
    ministry_chandelier(-33000,0,11800,95);
    ministry_chandelier(33000,0,11800,95);
    ministry_chandelier(-27000,-27000,12300,74);
    ministry_chandelier(-27000,27000,12300,74);
    ministry_chandelier(27000,-27000,12300,74);
    ministry_chandelier(27000,27000,12300,74);
}

fn ministry_memos() {
    // Rotating celestial prophecy rings & 6 orbiting spheres inside East Mysteries.
    let spin=(clock_fx*900)%360000;
    basis(33000,5800,0,spin,28000);
    halo(0,0,0,2250,2250,34,0,0x035af1ef);
    basis(33000,5800,0,(360000-spin*3/2)%360000,-34000);
    halo(0,0,0,1700,1700,26,0,0x03b87cff);
    let p=0;
    while p<6 {
        let pa=(spin+p*60000)%360000;
        let px=33000+render__sin(pa)*2250/1000000;
        let pz=render__cos(pa)*2250/1000000;
        let py=5800+render__sin((pa*2)%360000)*550/1000000;
        basis(px,py,pz,0,0);
        let col=0x035af1ef;if p&1 {col=0x03ffd678;}
        jewel(0,0,0,130,130,col);
        p=p+1;
    }

    // 28 gliding enchanted parchment paper-plane memos sweeping the 16m airspace.
    let i=0;
    while i<28 {
        let speed=460+(i%6)*95;
        let a=(clock_fx*speed+i*12857)%360000;
        let b=(clock_fx*speed*2+i*33000)%360000;
        let rx=14000+(i%5)*4500;
        let rz=20000+(i%4)*5000;
        let x=render__sin(a)*rx/1000000;
        let z=render__cos(a)*rz/1000000;
        let y=9200+render__sin(b)*2200/1000000+(i%4)*550;
        let vx=render__cos(a)*rx/1000000;
        let vz= -render__sin(a)*rz/1000000;
        let yaw=angle_toward(vx,-vz);
        basis(x,y,z,yaw,0);
        let col=0x03fff0c2;
        if i%4==0 {col=0x039affd4;}
        plane(0,0,-380,-275,42,275,0,-48,185,0,0,-380,col);
        plane(0,0,-380,0,-48,185,275,42,275,0,0,-380,0x09ffe6b0);
        plane(0,0,-380,0,-48,185,-275,42,275,0,0,-380,0x09e8d3a8);
        plane(0,0,-380,275,42,275,0,-48,185,0,0,-380,col);
        i=i+1;
    }
}
