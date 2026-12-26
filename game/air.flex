import "../flexscript/libs/physics/fluids/air.flex";

// A metre per cell. World centres in X/Z run from -49 to 49. Two layers
// below grade keep craters open, sixteen more reach the Ministry ceiling.
// The match owns this field, including on a server with no graphics device.
global fire_physics=0;
global room_air=0;
global air_live=0;
global timber_heat=0;

fn room_reset() {
    air_live=0;
    bytes_fill(timber_heat,0,10201*7);
}
fn room_site(x,y,z) {return air_at(room_air,x+49,y+2,z+49);}
fn room_piece(c) {return room_air+64+(index_of(c)+3*10201)*32;}
fn room_point(x,y,z) {return air_at(room_air,(x+49500)/1000,(y+2000)/1000,(z+49500)/1000);}
fn room_inside(x,z) {
    if indoor_arena() {
        if game_abs(x)*1000>=vault_bound || game_abs(z)*1000>=vault_depth {return 0;}
        if arena_id==MINISTRY {return ministry_inside(x,z);}
    }
    if rules==DUNGEON {return game_abs(x)*1000<dungeon_bound && game_abs(z)*1000<dungeon_bound;}
    return 1;
}
fn room_column(x,z,height) {
    let c=room_site(x,-2,z);let d=air_dy(room_air);
    let y= -2;let first=0;
    if vault_upstairs {first=vault_tread(x*1000,z*1000,0);}
    if !first {first=ground_y(x*1000,z*1000);}
    while y<height {
        if y<0 || !load8(site(x,y,z)) {
            if y*1000+500<first {air_open(c,0,0,0);}
            else {air_open(c,255,255,255);}
        }
        y=y+1;c=c+d;
    }
}
fn room_barrier(c) {
    let pores=0x404040;
    if load8(c)!=WATER && load8(c+1) && !(load8(c)==ICE && ice_form(c)==pool_ice) {
        pores=fracture_openings(fracture_shape(shapes,c));
    }
    let a=room_piece(c);
    let x=(pores&255)*255/64;let y=((pores>>8)&255)*255/64;let z=(pores>>16)*255/64;
    if load8(a+1)!=x || load8(a+2)!=y || load8(a+3)!=z {air_breach(room_air,a,x,y,z);}
}
fn room_terrain() {
    if crater_cells || torn_steps {
        let i=0;
        while i<10201 {
            let x=i%101-50;let z=i/101-50;
            if game_abs(x)<50 && game_abs(z)<50 {
                if torn_steps && vault_upstairs && vault_stair_mask(x*1000,z*1000,0) && room_inside(x,z) {room_column(x,z,4);}
                else if load8(terrain+i) && room_inside(x,z) {room_column(x,z,0);}
            }
            i=i+1;
        }
    }
}
fn room_begin() {
    if air_live || !fire_physics {return 0;}
    let vent=!indoor_arena();
    if !room_air {
        room_air=require(air_new(99,18,99,vent),"Fire field allocation");
    }else {air_clear(room_air,vent);}
    air_live=1;
    let z= -49;
    while z<=49 {
        let x= -49;
        while x<=49 {
            if room_inside(x,z) {
                let high=0;if vault_upstairs {high=4;}
                room_column(x,z,high);
                if indoor_arena() {air_open(room_site(x,vault_height/1000,z),0,0,0);}
            }else {
                let y= -2;
                while y<16 {air_open(room_site(x,y,z),0,0,0);y=y+1;}
            }
            x=x+1;
        }
        z=z+1;
    }
    let i=0;while i<piece_count {room_barrier(piece(i));i=i+1;}
}
fn room_checksum(h) {
    if !air_live {return h;}
    let i=0;let n=air_count(room_air);
    if n {h=mix_word(h,n);}
    while i<n {
        let c=air_active(room_air,i);
        h=mix_word(h,air_index(room_air,c));h=mix_word(h,air_gas(c));
        h=mix_word(h,air_flow(c));h=mix_word(h,air_history(c));
        if air_expansion(c) {h=mix_word(h,air_expansion(c));}
        i=i+1;
    }
    return h;
}

// Some impacts land inside a cut or on the ground plane. Choose the
// nearest free face before tracing the blast through the room.
fn room_source(x,y,z) {
    let c=room_point(x,y,z);
    if c && (load64(c)&0xffffff00) {return c;}
    let best=0;let near=4000000;
    let i=0;
    while i<6 {
        let a=(x+49500)/1000;let b=(y+2000)/1000;let d=(z+49500)/1000;
        let sign=(i%2)*2-1;
        if i<2 {b=b+sign;}else if i<4 {a=a+sign;}else {d=d+sign;}
        let n=air_at(room_air,a,b,d);
        if n && (load64(n)&0xffffff00) {
            let dy=b*1000-1500-y;let r=dist2(a*1000-49000-x,d*1000-49000-z)+dy*dy;
            if r<near {near=r;best=n;}
        }
        i=i+1;
    }
    return best;
}
fn room_pulse(x,y,z,r,smoke,heat,fuel,thrust) {
    if !fire_physics {return 0;}
    room_begin();
    let c=room_source(x,y,z);if !c {return 0;}
    let i=air_index(room_air,c);
    let u=(i%101-1)*1000;let v=(i/10201-1)*1000;let w=(i/101%101-1)*1000;
    air_splat(room_air,as_clamp(x+49000,u-480,u+480),as_clamp(y+1500,v-480,v+480),
        as_clamp(z+49000,w-480,w+480),r,smoke,heat,fuel,thrust);
    return c;
}
fn room_blast(x,y,z,r,style) {
    if style {room_pulse(x,y,z,r,0,0,0,18000);}
    else {room_pulse(x,y,z,r,2250,6100,2100,23000);}
}
fn room_jet(x,y,z,dx,dy,dz) {
    let c=room_pulse(x,y,z,1380,390,3100,960,900);
    if c {air_impulse(room_air,c,dx*5,dy*5,dz*5);}
}
// Trace to the near faces of a solid. Stepping into the target itself
// would reject a direct hit on any airtight piece, even in open air.
fn room_exposed(a,c) {
    if !a {return 0;}
    let index=air_index(room_air,a);
    let u=index%101-1;let v=index/10201-1;let w=index/101%101-1;
    let x=cx(c)/1000+49;let y=cy(c)/1000+2;let z=cz(c)/1000+49;
    let dx=(u>x)-(u<x);let dy=(v>y)-(v<y);let dz=(w>z)-(w<z);
    let b=room_piece(c);
    if dx && load8(b+32*dx+1) && air_path(room_air,u,v,w,x+dx,y,z) {return 1;}
    if dy && load8(b+air_dy(room_air)*dy+2) && air_path(room_air,u,v,w,x,y+dy,z) {return 1;}
    if dz && load8(b+air_dz(room_air)*dz+3) && air_path(room_air,u,v,w,x,y,z+dz) {return 1;}
    return a==b;
}
fn room_frost(x,y,z,hit) {
    let a=room_pulse(x,y,z,2850,210,-20000,-20000,1300);
    if !a {return 0;}
    let i=0;
    while i<piece_count {
        let c=piece(i);
        if load8(c)==WOOD {
            let dy=cy(c)+500-y;
            if c==hit || (dist2(cx(c)-x,cz(c)-z)+dy*dy<2200*2200 && room_exposed(a,c)) {
                store8(timber_heat+index_of(c),148);
                if load8(c+4) {store8(c+4,0);scenery_revision=scenery_revision+1;}
            }
        }
        i=i+1;
    }
}

// Solid conduction and hot gas arriving at an exposed face both warm
// timber. Incoming speed is measured one face upstream of the obstacle.
// The intervening face is impermeable, so its normal velocity is zero.
fn timber_face(c,d,axis) {
    let n=room_piece(c)+d;
    let j=index_of(c)+d/32;
    if j>=0 && j<10201*7 {
        let other=grid+32+j*8;
        if load8(other)==WOOD && load8(other+4)>1 {
            let side=2*(axis-1)+(d>0);
            if fracture_face(fracture_shape(shapes,c),side)&fracture_face(fracture_shape(shapes,other),side^1) {return 16;}
        }
    }
    let heat=gas_energy(air_gas(n));if heat<440 || !load8(n+axis) {return 0;}
    let v=air_flow(n);
    if d<0 {v=air_flow(n+d);}
    let wind=gas_u(v);if axis==2 {wind=gas_v(v);}else if axis==3 {wind=gas_w(v);}
    if d>0 {wind= -wind;}
    return (heat-440)*(900+as_max(0,wind)*3)/2200000;
}
fn timber_warm(c) {
    let p=timber_heat+index_of(c);let q=load8(p);
    if q>=128 {
        if q==128 {store8(p,0);}else {store8(p,q-1);}
        return 0;
    }
    let dy=air_dy(room_air);let dz=air_dz(room_air);
    q=q+timber_face(c,-32,1)+timber_face(c,32,1)+timber_face(c,-dy,2)+timber_face(c,dy,2)
        +timber_face(c,-dz,3)+timber_face(c,dz,3)-2;
    if q>=116 {ignite(c);}else {store8(p,as_max(0,q));}
}
fn timber_vent(n,axis,smoke,heat,fuel) {
    let open=load8(n+axis);
    if open {air_feed(room_air,n,smoke*open/255,heat*open/255,fuel*open/255);}
}
fn timber_emit(c) {
    let a=room_piece(c);let dy=air_dy(room_air);let dz=air_dz(room_air);
    timber_vent(a+dy,2,1050,2500,600);
    timber_vent(a-32,1,180,590,115);timber_vent(a+32,1,180,590,115);
    timber_vent(a-dz,3,180,590,115);timber_vent(a+dz,3,180,590,115);
    timber_vent(a-dy,2,110,350,60);
}
fn room_ring(p) {
    let time=load64(p+SEA_TIME);if !time {return 0;}
    room_begin();
    let r=as_min(7700,(96-time)*323)*76/100;
    let i=0;
    while i<24 {
        let x=load64(p+SEA_X)+fixed3_cos(i*15000)*r/1000000;
        let z=load64(p+SEA_Z)+fixed3_sin(i*15000)*r/1000000;
        let a=room_point(x,load64(p+SEA_Y)+600,z);
        air_feed(room_air,a,260,1270,225);
        i=i+1;
    }
}
fn room_step(burning) {
    let i=0;
    while i<max_fighters {
        if actor_team(i) && load64(actor(i)+SEA_TIME) {room_ring(actor(i));}
        i=i+1;
    }
    if burning {room_begin();}
    if !air_live {return 0;}
    if burning {
        i=0;
        while i<piece_count {
            let c=piece(i);
            if load8(c)==WOOD && load8(c+4) {timber_emit(c);}
            i=i+1;
        }
    }
    air_step(room_air);
    i=0;
    while i<piece_count {
        let c=piece(i);
        if load8(c)==WOOD && !load8(c+4) {timber_warm(c);}
        if ice_physics && load8(c)==ICE && !thermal_read(surfaces,index_of(c)) {
            let heat=surface_heat(c,0,0);
            if heat>25 {heat_surface(c,heat);}
        }
        i=i+1;
    }
}
