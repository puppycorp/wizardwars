// Split a skinned head or arm once in bind space. Both halves intersect the
// same triangle edges and share the same joint at the exposed cross section.
// The original skinning, lighting and shadow passes then animate both meshes.
global slice_source=0;
global slice_buffer=0;
global slice_stage=0;
global slice_temp=0;
global slice_center=0;
global slice_normal=0;
global slice_joint=0;
global slice_cache=0;
global slice_slots=0;
global slice_next=0;
global slice_entry=48;
fn slices_init(vertices,count) {
    require(count==orc_region(4),"Orc mesh and strike rig do not match");
    slice_source=alloc(count*36);bytes_copy(slice_source,vertices,count*36);
    // One triangle can become a quad and one triangle closing the wound.
    let arm=as_max(orc_region(3)-orc_region(2),orc_region(4)-orc_region(3));
    slice_stage=alloc(arm*36*3);
    slice_buffer=alloc(as_max(count,arm*3)*36*3);
    slice_temp=alloc(36*3);slice_center=alloc(24);slice_normal=alloc(24);
    slice_slots=(max_fighters+corpse_max)*3+severed_max;
    slice_cache=alloc(slice_slots*slice_entry);slice_next=0;
}
fn slices_close() {
    let i=0;
    while i<slice_slots {
        let mesh=load64(slice_cache+i*slice_entry+8);
        if mesh {render_mesh_close(mesh);}
        i=i+1;
    }
}
// A scratch belongs to the skin at impact. Invert that joint once per
// draw to recover bind coordinates. The baked columns are orthogonal with
// a uniform scale. The plane normal transforms by the transpose.
fn draw_skin_mark(out,m) {
    bytes_fill(out,0,32);
    if !m || !load64(m) {return 0;}
    let rows=orc+24+load64(m+8)*joint_bytes+load64(m+16)*48;
    let pos=m+24;let n=m+48;
    let dx=game_x(pos)-render_load_f32(rows+12,1000);
    let dy=game_y(pos)-render_load_f32(rows+28,1000);
    let dz=game_z(pos)-render_load_f32(rows+44,1000);
    let i=0;
    while i<12 {
        let x=render_load_f32(rows+i,10000);
        let y=render_load_f32(rows+i+16,10000);
        let z=render_load_f32(rows+i+32,10000);
        render_float(out+i,(x*dx+y*dy+z*dz)*10,x*x+y*y+z*z);
        render_float(out+16+i,(x*game_x(n)+y*game_y(n)+z*game_z(n))/100,100000000);
        i=i+4;
    }
    render_float(out+12,33,100);
}
// Coordinates in thousandths of a model unit. The neck plane slopes under
// the jaw. On arms the two slopes come from the actual plane of the sword.
fn slice_plane(part,profile) {
    let u=profile&2047;
    if part==1 {
        if !u {u=500;}
        game_vector(slice_center,0,1730+260*u/1000,-130-80*u/1000);
        game_vector(slice_normal,0,1000,-580);slice_joint=4;
    }else {
        let s=1;slice_joint=9;if part==3 {s= -1;slice_joint=13;}
        let y=profile_slope(profile,11);let z=profile_slope(profile,17);
        game_vector(slice_normal,32*s,y,z);
        if u<=1000 {
            game_vector(slice_center,s*(430+500*u/1000),1610-40*u/1000,155+45*u/1000);
        }else {
            u=u-1000;slice_joint=slice_joint+1;
            game_vector(slice_center,s*(930+670*u/1000),1570-30*u/1000,200-55*u/1000);
        }
    }
    render_normalize(slice_normal);
}
fn slice_distance(v) {
    let d=(render_load_f32(v,100000)-game_x(slice_center)*100)*game_x(slice_normal)+
          (render_load_f32(v+4,100000)-game_y(slice_center)*100)*game_y(slice_normal)+
          (render_load_f32(v+8,100000)-game_z(slice_center)*100)*game_z(slice_normal);
    // The seam touches torso triangles which stay in the original mesh.
    if !(load8(v+32)&240) {return -as_max(1000000000,game_abs(d));}
    return d;
}
fn slice_skin(v,material) {
    render_float(v+24,4095,1);render_float(v+28,0,1);
    // Keep generated vertices eligible for clipping on the next pass.
    bytes_store32(v+32,material|16|(slice_joint<<8));
}
fn slice_intersect(out,a,b,da,db) {
    let i=0;
    while i<24 {
        let x=render_load_f32(a+i,100000);let y=render_load_f32(b+i,100000);
        render_float(out+i,x+(y-x)*da/(da-db),100000);i=i+4;
    }
    slice_skin(out,load8(a+32)&15);
}
fn slice_cap_vertex(out,part,loose) {
    let dir=1;if loose {dir= -1;}
    let i=0;
    while i<3 {render_float(out+12+i*4,dir*load64(slice_normal+i*8),1000000);i=i+1;}
    slice_skin(out,8+part);
}
fn slice_triangle(out,v,part,loose) {
    let a=v;let b=v+36;let c=v+72;
    let da=slice_distance(a);let db=slice_distance(b);let dc=slice_distance(c);
    let inside=(da>0)+(db>0)+(dc>0);
    if !loose {inside=3-inside;}
    if !inside {return out;}
    if inside==3 {bytes_copy(out,v,108);return out+108;}
    // Rotate to put the lone vertex first, preserving the original winding.
    if (da>0)==(db>0) {
        a=v+72;b=v;c=v+36;let d=dc;dc=db;db=da;da=d;
    }else if (da>0)==(dc>0) {
        a=v+36;b=v+72;c=v;let d=da;da=db;db=dc;dc=d;
    }
    let ab=slice_temp;let ac=ab+36;
    slice_intersect(ab,a,b,da,db);slice_intersect(ac,a,c,da,dc);
    if inside==1 {
        bytes_copy(out,a,36);bytes_copy(out+36,ab,72);out=out+108;
    }else {
        bytes_copy(out,ab,36);bytes_copy(out+36,b,36);bytes_copy(out+72,c,36);
        bytes_copy(out+108,ab,36);bytes_copy(out+144,c,36);bytes_copy(out+180,ac,36);
        out=out+216;
    }
    let center=ac+36;let i=0;
    while i<3 {render_float(center+i*4,load64(slice_center+i*8),1000);i=i+1;}
    slice_cap_vertex(ab,part,loose);slice_cap_vertex(ac,part,loose);slice_cap_vertex(center,part,loose);
    if inside==1 {bytes_copy(out,ac,36);bytes_copy(out+36,ab,36);}
    else {bytes_copy(out,ab,72);}
    bytes_copy(out+72,center,36);return out+108;
}
fn sliced_part(part,profile,loose) {
    let key=profile*8+part*2+loose;let i=0;
    while i<slice_slots {
        let slot=slice_cache+i*slice_entry;
        if load64(slot)==key {return slot;}
        i=i+1;
    }
    let slot=slice_cache+slice_next*slice_entry;slice_next=(slice_next+1)%slice_slots;
    let mesh=load64(slot+8);
    if !mesh {mesh=require(render_packed_mesh(device),"Cut mesh");store64(slot+8,mesh);}
    let start=slice_source+orc_region(part)*36;let end=slice_source+orc_region(part+1)*36;
    if loose && part>1 && (profile>>23) {
        // Remove the previous loose end first. A single arm section has
        // no neck, so slot 1 can carry its second cap's material origin.
        slice_plane(part,profile>>23);
        let stage=slice_stage;
        while start<end {stage=slice_triangle(stage,start,1,0);start=start+108;}
        start=slice_stage;end=stage;
        i=0;
        while i<3 {render_float(slot+36+i*4,load64(slice_center+i*8),1000);i=i+1;}
    }
    slice_plane(part,profile);
    let out=slice_buffer;
    while start<end {out=slice_triangle(out,start,part,loose);start=start+108;}
    let count=(out-slice_buffer)/36;
    require(render_mesh_upload(mesh,slice_buffer,count,0x88e4),"Uploading cut mesh");
    store64(slot,key);store64(slot+16,count);
    i=0;
    while i<3 {render_float(slot+24+i*4,load64(slice_center+i*8),1000);i=i+1;}
    return slot;
}
// The source skeleton uses 31 of 32 joints. Its last three spare rows
// give the fragment shader the three wound centres for the cut surfaces.
fn draw_cut_model(pass,sev,only) {
    let part=1;
    while part<=3 {
        if (only==part) || (!only && (sev&(1<<(part-1)))) {
            let profile=sev;if !only {profile=cut_profile(sev,part);}
            let slot=sliced_part(part,profile,only!=0);
            bytes_copy(pose+80+(92+part)*16,slot+24,12);
            if only && (profile>>23) {bytes_copy(pose+80+93*16,slot+36,12);}
        }
        part=part+1;
    }
    require(render_block(models,pass,"sw_block4",4,pose,pose_bytes),"Cut mesh pose");
    let mesh=load64(orc);
    if !only {require(render_mesh_draw(mesh,models,pass,0,orc_region(1)),"Drawing torso");}
    part=1;
    while part<=3 {
        if !only || only==part {
            if only || (sev&(1<<(part-1))) {
                let profile=sev;if !only {profile=cut_profile(sev,part);}
                let slot=sliced_part(part,profile,only!=0);
                if load64(slot+16) {
                    require(render_mesh_draw(load64(slot+8),models,pass,0,load64(slot+16)),"Drawing cut");
                }
            }else {
                let start=orc_region(part);
                require(render_mesh_draw(mesh,models,pass,start,orc_region(part+1)-start),"Drawing limb");
            }
        }
        part=part+1;
    }
}
