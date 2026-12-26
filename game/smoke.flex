import "../flexscript/libs/physics/fluids/plume.flex";

// Conservative 4 m columns avoid marching through empty space. Share
// depth sorting with the other translucent effects. Columns have disjoint
// interiors and sample one continuous field in world space.
global smoke_columns=0;
global smoke_atlas=0;
global smoke_visible=0;
global smoke_empty=0;
global plume_material=0;
global plume_gpu=0;
global plume_tick= -1;
global plume_revision= -1;
fn smoke_boxes() {
    smoke_visible=0;
    if !air_live || !air_count(room_air) {return 0;}
    if !smoke_atlas {smoke_atlas=air_atlas();smoke_columns=alloc(25*25*2);}
    if !air_atlas_bounds(room_air,smoke_atlas) {return 0;}
    smoke_visible=1;
    bytes_fill(smoke_columns,0,25*25*2);
    let i=0;
    while i<air_count(room_air) {
        let c=air_active(room_air,i);
        if air_visible(c) {
            let j=air_index(room_air,c);
            let x=j%101-1;let y=j/10201-1;let z=j/101%101-1;
            let v=as_max(0,z-1)/4;
            while v<=(z+1)/4 {
                let u=as_max(0,x-1)/4;
                while u<=(x+1)/4 {
                    let p=smoke_columns+2*(v*25+u);
                    if !load8(p+1) || y<=load8(p) {store8(p,as_max(0,y-1));}
                    store8(p+1,as_max(load8(p+1),as_min(18,y+2)));
                    u=u+1;
                }
                v=v+1;
            }
        }
        i=i+1;
    }
    i=0;
    while i<625 {
        let p=smoke_columns+2*i;
        let high=load8(p+1);let low=load8(p);
        if high {
            fire_volume(i%25*4000-47500,(low+high)*500-2000,i/25*4000-47500,2000,(high-low)*500,0x08000000);
        }
        i=i+1;
    }
}
// Once per confirmed state, shared across the stereo eyes and paused
// views. Rebuilding the arena on rewind invalidates even a same-tick seek.
fn smoke_solve() {
    if !smoke_visible {return 1;}
    if plume_gpu && tick==plume_tick && revision==plume_revision {return 1;}
    if !plume_gpu {plume_gpu=require(plume_new(device,plume_material),"Fluid targets");}
    let a=smoke_atlas;
    require(air_atlas_pack(room_air,a,(tick%6+1)*256/6),"Air upload");
    require(plume_solve(plume_gpu,a,load64(a)*1000-49500,load64(a+8)*1000-2000,
        load64(a+16)*1000-49500,tick*1000/60),"Air projection and transport");
    plume_tick=tick;plume_revision=revision;
}
fn smoke_bind() {
    if !smoke_empty {smoke_empty=gui__zero(alloc(16),16);}
    let grid_size=smoke_empty;let origin=smoke_empty;let density=flow_map;let wind=flow_map;
    if smoke_visible {
        grid_size=plume_grid(plume_gpu);origin=plume_origin(plume_gpu);
        density=plume_density(plume_gpu);wind=plume_velocity(plume_gpu);
    }
    return render_block(flames,1,"sw_block10",10,grid_size,16) &&
        render_block(flames,1,"sw_block11",11,origin,16) &&
        render_texture(flames,1,"sw_r4008",8,0x0de1,density) &&
        render_texture(flames,1,"sw_r4012",12,0x0de1,wind);
}
