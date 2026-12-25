global trim_work=0;
// Clip ornaments to surviving exterior faces. Use the same rectangles
// as collision so no brass, paint or rune bridges an opening. Zero is
// the paving, positive pointers name a site, negatives a stair tread.
fn vault_trim(owner,axis,a,b,c,d,col) {
    if (!owner && !crater_cells) || (owner>0 && !fracture_shape(shapes,owner)) {
        return face(a,b,c,d,col);
    }
    if !trim_work {trim_work=fracture_clipper();}
    let i=0;let end=terrain_contacts;let side=axis+24;let bound=0;
    let u=0;let v=16;
    if owner<0 {
        let id= -owner-1;let span=stair_ranges+id*16;
        i=load64(span);end=load64(span+8);bound=stair_height(id);
        if axis==16 {
            bound=stair_z(id);
            if (id/vault_steps)&1 {side=16;}else {bound=bound+vault_stair_run;}
        }
    }else if owner {
        i=terrain_contacts;end=load64(solids);
        let centre=cx(owner);if axis==16 {centre=cz(owner);}
        if axis==8 {bound=piece_top(owner);}
        else if load64(a+axis)*2<centre {side=axis;bound=centre-500;}
        else {bound=centre+500;}
    }
    if axis==0 {u=8;}
    if axis==16 {v=8;}
    let touched=0;
    while i<end {
        let span=solids+16+i*48;
        if owner<=0 || load64(solid_cells+i*8)==owner {
            touched=1;
            if load64(span+side)==bound {
                fracture_patch(scene,trim_work,a,b,c,d,axis,load64(span+u)/2,load64(span+v)/2,
                    load64(span+24+u)/2,load64(span+24+v)/2,col);
            }
        }else if touched {return 1;}
        i=i+1;
    }
    return 1;
}
fn vault_paving(ax,az,bx,bz,cx,cz,dx,dz,col) {
    vault_trim(0,8,point(0,ax,4,az),point(1,bx,4,bz),point(2,cx,4,cz),point(3,dx,4,dz),col);
}
fn vault_rune(owner,w,h,z,col) {
    let axis=16;if yaw_sin {axis=0;}
    vault_trim(owner,axis,point(0,-w,500,z),point(1,0,500-h,z),point(2,w,500,z),point(3,0,500+h,z),col);
}
// All interior details are drawn by their owning cell. Even the arch
// fascias and the sigils disappear with the piece that carries them.
fn vault_diamond(x,y,z,w,h,col) {
    plane(x-w,y,z,x,y-h,z,x+w,y,z,x,y+h,z,col);
}
fn vault_seal(c) {
    vault_rune(c,374,480,504,0x09896132);
    vault_rune(c,330,439,510,0x21261d28);
    vault_rune(c,286,391,516,0x09ffd678);
    vault_rune(c,266,371,522,0x211c364d);
    vault_rune(c,72,304,528,0x035af1ef);
    vault_rune(c,211,74,534,0x035af1ef);
    vault_rune(c,80,113,540,0x03fff2bd);
}
// Boots use the real tread contacts. Bend the knees as the leading foot
// steps up so the shoulders and camera follow the pitch of the stairs.
// Derive this from position so a paused or rewound view is identical.
fn vault_stair_bend(p) {
    if !vault_upstairs || !game_grounded(p) || !game_y(p) || load64(p+STANCE)==2 {return 0;}
    let r=load64(p+24);let z=game_z(p);let x=game_x(p);
    if vault_tread(x,z,r)!=game_y(p) {return 0;}
    let bottom=vault_stair_bottom();
    if stair_flights>4 && game_abs(x)>=vault_stair_x2-1500-r && game_abs(x)<=vault_stair_x2+1500+r &&
        game_abs(z)>=vault_stair_top2-r && game_abs(z)<=vault_stair_bottom2()+r {
        bottom=vault_stair_bottom2();
    }
    let travel=bottom-game_abs(z)+r;
    let slope=travel*vault_deck_y/(vault_stair_run*vault_steps);
    return as_max(0,game_y(p)-slope);
}
fn view_eye(p) {
    if vr_mode || tumbling(p) {return eye(p);}
    return eye(p)-vault_stair_bend(p);
}
fn stair_band(id,axis,x0,y0,z0,x1,y1,z1,col) {
    vault_trim(-id-1,axis,point(0,x0,y0,z0),point(1,x0,y1,z1),
        point(2,x1,y1,z1),point(3,x1,y0,z0),col);
}
fn broken_step(id,x,h,low,high,side,runner) {
    if !cut_mesh {cut_mesh=fracture_mesher();}
    let j=0;
    while j<12 && j/3*1000<h {
        let c=stair_site(id,j);
        if load8(c) {
            let m=fracture_shape(stair_shapes,c);let u=x-1500+j%3*1000;
            let y=j/3*1000;let top=as_min(h,y+1000);
            if m {fracture_mesh(scene,cut_mesh,m,u,y,low,u+1000,top,high,2,0x02556980,0x31343b50,0x31758193);}
            else {stone(u,y,low,u+1000,top,high,0x02556980);}
        }
        j=j+1;
    }
    basis(x,h,0,0,0);
    let front=high+16;if side<0 {front=low-16;}
    stair_band(id,8,-845,6,low,845,6,high,runner);
    stair_band(id,16,-845,-248,front,845,0,front,runner);
    stair_band(id,16,-1500,-54,front-side*2,1500,0,front-side*2,0x09d6a362);
    let sign= -1;
    while sign<=1 {
        let u=758*sign;
        stair_band(id,8,u-22,10,low,u+22,10,high,0x09f5c779);
        stair_band(id,16,u-22,-248,front+side*7,u+22,0,front+side*7,0x09deab59);
        u=1370*sign;
        stair_band(id,8,u-55,12,low+68,u+55,12,high-68,0x03ffc76d);
        sign=sign+2;
    }
}
fn vault_step_art_at(group,x,y,z0,z1,side) {
    let front=z1;if side<0 {front=z0;}
    let runner=0x02561f38;
    if side<0 {runner=0x02155766;}
    if arena_id==MINISTRY {
        runner=0x026b1d28;
        if side<0 {runner=0x02115743;}
    }
    let id=stair_id_at(group,y*vault_steps/vault_deck_y-1,x,side);
    if load8(stair_damage+id) {return broken_step(id,x,y,z0,z1,side,runner);}
    stone(x-1500,0,z0,x+1500,y,z1,0x02556980);
    stone(x-1500,y-54,front-14,x+1500,y,front+14,0x09d6a362);
    stone(x-845,y,z0,x+845,y+6,z1,runner);
    stone(x-845,y-248,front-18,x+845,y,front+18,runner);
    let i= -1;
    while i<=1 {
        let u=x+758*i;
        stone(u-22,y,z0,u+22,y+10,z1,0x09f5c779);
        stone(u-22,y-248,front-24,u+22,y,front+24,0x09deab59);
        u=x+1370*i;
        stone(u-55,y,z0+68,u+55,y+12,z1-68,0x03ffc76d);
        i=i+2;
    }
}
fn vault_stair_art() {
    let i=0;
    while i<vault_steps {
        let high=vault_step_edge(i);let low=vault_step_edge(i+1);let y=vault_step_y(i);
        let x= -vault_stair_x;
        while x<=vault_stair_x {
            vault_step_art_at(0,x,y,low,high,1);vault_step_art_at(0,x,y,-high,-low,-1);
            x=x+vault_stair_x*2;
        }
        if stair_flights>4 {
            let high2=vault_step_edge2(i);let low2=vault_step_edge2(i+1);
            x= -vault_stair_x2;
            while x<=vault_stair_x2 {
                vault_step_art_at(1,x,y,low2,high2,1);vault_step_art_at(1,x,y,-high2,-low2,-1);
                x=x+vault_stair_x2*2;
            }
        }
        i=i+1;
    }
}
fn vault_pier(c,x,y,z) {
    column(x,z,y,1000,489,0x0a8c482a);
    column(x,z,y+32,97,508,0x218a582e);
    column(x,z,y+871,97,508,0x218a582e);
    if y==2000 {
        let soffit=vault_deck_y-vault_deck_thickness;
        column(x,z,y+1000,soffit-y-1000,490,0x0a75432d);
        course(x,z,soffit-360,240,490,565,0x0a93502b);
        column(x,z,soffit-120,64,567,0x09896132);
        column(x,z,soffit-56,56,567,0x09d6a362);
    }
    let side=0;
    while side<4 {
        basis(x,y,z,side*90000,0);
        let i= -1;
        while i<=1 {
            let u=i*400;
            plane(u-42,0,498,u+42,0,498,u+42,1000,498,u-42,1000,498,0x09d49d51);
            i=i+2;
        }
        if y==1000 && !vault_supports {vault_seal(c);}
        else if !vault_supports || !y {
            vault_diamond(0,500,500,177,308,0x21694129);
            vault_diamond(0,500,506,75,204,0x03ffa349);
        }
        side=side+1;
    }
    if load8(c+1)<78 {draw_splits(c,512);}
}
fn vault_standard(x,y,z) {
    let cloth=0x05892438;let gem=0x03ffb035;
    if z<0 {cloth=0x05105270;gem=0x0341eaf2;}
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
fn vault_deck(c,x,z) {
    let h=vault_deck_y;
    let bridge=load8(c)==BRIDGE;
    let floor=0x02878a94;let timber=0x0a75432d;
    if arena_id==MINISTRY && !bridge {floor=ministry_deck_color(x/1000,z/1000);}
    if bridge {floor=0x0ab7713f;timber=0x0a97502a;}
    if load8(c+1)<55 {floor=0x0259463e;}
    // Both the joists visible from below and the boards walked on above
    // belong to this tile. The cut mesh takes over on the first hit.
    column(x,z,h-vault_deck_thickness,vault_deck_thickness-201,500,timber);
    column(x,z,h-201,46,500,0x09896134);
    column(x,z,h-155,155,500,floor);
    if bridge {
        let i= -250;
        while i<=250 {
            stone(x+i-9,h,z-500,x+i+9,h+4,z+500,0x21331b1a);
            i=i+250;
        }
        let s= -1;if z>0 {s=1;}
        if z {
            let w=z+392*s;
            stone(x-500,h,w-42,x+500,h+8,w+42,0x09efb65c);
            column(x,w,h+8,12,39,0x03ffab38);
        }
        if !x {
            basis(x,h-451,z,0,90000);
            vault_diamond(0,0,0,380,388,0x09e9b766);
            vault_diamond(0,0,-6,273,284,0x212a242a);
            vault_diamond(0,0,-12,88,228,0x0348e5fd);
            vault_diamond(0,0,-14,203,68,0x0348e5fd);
        }
    }else {
        // Gilt borders also trace newly broken edges.
        let side=0;
        while side<4 {
            let a=side*90000;
            let ix=x/1000-render__sin(a)/1000000;let iz=z/1000+render__cos(a)/1000000;
            if !load8(site(ix,3,iz)) && !vault_tread(ix*1000,iz*1000,499) {
                basis(x,h,z,a,0);
                plane(-500,6,386,-500,6,452,500,6,452,500,6,386,0x09e3b468);
                plane(-500,-343,504,500,-343,504,500,-295,504,-500,-295,504,0x09c29652);
            }
            side=side+1;
        }
    }
}
fn vault_arch(u) {
    // The three stones of each lintel share a pointed, gilt moulding.
    let i= -500;
    while i<500 {
        let a=game_abs(u+i);let b=game_abs(u+i+250);
        let y=843-a*3/10-a*a/5220;let v=843-b*3/10-b*b/5220;
        plane(i,0,504,i+250,0,504,i+250,v,504,i,y,504,0x022f384e);
        plane(i,y,510,i+250,v,510,i+250,v+109,510,i,y+109,510,0x09795135);
        plane(i,y+69,516,i+250,v+69,516,i+250,v+102,516,i,y+102,516,0x09ffd58a);
        i=i+250;
    }
    if !u {
        vault_diamond(0,650,522,195,338,0x09966831);
        vault_diamond(0,650,528,121,251,0x211e2c47);
        vault_diamond(0,650,534,64,158,0x03ffbb52);
    }
}
// Rough edges on the exposed courses of a hole. Keep the broken lip
// within a few centimetres of the collision face, even on a narrow sill.
fn vault_chips(c,x,y,z) {
    let a=0;
    if game_abs(x)==8000 {a=90000;}
    let face=0;
    while face<2 {
        let edge=0;
        while edge<4 {
            let turn=edge*90000;
            let dx= -render__sin(turn)/1000000;let dy=render__cos(turn)/1000000;
            let ix=(x/1000)+dx*render__cos(a)/1000000;
            let iz=(z/1000)+dx*render__sin(a)/1000000;
            let iy=y/1000+dy;
            if iy>=0 && iy<7 && iy<vault_height/1000 && !load8(site(ix,iy,iz)) {
                basis(x,y+500,z,a,0);
                roll_sin=render__sin(turn);roll_cos=render__cos(turn);
                let i= -500;
                while i<500 {
                    let hash=fracture_hash(index_of(c)*339+edge*83+i+face*367);
                    let end=as_min(500,i+138+hash%186);
                    let mid=(i+end)/2;let crest=508+(hash/7)%51;
                    let toe=394+(hash/19)%88;
                    plane(i,489,516,mid,toe,518,end,489,516,mid,crest,476,0x31776355);
                    plane(i,489,516,mid,crest,476,mid+28,501,220,i,501,306,0x31c8a980);
                    plane(mid,crest,476,end,489,516,end,501,314,mid+28,501,220,0x319c7d61);
                    i=end;
                }
            }
            edge=edge+1;
        }
        a=a+180000;face=face+1;
    }
}
fn vault_cut_trim(c,x,y,z) {
    let a=game_abs(x/1000);let b=game_abs(z/1000);
    let seal=(b==5 && (a==0 || a==11)) || (a==8 && (b==7 || b==15));
    let upper=vault_upstairs && a==12 && b==9 && y==5000;
    if load8(c)==BRICK && ((y==1000 && seal) || upper) {
        let turn=0;if a==8 {turn=90000;}
        basis(x,y,z,turn,0);vault_seal(c);
        basis(x,y,z,turn+180000,0);vault_seal(c);
    }
    if load8(c)==BRIDGE && z {
        let t=392;if z<0 {t= -392;}
        basis(x,vault_deck_y,z,0,0);
        vault_trim(c,8,point(0,-500,8,t-42),point(1,-500,8,t+42),
            point(2,500,8,t+42),point(3,500,8,t-42),0x09efb65c);
    }
}
fn vault_piece(c,x,y,z) {
    let a=game_abs(x/1000);let b=game_abs(z/1000);
    if load8(c)==ROCK {
        column(x,z,y,1000,500,0x02414b65);
        if y==0 || y==3000 || y==5000 {
            let h=y+676;if !y {h=0;}
            column(x,z,h,268,545,0x02666c7a);
            column(x,z,h+98,46,557,0x09ca9650);
            course(x,z,h+268,56,545,500,0x02313a50);
        }
        if y==2000 && b==5 && (a==2 || a==6 || a==14) {
            lantern(x,z+596,y+228);lantern(x,z-596,y+228);
        }
        if vault_upstairs && y==5000 {vault_standard(x,y,z);}
        if vault_upstairs && y==6000 {
            column(x,z,y+806,120,552,0x02666c7a);
            column(x,z,y+926,74,556,0x09dda754);
            lantern(x,z,y+1000);
        }
        if load8(c+1)<91 {draw_splits(c,505);}
        return 1;
    }
    let tint=0x02dac09d;
    if y>=4000 && !vault_upstairs {tint=0x02737380;}
    if vault_upstairs && y==4000 && !load8(site(x/1000,5,z/1000)) {
        column(x,z,y,850,500,0x0256677d);column(x,z,y+850,58,514,0x09b8884e);
        column(x,z,y+908,92,520,0x02707581);
        if load8(c+1)<76 {draw_splits(c,505);}
        return 1;
    }
    column(x,z,y,1000,500,tint);
    if y==0 || y==3000 || y==5000 {
        let h=y+820;if !y {h=0;}
        column(x,z,h,176,508,0x0246536c);
        column(x,z,h+72,29,512,0x09d6ae6e);
    }
    let door=b==5 && a>=3 && a<=5;
    let side_door=a==8 && (b<=1 || (b>=10 && b<=12));
    let seal=(b==5 && (a==0 || a==11)) || (a==8 && (b==7 || b==15));
    let upper_seal=vault_upstairs && a==12 && b==9 && y==5000;
    if (y==1000 && seal) || upper_seal || (y==4000 && !vault_upstairs && (door || side_door)) {
        let turn=0;let u=(a-4)*1000;
        if x<0 {u= -u;}
        if a==8 {
            turn=90000;u=z;
            if b>1 {u=(b-11)*1000;if z<0 {u= -u;}}
        }
        basis(x,y,z,turn,0);
        if y==1000 || upper_seal {vault_seal(c);}else {vault_arch(u);}
        basis(x,y,z,turn+180000,0);
        if y==1000 || upper_seal {vault_seal(c);}else {vault_arch(-u);}
    }
    if load8(c+1)<76 {draw_splits(c,505);vault_chips(c,x,y,z);}
}

// Fixed outer shell. Long windows use three panes and traceries so that
// the warm and cool ends of the room remain legible across the hall.
fn vault_rose(x,tint,glass) {
    let y=6810;let angle=0;
    while angle<360000 {
        let next=angle+15000;
        let a=render__sin(angle)/1000;let b=render__cos(angle)/1000;
        let u=render__sin(next)/1000;let v=render__cos(next)/1000;
        let col=tint;if angle%30000 {col=glass;}
        plane(x+a*6/5,y+b*6/5,46,x+u*6/5,y+v*6/5,46,x+u*3/2,y+v*3/2,46,x+a*3/2,y+b*3/2,46,0x02313b57);
        plane(x+a*6/5,y+b*6/5,55,x+u*6/5,y+v*6/5,55,x+u*13/10,y+v*13/10,55,x+a*13/10,y+b*13/10,55,0x09deae60);
        plane(x,y,62,x,y,62,x+u*6/5,y+v*6/5,62,x+a*6/5,y+b*6/5,62,col);
        plane(x+a/2,y+b/2,70,x+u/2,y+v/2,70,x+u*3/5,y+v*3/5,70,x+a*3/5,y+b*3/5,70,0x21232338);
        thread(x,y,90,x+a*6/5,y+b*6/5,90,25,0x21241e34);
        if !(angle%30000) {vault_diamond(x+a,y+b,122,99,124,0x03ffeeb4);}
        angle=next;
    }
    vault_diamond(x,y,129,444,444,0x09f5b761);
    vault_diamond(x,y,136,380,380,0x2114233f);
    vault_diamond(x,y,142,114,327,glass);vault_diamond(x,y,148,327,113,glass);
}
fn vault_window(i,tint,glass) {
    let x=i*7000;
    if vault_upstairs {vault_rose(x,tint,glass);}
    lancet(x,440,14,2070,2020,0x02232a43);
    lancet(x,546,28,1860,1930,0x098e693e);
    lancet(x,650,42,1740,1820,0x21172236);
    let k= -1;
    while k<=1 {
        let v=x+k*1030;let h=2450-game_abs(k)*840;
        lancet(v,847,56,410,h,tint);
        lancet(v,960,68,295,h-100,glass);
        plane(v-29,920,80,v+29,920,80,v+29,h+1340,80,v-29,h+1340,80,0x212a2e3c);
        plane(v-420,1790,84,v+420,1790,84,v+420,1855,84,v-420,1855,84,0x212a2e3c);
        vault_diamond(v,1820,94,218,347,0x09875c30);
        vault_diamond(v,1820,102,134,236,0x03fff1c8);
        k=k+1;
    }
    vault_diamond(x,4380,60,335,462,0x09fbd48a);
    vault_diamond(x,4380,70,275,390,tint);
    vault_diamond(x,4380,80,106,267,0x03fff4ce);
}
fn vault_walls(cutaway) {
    let b=vault_bound;let h=vault_height;let wall=0x02424e69;
    if cutaway {h=2000;}
    let side= -1;
    while side<=1 {
        let d=side*(vault_depth+500);
        stone(-b-1000,0,d-500,b+1000,h,d+500,wall);
        d=side*(b+500);
        stone(d-500,0,-vault_depth,d+500,h,vault_depth,wall);
        let i= -2;
        while i<=2 && !cutaway {
            let a=0;if side>0 {a=180000;}
            basis(0,0,side*vault_depth,a,0);
            if side>0 {vault_window(i,0x03d16a2a,0x03ffbb5a);}
            else {vault_window(i,0x031d75ac,0x035addf3);}
            basis(side*b,0,0,a+270000,0);
            vault_window(i,0x0336488a,0x037a98ef);
            let u=i*7000+3500;
            column(u,side*(vault_depth+310),0,h,460,0x0260677d);
            column(side*(b+310),u,0,h,460,0x0260677d);
            i=i+1;
        }
        side=side+2;
    }
}
fn vault_floor() {
    // Radial compass in the centre and a pair of brass tracks through
    // each entrance. These sit below the moving contact shadows.
    let i=0;
    while i<16 {
        basis(0,0,0,i*22500,0);
        let tip=3270;if i%2 {tip=2220;}
        vault_paving(0,tip,-289,1130,0,484,0,484,0x099d6b3b);
        vault_paving(0,tip,0,484,289,1130,289,1130,0x09edbf74);
        vault_paving(-675,3400,675,3400,690,3472,-690,3472,0x09dbac67);
        i=i+1;
    }
    i= -1;
    while i<=1 {
        let x=4000*i;
        let d= -1;
        while d<=1 {
            let u=x+1290*d;
            if crater_cells {
                basis(0,0,0,0,0);
                vault_paving(u-22,-17400,u-22,-3610,u+22,-3610,u+22,-17400,0x09cd9852);
                vault_paving(u-22,3610,u-22,17400,u+22,17400,u+22,3610,0x09cd9852);
            }else {
                stone(u-22,0,-17400,u+22,4,-3610,0x09cd9852);
                stone(u-22,0,3610,u+22,4,17400,0x09cd9852);
            }
            d=d+2;
        }
        i=i+2;
    }
}
fn vault_roof() {
    let b=vault_bound;let h=vault_height;
    stone(-b,h,-vault_depth,b,h+500,vault_depth,0x022b304a);
    let i= -3;
    while i<=3 {
        let u=i*5000;
        stone(-b,h-178,u-126,b,h,u+126,0x02414a60);
        stone(u-126,h-176,-vault_depth,u+126,h,vault_depth,0x02414a60);
        stone(-b,h-186,u-24,b,h-178,u+24,0x099d7540);
        stone(u-24,h-184,-vault_depth,u+24,h-176,vault_depth,0x099d7540);
        let j= -3;
        while j<=3 {
            column(u,j*5000,h-242,68,229,0x09865e35);
            column(u,j*5000,h-256,16,112,0x03ffbb69);
            j=j+1;
        }
        i=i+1;
    }
}
