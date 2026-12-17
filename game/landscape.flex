// A separate stream for the skyline. The land outside the collision wall
// never changes when a player breaks a block or excavates the courtyard.
global skyline=0;
global nature_state=1;
fn variation(limit) {
    // Local to the scenery baker. Never advance the simulation RNG.
    nature_state=nature_state*48271%2147483647;
    return nature_state%limit;
}
fn bough(x,y,z,dx,dz,drop,w,col) {
    // An angled spray with a needle-covered ridge, two drooping side
    // sprays and a narrow, upturned tip. All points here are scene units.
    let radius=as_max(1,render_root(dist2(dx,dz)));
    let tx=dz*w/radius;let tz= -dx*w/radius;
    let u=x+dx*3/5;let v=y-drop*3/4;let r=z+dz*3/5;
    let tip=y-drop+w/3;
    let s= -1;
    while s<=1 {
        let a=u+s*tx;let b=r+s*tz;
        game_triangle(scene,x,y,z,u,v+w/3,r,a,v-w/2,b,col);
        game_triangle(scene,u,v+w/3,r,a,v-w/2,b,x+dx,tip,z+dz,col);
        game_triangle(scene,u,v,r,a,v-w/2,b,a+dx/4,v-w,b+dz/4,col);
        s=s+2;
    }
}
fn spruce(x,z,h) {
    let count=87+variation(43);
    let trunk=h/67;
    basis(x,0,z,0,0);
    loft(0,0,0,trunk,trunk,0,h,0,9,9,7,0x0a523924);
    let shade=variation(4);
    let i=0;
    while i<count {
        let a=(137508*i+variation(39000))%360000;
        let y=h-(i*727+variation(950))*h/(count*1000);
        let length=(h-y+h/16)*(243+variation(131))/1000;
        let drop=length*(181+variation(480))/1000-h/53;
        let dx=render__cos(a)*length/1000000;let dz=render__sin(a)*length/1000000;
        let col=0x2d233e33;
        if shade==1 {col=0x2d354727;}
        if shade==2 {col=0x2d233b3a;}
        if variation(8)==0 {col=0x2d4d5833;}
        let width=(length+120)*(360+variation(180))/1000;
        bough(x/2,y/2,z/2,dx/2,dz/2,drop/2,width/2,col);
        i=i+1;
    }
}
fn build_skyline() {
    if !skyline {skyline=game_scene(132000);}
    let world=scene;scene=skyline;game_scene_reset(scene);
    draw_perimeter();
    nature_state=84593;
    let side= -1;
    while side<=1 {
        let i=0;
        while i<38 {
            let at=i*2540-47300;
            let h=6750+variation(7580);
            let edge=(54600+variation(5290))*side;
            if variation(5) {spruce(at+variation(2650),edge,h);}
            if variation(6) {spruce(edge,at+variation(2480),h+variation(2800));}
            i=i+1;
        }
        side=side+2;
    }
    scene=world;
    return game_scene_ok(skyline);
}

// Small, bent clusters of grass. The blue channel stores height along the
// blade, used for both transmission and the wind displacement.
fn tuft(x,z,h) {
    let i=0;
    let count=6+variation(5);
    while i<count {
        let a=variation(360000);let sn=render__sin(a);let cs=render__cos(a);
        let reach=h*(20+variation(95))/200;
        let dx=sn*reach/1000000;let dz=cs*reach/1000000;
        let width=5+variation(12);let wx=cs*width/1000000;let wz= -sn*width/1000000;
        let u=x+dx/3;let v=z+dz/3;
        let top=h*(45+variation(68))/100;
        let c=0x225d6e00;
        if i%3==0 {c=0x22878900;}
        if i%5==1 {c=0x22b69b00;}
        let k=game_count(scene);
        game_triangle(scene,(u-wx)/2,0,(v-wz)/2,(u+wx)/2,0,(v+wz)/2,(u+dx)/2,top/2,(v+dz)/2,c);
        if game_count(scene)==k+3 {store8(game_vertices(scene)+k*16+46,255);}
        i=i+1;
    }
}
fn ground_cover() {
    // Sparse growth along paving seams, and denser tufts in the lee of
    // existing supports. Test the ground again on every terrain rebuild.
    let i=0;
    while i<850 {
        nature_state=32449+i*3511;
        let x=variation(98000)-49000;let z=(variation(125)-62)*786;
        if dist2(x,z)>4200*4200 && !ground_y(x,z) && !load8(site((x+50500)/1000-50,0,(z+50500)/1000-50)) {
            tuft(x,z,36+variation(97));
        }
        i=i+1;
    }
    i=0;
    while i<piece_count {
        let c=piece(i);
        if !cy(c) && load8(c)!=WATER && load8(c)!=ICE && !load8(c+4) {
            nature_state=28361+index_of(c)*433;
            let j=0;
            while j<6 {
                let along=variation(1160)-580;let edge=524+variation(83);
                if j%2 {edge= -edge;}
                let x=cx(c)+along;let z=cz(c)+edge;
                if j%3==0 {x=cx(c)+edge;z=cz(c)+along;}
                if !ground_y(x,z) {tuft(x,z,83+variation(195));}
                j=j+1;
            }
        }
        i=i+1;
    }
}
