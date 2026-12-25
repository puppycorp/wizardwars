// The lights in the collar are part of the pillar, visible from every
// approach. A full diamond is one tap of Fire. Clip the inlay with the
// rest of the stone when an impact hits the collar itself.
fn pillar_inlay(c,u,y,z,w,h,col) {
    let axis=16;if yaw_sin {axis=0;}
    vault_trim(c,axis,point(0,u-w,y,z),point(1,u,y-h,z),point(2,u+w,y,z),point(3,u,y+h,z),col);
}
fn pillar_marks(c,m,x,y,z,mask) {
    let timber=load8(c)==PIER;let hp=fracture_reserve_left(m);
    let n=6;if timber {n=4;}
    let tint=0x0349edff;
    if arena_id==MINISTRY {tint=0x032bff9e;}
    if hp<=n*12 {tint=0x03ffa02b;}
    if hp<=25 {tint=0x03ff4320;}
    if !hp {tint=0x03ff220c;}
    if !mask && !timber {
        if y==0 {
            course(x,z,270,198,613,500,0x02546379);
            column(x,z,268,42,621,0x09ffd678);
        }
        if y==3000 {
            course(x,z,3020,371,500,741,0x02546379);
            column(x,z,3390,53,753,0x09f5b954);
            column(x,z,3443,109,773,0x022f384e);
        }
    }
    let side=0;
    while side<4 {
        let a=side*90000;basis(x,y,z,a,0);
        if y==1000 {
            vault_rune(c,360,479,506,0x09896132);
            vault_rune(c,314,437,512,0x09ffd887);
            vault_rune(c,286,404,518,0x211c2536);
            vault_rune(c,166,307,524,tint);
            vault_rune(c,112,224,530,0x21232136);
            vault_rune(c,61,142,536,0x03fff2bd);
        }
        if y==2000 {
            if !mask {
                plane(-490,321,508,490,321,508,490,679,508,-490,679,508,0x09d6a45a);
                plane(-490,349,513,490,349,513,490,651,513,-490,651,513,0x21182230);
            }
            let i=0;
            while i<n {
                let u=(2*i-n+1)*72;
                pillar_inlay(c,u,500,518,67,118,0x09d7a55c);
                let ink=0x21261d28;
                if hp>i*25 {ink=tint;}
                pillar_inlay(c,u,500,525,48,88,ink);
                i=i+1;
            }
        }
        if !timber && !mask && y<3000 {
            plane(-465,0,503,-409,0,503,-409,1000,503,-465,1000,503,0x09b78b53);
            plane(409,0,503,465,0,503,465,1000,503,409,1000,503,0x09b78b53);
        }
        side=side+1;
    }
    if !mask && hp<n*25 {draw_stress(c,528,100-hp*4/n);}
}

// Adjacent tiles share the same split at their common edge. Clip both
// the crack and the ember at its centre to any holes already in the floor.
fn warning_seam(c,x,z,u,v,width,color) {
    let d=as_max(1,as_max(game_abs(u-x),game_abs(v-z)));
    let a=(z-v)*width/d;let b=(u-x)*width/d;
    vault_trim(c,8,point(0,x-a,0,z-b),point(1,x+a,0,z+b),
        point(2,u+a,0,v+b),point(3,u-a,0,v-b),0x21241718);
    a=a/2;b=b/2;
    vault_trim(c,8,point(0,x-a,5,z-b),point(1,x+a,5,z+b),
        point(2,u+a,5,v+b),point(3,u-a,5,v-b),color);
}
fn warning_edge(i) {return fracture_hash(i*827+seed)%553-276;}
fn falling_warning() {
    if !loose_count {return 0;}
    let i=0;
    while i<loose_count {
        let c=load64(loose_tiles+i*8);
        if load8(c) {
            let id=index_of(c);let h=fracture_hash(id*241+seed);
            let color=0x03ffb131;if ((clock_fx/5)&1) {color=0x03ff5315;}
            let a=h%347-173;let b=h/397%299-149;
            basis(cx(c),vault_deck_y+16,cz(c),0,0);
            warning_seam(c,-500,warning_edge(id),-243,-b,32,color);
            warning_seam(c,-243,-b,a,b,51,color);
            warning_seam(c,a,b,500,warning_edge(id+1),39,color);
            warning_seam(c,warning_edge(-id),-500,a,b,29,color);
            warning_seam(c,a,b,-a,273,38,color);
            warning_seam(c,-a,273,warning_edge(-id-101),500,27,color);
            // Sand and loose mortar start to fall before the slab.
            let t=(clock_fx+h)%22;
            jewel(b,-vault_deck_thickness-t*t*5,a,46,66,0x31796150);
            jewel(a,-vault_deck_thickness-t*t*3-140,-b,24,44,0x31a48361);
        }
        i=i+1;
    }
}

// Broken sections retain their material and trim as they tumble. Skew
// the four sawn faces independently so adjacent edges separate in flight.
fn slab_section(l,b,r,t,d,h,skin,core,slope,tilt) {
    let a=h%99;let u=h/103%84;let v=h/919%91;let w=h/8177%107;
    let bl=b-slope;let br=b+slope;let tl=t-tilt;let tr=t+tilt;
    plane(l+a,bl,d,r-u,br,d,r,tr,d-v,l,tl,d-w,core);
    plane(r-u,br,-d,l+a,bl,-d,l,tl,-d+v,r,tr,-d+w,core);
    plane(l+a,bl,-d,l+a,bl,d,l,tl,d-w,l,tl,-d+v,core);
    plane(r-u,br,d,r-u,br,-d,r,tr,-d+w,r,tr,d-v,core);
    plane(l,tl,-d+v,l,tl,d-w,r,tr,d-v,r,tr,-d+w,skin);
    plane(l+a,bl,-d,r-u,br,-d,r-u,br,d,l+a,bl,d,core);
}
fn draw_slab(p) {
    let behind=1000-pose_phase;let age=load64(p+64)*1000-behind;
    let kind=load64(p+56);let half=load64(p+32)/2;
    let h=fracture_hash(load64(p+88)*113+seed);
    let x=game_x(p)-load64(p+72)*behind/1000;let z=game_z(p)-load64(p+80)*behind/1000;
    let y=game_y(p)+half-load64(p+40)*behind/1000;
    basis(x,y,z,age*(h%771-385)/1000,age*(h/941%2791-1395)/1000);
    let turn=age*(h/6317%3011-1505)/1000;
    roll_sin=render__sin(turn);roll_cos=render__cos(turn);
    if kind==BRIDGE || kind==DECK {
        slab_section(-487,-half,487,half-152,491,h,0x0a875132,0x0a74412b,0,0);
        slab_section(-492,half-168,492,half-128,493,h,0x09ecad52,0x09977544,0,0);
        if kind==BRIDGE {
            let i= -490;
            while i<480 {
                slab_section(i,half-128,i+233,half,488,h+i+490,0x0ab7713f,0x0a915327,0,0);
                i=i+245;
            }
        }else {
            slab_section(-493,half-128,493,half,492,h,0x02878a94,0x31535a68,0,0);
        }
    }else {
        // Mortar lets go along an oblique seam as the wall tumbles.
        // The halves stay within the same swept volume until impact.
        let split=h%233-116;let slope=h/251%547-273;
        let gap=as_min(73,age/412);
        slab_section(-491,-half,491,split-gap,486,h,0x3182654a,0x02ceb188,0,slope);
        slab_section(-488,split+gap,488,half,474,h/13,0x0298826b,0x02d8bea0,slope,0);
    }
}
fn collapse_art() {
    if !vault_supports {return 0;}
    if scenery_key()>=0 || vault_upper_view() {falling_warning();}
    let i=0;
    while i<slab_count {draw_slab(slab(i));i=i+1;}
}
