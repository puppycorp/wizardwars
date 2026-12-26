import "vault-art.flex";
import "ministry-art.flex";
import "pillar-art.flex";
global cut_mesh=0;

// The same millimetre coordinates as the fracture grid. All the trim on a
// destructible section belongs to its cell and leaves with it on a rebuild.
fn matter_color(k) {
    if k==WOOD {return 0x0a9a6740;}
    if k==ICE {return 0x0c87e7ff;}
    if k==WATER {return 0x0b3693bf;}
    return 0x028c8272;
}
// Four battered faces with square shoulders, for drip courses and eaves.
fn course(x,z,y,h,a,b,c) {
    let v=(y+h)/2;
    x=x/2;z=z/2;y=y/2;a=a/2;b=b/2;
    game_quad(scene,x-a,y,z+a,x+a,y,z+a,x+b,v,z+b,x-b,v,z+b,c);
    game_quad(scene,x+a,y,z+a,x+a,y,z-a,x+b,v,z-b,x+b,v,z+b,c);
    game_quad(scene,x+a,y,z-a,x-a,y,z-a,x-b,v,z-b,x+b,v,z-b,c);
    game_quad(scene,x-a,y,z-a,x-a,y,z+a,x-b,v,z+b,x-b,v,z-b,c);
}
fn lantern(x,z,y) {
    column(x,z,y,86,216,0x21403021);
    course(x,z,y+86,65,215,155,0x2151381d);
    column(x,z,y+151,356,142,0x03ffab42);
    let s= -1;
    while s<=1 {
        column(x+145*s,z-145,y+146,370,19,0x21342c23);
        column(x+145*s,z+145,y+146,370,19,0x21342c23);
        s=s+2;
    }
    column(x,z,y+505,38,207,0x21393024);
    taper(x,z,y+543,192,209,0x21523e2b);
    column(x,z,y+703,64,32,0x21927349);
}
fn bracing(x,y,z,side,flip) {
    // Diagonal braces face the open side only. A narrow iron foot and
    // head tie the sawn ends into the straps on the neighbouring post.
    basis(x,y,z,side*90000,0);
    let a=423*flip;
    let b=267*flip;
    let col=0x2382512b;
    if flip<0 {col=0x24865531;}
    plane(-a,108,492,-b,108,492,a,886,492,b,886,492,col);
    plane(-b,108,492,-b,108,474,a,886,474,a,886,492,0x0a57341e);
    plane(-a,108,474,-a,108,492,b,886,492,b,886,474,0x0a684224);
}
fn draw_timber(c,x,y,z,color) {
    let ix=x/1000;let iy=y/1000;let iz=z/1000;
    let deck=iy==3;
    let burnt=load8(c+4);
    if deck {color=0x1f96613b;}
    if burnt {color=0x11493122;if deck {color=0x1b493122;}}
    column(x,z,y,996,475,color);
    column(x,z,y+46,62,495,0x21463e34);
    column(x,z,y+886,62,495,0x21463e34);
    // Each side is attached to one intact block, including the braces on
    // the watch house deck. No trim spans open cells or crosses the lane.
    let side=0;
    while side<4 {
        let dx=0;let dz=0;
        if side==0 {dz=1;}else if side==1 {dx= -1;}else if side==2 {dz= -1;}else {dx=1;}
        if !load8(site(ix+dx,iy,iz+dz)) {
            let flip=1;
            if (ix+iz+iy+side)&1 {flip= -1;}
            if !burnt {bracing(x,y,z,side,flip);}
        }
        side=side+1;
    }
}
fn draw_cut(c,m,x,z,kind,skin) {
    if !cut_mesh {cut_mesh=fracture_mesher();}
    let core=0x31695445;let lip=0x31a38466;
    if kind==BRICK {
        skin=0x02dac09d;core=0x318e7053;lip=0x31c69d74;
        if arena_id==MINISTRY {skin=0x02376b5c;core=0x311e4239;lip=0x31629984;}
    }
    if kind==ROCK && arena_id==VAULT {skin=0x02414b65;core=0x31343b50;lip=0x31616a7d;}
    if kind==ROCK && arena_id==MINISTRY {skin=0x021d4a41;core=0x31122e2a;lip=0x313a7866;}
    if kind==DECK {
        skin=0x02878a94;core=0x314b4150;lip=0x319c8a78;
        if arena_id==MINISTRY {skin=0x02295248;core=0x3116322b;lip=0x31528b79;}
    }
    if kind==WOOD || kind==BRIDGE || kind==PIER {
        skin=0x0aa26637;core=0x31573120;lip=0x31cd8e4c;
        if load8(c+4) {skin=0x11493122;}
    }
    if kind==ICE {core=0x0c5792cf;lip=0x0cc8faff;}
    if arena_id==VAULT {vault_cut_trim(c,x,cy(c),z);}
    draw_cut_splits(c,m,x,z);
    return fracture_mesh(scene,cut_mesh,m,x-500,piece_base(c),z-500,x+500,piece_top(c),z+500,2,skin,core,lip);
}
fn pool_height(c) {
    if load8(c)==ICE {return piece_top(c);}
    let y=cy(c);
    if !y && rules==DUNGEON {y=ground_y(cx(c),cz(c));}
    return y+145;
}
// Share the corner heights between adjacent sheets. At each centre the
// surface meets the collision plane. At the edges it slopes into the
// surrounding water instead of exposing the sides of a grid cell.
fn pool_corner(c,dx,dz) {
    let a=cx(c)/1000;let b=cz(c)/1000;let h=cy(c)/1000;
    let x=site(a+dx,h,b);let z=site(a,h,b+dz);let d=site(a+dx,h,b+dz);
    let sum=pool_height(c);let count=1;
    if pool_cell(x) {sum=sum+pool_height(x);count=count+1;}
    if pool_cell(z) {sum=sum+pool_height(z);count=count+1;}
    if pool_cell(d) {sum=sum+pool_height(d);count=count+1;}
    return sum/(2*count);
}
fn pool_surface(c) {
    let col=matter_color(WATER);
    let x=cx(c)/2;let z=cz(c)/2;let y=pool_height(c)/2;
    let floor=piece_base(c)/2;
    let ax=x-250;let az=z-250;let ay=pool_corner(c,-1,-1);
    let i=0;
    while i<4 {
        let dx= -1;if i==1 || i==2 {dx=1;}
        let dz= -1;if i<2 {dz=1;}
        let bx=x+dx*250;let bz=z+dz*250;let by=pool_corner(c,dx,dz);
        game_triangle(scene,ax,ay,az,bx,by,bz,x,y,z,col);
        let other=site(x/500+(ax+bx-2*x)/500,cy(c)/1000,z/500+(az+bz-2*z)/500);
        if !pool_cell(other) {
            game_quad(scene,ax,floor,az,bx,floor,bz,bx,by,bz,ax,ay,az,col);
        }
        ax=bx;az=bz;ay=by;i=i+1;
    }
}
fn draw_piece(c) {
    let x=cx(c);let z=cz(c);let y=cy(c);
    let kind=load8(c);let color=matter_color(kind);
    let mask=fracture_shape(shapes,c);
    let member=pillar_at(c);
    if member {pillar_marks(c,member,x,y,z,mask);}
    if mask {return draw_cut(c,mask,x,z,kind,color);}
    if kind==PIER {return vault_pier(c,x,y,z);}
    if kind==BRIDGE || kind==DECK {return vault_deck(c,x,z);}
    if ice_physics && pool_cell(c) {return pool_surface(c);}
    if arena_id==VAULT && (kind==BRICK || kind==ROCK) {return vault_piece(c,x,y,z);}
    if arena_id==MINISTRY && c==site(0,1,0) && !mask {ministry_fountain();}
    if arena_id==MINISTRY && c==site(33,1,0) && !mask {ministry_astrolabe();}
    if arena_id==MINISTRY && (kind==BRICK || kind==ROCK || kind==WOOD) {return ministry_piece(c,x,y,z);}
    if !y && crater_cells && !(rules==DUNGEON && kind==WATER) {
        let base=ground_y(x,z);
        if base<0 {column(x,z,base,-base,500,color);}
    }
    if kind==WATER {
        let wy=y;
        if !wy && rules==DUNGEON {wy=ground_y(x,z);}
        column(x,z,wy,145,500,color);return 1;
    }
    if kind==ICE {
        column(x,z,y,ice_cap(c)-3,499,color);
        if load8(c+1)<91 {draw_splits(c,505);}
        return 1;
    }
    if kind==WOOD {draw_timber(c,x,y,z,color);}
    else {
        column(x,z,y,116,499,0x026d665c);
        course(x,z,y+116,70,499,450,0x02877c68);
        column(x,z,y+186,634,450,color);
        course(x,z,y+820,61,450,499,0x02635849);
        column(x,z,y+881,117,499,0x029f9886);
        if y==4000 && load8(site(x/1000,3,z/1000))==WOOD && !load8(site(x/1000,5,z/1000)) {
            lantern(x,z,y+998);
        }
    }
    if load8(c+1)<91 {
        let edge=455;if kind==WOOD {edge=480;}
        draw_splits(c,edge);
    }
}
// The following buildings are outside the playable boundary.
fn lancet(x,y,z,w,h,col) {
    let top=y+h;
    plane(x-w,y,z,x+w,y,z,x+w,top,z,x-w,top,z,col);
    plane(x-w,top,z,x+w,top,z,x,top+w*3/2,z,x,top+w*3/2,z,col);
}
fn belfry(x,z,h,side) {
    basis(x,h,z,side*90000,0);
    let i= -1;
    while i<=1 {
        let u=i*986;
        let c=0x03ffd48b;
        if (game_abs(x/1000+z/1000+side*2+i*11))%5==1 {c=0x21403325;}
        lancet(u,1194,1810,335,1680,0x21352c23);
        lancet(u,1300,1820,210,1510,c);
        plane(u-23,1294,1832,u+23,1294,1832,u+23,3060,1832,u-23,3060,1832,0x21423320);
        plane(u-236,2150,1834,u+236,2150,1834,u+236,2230,1834,u-236,2230,1834,0x21423320);
        i=i+1;
    }
}
fn standard(x,z,h,side) {
    basis(x,h,z,side*90000,0);
    thread(-1000,-1002,2150,1000,-1002,2150,68,0x216d5431);
    let i=0;
    while i<8 {
        let a=(i-4)*203;let b=a+203;
        let low= -5410+game_abs(a)*5/7;let bottom= -5410+game_abs(b)*5/7;
        let lift=2190+i%2*135;let next=2190+(1-i%2)*135;
        let col=0x05812118;
        if (x+z)<0 {col=0x05143352;}
        plane(a,low,lift,b,bottom,next,b,-1030,2120,a,-1030,2120,col);
        plane(a,low-64,lift,b,bottom-64,next,b,bottom,next,a,low,lift,0x09947132);
        i=i+1;
    }
}
fn spire(x,z,h) {
    let height=5510+((game_abs(x+z)/1000)%5)*862;
    column(x,z,0,h,2000,0x0270675c);
    column(x,z,h-5700,210,2090,0x02887a65);
    course(x,z,h-550,550,2000,2460,0x02605040);
    column(x,z,h,420,2490,0x02a3947b);
    column(x,z,h+420,3450,1800,0x02686157);
    column(x,z,h+810,186,2020,0x029e866d);
    let i=0;
    while i<4 {
        belfry(x,z,h,i);
        let a= -1;if i&1 {a=1;}
        let b= -1;if i>1 {b=1;}
        column(x+1780*a,z+1780*b,0,h-176,380,0x02827766);
        column(x+1600*a,z+1600*b,h+420,3390,316,0x02948976);
        i=i+1;
    }
    let side=0;
    if game_abs(x)>game_abs(z) {side=1;if x<0 {side=3;}}
    else if z>0 {side=2;}
    standard(x,z,h,side);
    column(x,z,h+3520,314,2230,0x0257493c);
    column(x,z,h+3834,116,2680,0x213e3226);
    course(x,z,h+3950,1290,2680,1790,0x20373e53);
    taper(x,z,h+5240,height,1790,0x20373e53);
    let peak=h+5240+height;
    column(x,z,peak-290,1480,58,0x21705234);
    taper(x,z,peak-370,681,147,0x099d793b);
    basis(x,peak+523,z,28000,0);
    plane(0,0,0,1260,350,87,2110,174,320,0,633,0,0x0584321b);
}
fn draw_perimeter() {
    let sign= -1;
    while sign<=1 {
        let edge=sign*50500;
        stone(-50500,0,edge-500,50500,3200,edge+500,0x02756e63);
        stone(edge-500,0,-50500,edge+500,3200,50500,0x02756e63);
        stone(-50500,2820,edge-555,50500,3150,edge+555,0x02978d7b);
        stone(edge-555,2820,-50500,edge+555,3150,50500,0x02978d7b);
        let i= -50000;
        while i<=50000 {
            column(i,edge,3200,940,530,0x028d816d);
            column(edge,i,3200,940,530,0x028d816d);
            column(i,edge,4140,142,586,0x02ab9b82);
            column(edge,i,4140,142,586,0x02ab9b82);
            if i%20000==0 {
                spire(i,sign*53500,7050+((i+50000)/20000%3)*3190);
                spire(sign*53500,i,7300+game_abs(i)/5);
            }else if i%10000==0 {
                column(i,edge,0,4960,795,0x02746b59);
                column(edge,i,0,4960,795,0x02746b59);
                column(i,edge,4960,270,920,0x029f8c74);
                column(edge,i,4960,270,920,0x029f8c74);
                lantern(i,edge,5230);lantern(edge,i,5230);
            }
            i=i+2000;
        }
        spire(sign*58500,55000,23500);
        spire(sign*58500,-55000,24500);
        sign=sign+2;
    }
}
