import "scene.flex";
import "fallen-orc.flex";
import "finish.flex";
import "../target/shaders.flex";

global device=0;
global renderer=0;
global identity=0;
global skyline_mesh=0;
global arena_mesh=0;
global uploaded_revision= -1;
global sky=0;
global horizon_map=0;
global slate_map=0;
global oak_map=0;
global models=0;
global ribbons=0;
global orc=0;
global rifle=0;
global blade=0;
global view=0;
global light=0;
global frame=0;
global pose=0;
global pose_bytes=1616;
global joint_bytes=1536;
global walk_frames=60;
global attack_samples=3;
global width=1280;
global height=720;
global camera_x=0;
global camera_y=0;
global camera_z=0;
global cursor_x=0;
global cursor_y=0;
global cursor_z=0;
global projected_x=0;
global projected_y=0;
global projected_depth=0;
global menu_tick=0;
global emitters=0;
global focal=1320000;

// A rigged model appends one 32-joint palette per pose to the mesh.
fn model_load(path,frames) {
    let data=read_asset(path);
    let count=load64(data);let size=0;
    if frames>1 {size=frames*joint_bytes;}
    require(count>0 && count<=2000000 && frames==load64(data+8) &&
            count*36+16+size==load64(data-8),path);
    let handle=alloc(24+size);
    let mesh=require(render_packed_mesh(device),path);
    require(render_mesh_upload(mesh,data+16,count,0x88e4),path);
    if size {bytes_copy(handle+24,data+16+count*36,size);}
    release_asset(data);
    store64(handle,mesh);store64(handle+8,count);store64(handle+16,frames);
    return handle;
}
// All three maps are deterministic raw RGBA8 bakes. Repeat in azimuth
// or along the material UVs, with mipmaps for receding surfaces.
fn landscape_texture(path,w,h) {
    let source=read_asset(path);
    let bytes=w*h*4;
    require(load64(source-8)==bytes,path);
    let texture=require(render_texture_2d(device,w,h,4,source,bytes,1,1,1),path);
    release_asset(source);return texture;
}
fn graphics_init() {
    scene=game_scene(world_triangles);local_points=alloc(96);grips=alloc(max_fighters*24);
    require(build_arena() && build_skyline(),"Arena geometry exceeded its limits");
    skyline_mesh=require(game_batch_mesh(device),"Skyline mesh");
    require(render_mesh_upload(skyline_mesh,game_vertices(skyline),game_count(skyline),0x88e4),"Skyline geometry");
    arena_mesh=require(game_batch_mesh(device),"Terrain mesh");uploaded_revision= -1;
    identity=render_identity(alloc(64));
    view=game_view();light=game_view();frame=alloc(224);pose=alloc(pose_bytes);
    horizon_map=landscape_texture("target/horizon.rgba",6144,512);
    slate_map=landscape_texture("target/slate.rgba",1024,1024);
    oak_map=landscape_texture("target/oak.rgba",1024,1024);
    // Opposite the sun used for the mountain bake. The shaders recover
    // the same direction from this matrix for every material and the sky.
    require(game_ortho(light,0,12500,0,560000,-360000,1000000,81000,49000,96000),"Light camera");
    renderer=require(game_renderer(device,shader_stone_vertex(device),shader_stone_fragment(device),
        shader_depth_vertex(device),shader_depth_fragment(device),4096),"Arena renderer");
    if !render_is_webgpu(device) {
        require(render_depth_compare(load64(renderer+24),1),"Shadow comparison");
    }
    render_material_state(load64(renderer+8),0,0);
    sky=require(render_material(device,shader_sky_vertex(device),shader_sky_fragment(device)),"Sky material");
    models=require(render_material(device,shader_model_vertex(device),shader_model_fragment(device)),"Model material");
    require(render_depth_variant(models,shader_model_vertex(device),shader_depth_fragment(device)),"Model shadows");
    render_material_state(models,0,0);
    ribbons=require(render_material(device,shader_ribbon_vertex(device),shader_ribbon_fragment(device)),"Sword trails");
    render_material_state(ribbons,1,0);
    orc=model_load("target/orkki.mesh",walk_frames+attack_samples*(orc_duration(1)+orc_duration(2)));
    rifle=model_load("target/ak47.mesh",1);
    blade=model_load("target/katana.mesh",1);
    finish_init();
}
fn graphics_close() {
    finish_close();
    render_mesh_close(skyline_mesh);render_mesh_close(arena_mesh);
    let i=0;
    while i<max_fighters {
        let body=outfit(i);
        if load64(body+8) {render_mesh_close(load64(body+8));store64(body+8,0);}
        i=i+1;
    }
    render_texture_close(device,horizon_map);
    render_texture_close(device,slate_map);
    render_texture_close(device,oak_map);
    render_mesh_close(load64(orc));render_mesh_close(load64(rifle));render_mesh_close(load64(blade));
    render_material_close(models);render_material_close(sky);render_material_close(ribbons);
    game_renderer_close(renderer);
}
fn dot_view(axis,x,y,z) {
    return (load64(axis)*x+load64(axis+8)*y+load64(axis+16)*z)/1000000;
}
fn project(x,y,z,w,h) {
    x=x-camera_x;y=y-camera_y;z=z-camera_z;
    let d=dot_view(view+136,x,y,z);projected_depth=d;
    if d<=55 {return 0;}
    projected_x=w/2+dot_view(view+160,x,y,z)*h*focal/(2000000*d);
    projected_y=h/2-dot_view(view+184,x,y,z)*h*focal/(2000000*d);
    return 1;
}
fn aim_point(p) {
    let x=game_x(p);let y=eye(p);let z=game_z(p);
    let dx=load64(p+AIM_X)*90/1000;let dy=load64(p+AIM_Y)*90/1000;let dz=load64(p+AIM_Z)*90/1000;
    let t=scenery_hit(x,y,z,dx,dy,dz);
    let i=0;
    while i<max_fighters {
        let q=actor(i);
        if living(q) && hostile(p,q) && !load64(q+HIDDEN) {
            t=as_min(t,contact(x,y,z,dx,dy,dz,q+BOX));
        }
        i=i+1;
    }
    cursor_x=x+dx*t/1000000;cursor_y=y+dy*t/1000000;cursor_z=z+dz*t/1000000;
}
fn observer() {
    if living(self()) || rules==DUEL || result {return self();}
    let i=0;
    while i<max_fighters {
        if living(actor(i)) && species(actor(i))==WIZARD && !load64(actor(i)+HIDDEN) &&
            (rules!=MOBA || !hostile(actor(i),self())) {return actor(i);}
        i=i+1;
    }
    return self();
}
fn perspective(x,y,z,tx,ty,tz,zoom) {
    let origin=game_vector(view+64,x,y,z);
    let target=game_vector(view+88,tx,ty,tz);
    let up=game_vector(view+112,0,1000000,0);
    focal=zoom;
    require(render_camera_into(view,origin,target,up,width,height,focal,55,180000,view+136),"Perspective camera");
    camera_x=x;camera_y=y;camera_z=z;
    render_float(frame,x,1000);render_float(frame+4,y,1000);render_float(frame+8,z,1000);
}
fn camera_update() {
    observed=observer();hide_body=0;clock_fx=tick;
    let p=observed;let x=game_x(p);let y=eye(p);let z=game_z(p);
    let fall=0;
    if tumbling(p) {
        let left=tumbling(p);
        fall=ease_ticks(wand_duration()-left,9)*ease_ticks(left-1,13)/1000;
        // Follow the pelvis instead of swinging the camera with the highest
        // arm. Widen the view on landing while leaving mouse aim untouched.
        let pelvis=sampled_rag(p);
        x=game_x(pelvis);z=game_z(pelvis);
        y=blend_thousand(y,game_y(pelvis)+364,fall);
    }
    focal=1540000;
    if overview {
        x=0;y=92000;z=30000;
        let half=as_max(61000,61000*height/width);
        require(game_ortho(view,0,4000,0,0,-980000,-140000,half*width/height,half,130000),"Map camera");
        camera_x=x;camera_y=y;camera_z=z;
        render_float(frame,x,1000);render_float(frame+4,y,1000);render_float(frame+8,z,1000);
    }else {
        let ahead=15000-12*fall;
        let tx=x+load64(p+AIM_X)*ahead/1000000;
        let ty=y+load64(p+AIM_Y)*ahead/1000000-fall/3;
        let tz=z+load64(p+AIM_Z)*ahead/1000000;
        if mode==MENU {
            clock_fx=menu_tick;focal=2210000;
            let a=render__sin(menu_tick*300%360000)/5200;
            tx=x+1210;ty=game_y(p)+1150;tz=z-214;
            x=x-1402+a;y=game_y(p)+1371;z=z-2930;
        }else {
            let yaw=load64(p+YAW);
            let shoulder=1540+fall;
            let dx=render__cos(yaw)*shoulder/1000000-load64(p+AIM_X)*4370/1000000;
            let dy=702+fall*3/2-load64(p+AIM_Y)*4370/1000000;
            let dz=render__sin(yaw)*shoulder/1000000-load64(p+AIM_Z)*4370/1000000;
            if has_king() {
                // A slightly higher shoulder keeps the arena floor and
                // raised hands visible when aiming up at the core.
                dy=as_max(-780,dy+348);
                let tremor=king_shake();
                dx=dx+render__sin(tick*87800)*tremor/1000000;
                dy=dy+render__cos(tick*79500)*tremor/1000000;
                ty=ty-render__cos(tick*69500)*tremor*2/1000000;
            }
            focal=focal-fall*170;
            // Keep the near corners off walls too. Only the view retracts.
            let t=scenery_hit(x,y,z,dx,dy,dz);
            let s= -1;
            while s<=1 {
                t=as_min(t,scenery_hit(x,y,z,dx+s*205,dy+157,dz+s*205));
                t=as_min(t,scenery_hit(x,y,z,dx+s*205,dy-157,dz-s*205));
                s=s+2;
            }
            if t<=1000000 {t=as_max(0,t-61000);}
            if t<406000 {hide_body=1;}
            x=x+dx*t/1000000;y=y+dy*t/1000000;z=z+dz*t/1000000;
            aim_point(p);
        }
        perspective(x,y,z,tx,ty,tz,focal);
    }
    render_float(frame+12,clock_fx,60);
    render_float(frame+16,ring,1000);render_float(frame+20,rules==ROYALE,1);
    let mood=0;let biome=0;
    if rules==DUNGEON {mood=1000+as_min(3000,(dungeon_floor-1)*375);biome=dungeon_biome;}
    render_float(frame+24,mood,1000);render_float(frame+28,biome,1);
}
fn draw_model(pass,handle,index,kind,x,y,z,sn,cs,flash,action) {
    render_float(pose,x,1000);render_float(pose+4,y,1000);render_float(pose+8,z,1000);
    render_float(pose+12,kind,1);
    render_float(pose+16,sn,1000000);render_float(pose+20,cs,1000000);
    render_float(pose+24,flash,1000);render_float(pose+28,action,1000);
    render_float(pose+32,camera_x,1000);render_float(pose+36,camera_y,1000);
    render_float(pose+40,camera_z,1000);render_float(pose+44,clock_fx,60);
    let count=load64(handle+8);
    if handle==orc && action>=0 {
        require(index>=0 && index<load64(handle+16),"Orc animation index");
        bytes_copy(pose+80,handle+24+index*joint_bytes,joint_bytes);
    }
    require(render_block(models,pass,"sw_block4",4,pose,pose_bytes) &&
        render_mesh_draw(load64(handle),models,pass,0,count),"Drawing a model");
}
fn draw_actors(pass) {
    let lens=view;
    if pass==2 {lens=light;}
    else {
        require(render_block(models,0,"sw_block1",1,light,64) &&
            render_texture(models,0,"sw_r4002",2,0x0de1,render_target_texture(load64(renderer+24))) &&
            render_block(models,0,"sw_block5",5,frame,224),"Model lighting");
    }
    require(render_block(models,pass,"sw_block0",0,lens,64),"Model camera");
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if living(p) && !load64(p+HIDDEN) && !(p==observed && hide_body) {
            let kind=species(p);
            let sn=render__sin(load64(p+YAW));let cs=render__cos(load64(p+YAW));
            if kind==TROLL || kind==ZOMBIE {
                let dance=load64(p+WALK)*walk_frames/360000;
                let age=actor_windup(i);let action=age*1000/24;
                if kind==TROLL && age {
                    let style=actor_heavy(i);
                    let impact=orc_impact_tick(style);
                    let sample=as_min(attack_samples-1,pose_phase*attack_samples/1000);
                    if age==impact {sample=attack_samples-1;}
                    dance=walk_frames+(age-1)*attack_samples+sample;
                    if style==2 {dance=dance+orc_duration(1)*attack_samples;}
                    action=as_min(age*1000/impact,as_max(0,1000-(age-impact)*90));
                }
                let origin=p;
                if tumbling(p) {
                    origin=sampled_rag(p);sn=0;cs=1000000;action= -1000;
                    orc_palette(p,origin,pose+80);
                }
                draw_model(pass,orc,dance,kind,game_x(origin),game_y(origin),game_z(origin),sn,cs,
                    load64(p+HURT)*1000/16,action);
            }else if kind==WIZARD && !tumbling(p) {
                let k=ability(p);let handle=0;
                if sword(k) {
                    let b=drawn_blade(p);let j=0;
                    while j<3 {
                        render_float(pose+48+j*4,load64(b+B_AXIS+j*8),1000000);
                        render_float(pose+64+j*4,load64(b+B_EDGE+j*8),1000000);
                        j=j+1;
                    }
                    render_float(pose+60,load64(b+B_SCALE),1000);
                    draw_model(pass,blade,0,k,game_x(b),game_y(b),game_z(b),0,1000000,0,0);
                }
                if k==REPLAY || k==ARC || k==PULSE || k==GRAV_GUN {handle=rifle;}
                // The detailed held prop is narrower than one shadow texel.
                if handle && !pass {
                    let g=grips+i*24;
                    draw_model(pass,handle,0,k,load64(g)*2,load64(g+8)*2,load64(g+16)*2,sn,cs,
                        as_min(1000,load64(p+CAST)*83),0);
                }
            }
        }
        i=i+1;
    }
}
// Six local emitters. Positive energy lights the stone with fire, negative
// energy produces cold light. The shadow pass stays independent of sparks.
fn emit_color(x,y,z,strength,red,green,blue) {
    if emitters>=6 || dist2(x-camera_x,z-camera_z)>33000*33000 {return 0;}
    let data=frame+32+emitters*32;
    render_float(data,x,1000);render_float(data+4,y,1000);render_float(data+8,z,1000);
    render_float(data+12,game_abs(strength),1000);
    render_float(data+16,red,100);render_float(data+20,green,100);render_float(data+24,blue,100);
    emitters=emitters+1;
}
fn emit_light(x,y,z,strength) {
    if strength<0 {return emit_color(x,y,z,strength,16,72,100);}
    return emit_color(x,y,z,strength,100,38,6);
}
fn wand_light(x,y,z,strength) {return emit_color(x,y,z,strength,62,24,100);}
fn scene_lights() {
    bytes_fill(frame+32,0,192);emitters=0;
    if has_king() {king_light();}
    let i=0;
    while i<explosion_max && emitters<6 {
        let f=explosion((explosion_next+explosion_max-1-i)%explosion_max);
        let age=clock_fx-load64(f+24);
        if load64(f+32) && age>=0 && age<21 {
            emit_light(game_x(f),game_y(f)+650,game_z(f),load64(f+32)*(21-age)/12);
        }
        i=i+1;
    }
    i=0;
    while i<shot_max && emitters<6 {
        let b=bolt(i);
        if load64(b) {
            let k=load64(b+KIND);let power= -1900;
            if k==CAST_FLAME || k==BOMB {power=3470+load64(b+FIRE_POWER)*29;}
            if k==FLAME_JET {power=1540;}
            if k==STAFF {wand_light(load64(b+8),load64(b+16),load64(b+24),2210);}
            else if k!=PULSE && k!=BOW {emit_light(load64(b+8),load64(b+16),load64(b+24),power);}
        }
        i=i+1;
    }
    i=0;
    while i<32 && emitters<6 {
        let s=spark((next_spark+31-i)%32);
        if load64(s)>3 {
            let power=load64(s)*263;
            if (load64(s+32)&255)>180 {power= -power;}
            if load64(s+32)==bolt_color(STAFF) {wand_light(load64(s+8),load64(s+16),load64(s+24),power);}
            else {emit_light(load64(s+8),load64(s+16),load64(s+24),power);}
        }
        i=i+1;
    }
    i=0;
    while i<max_fighters && emitters<6 {
        let p=actor(i);
        if living(p) && !load64(p+HIDDEN) {
            if tumbling(p) {
                let v=game_ragdoll_chest(sampled_rag(p));
                wand_light(game_x(v),game_y(v)+212,game_z(v),620+42*tumbling(p));
            }else if guarding(p) || parrying(p) {
                emit_light(game_x(p)+load64(p+AIM_X)/1200,eye(p)-280,game_z(p)+load64(p+AIM_Z)/1200,-2140);
            }else if actor_fire_ticks(i) {
                let grip=grips+i*24;
                emit_light(game_x(grip)*2,game_y(grip)*2+720,game_z(grip)*2,1500+actor_fire_ticks(i)*29);
            }else if species(p)==TROLL && actor_windup(i) {
                let style=actor_heavy(i);let charge=actor_windup(i)*1000/orc_impact_tick(style);
                if charge<1000 {emit_light(orc_center_x(p,style),game_y(p)+350,orc_center_z(p,style),600+charge);}
            }else if load64(p+CHANNEL)==FLIGHT {
                emit_light(game_x(p),game_y(p)-310,game_z(p),-2010);
            }
        }
        i=i+1;
    }
    i=0;
    while i<piece_count && emitters<6 {
        let c=piece(i);
        if load8(c+4) {emit_light(cx(c),cy(c)+730,cz(c),2800+render__sin((tick*10000+i*7000)%360000)/4700);}
        i=i+1;
    }
    if rules==ESCAPE {emit_light(rune_x(mission),1290,rune_z(mission),-3650);}
    if rules==DUNGEON && emitters<6 {
        let gz=dungeon_gate_z;
        if dist2(camera_x,gz-camera_z)<=33000*33000 {
            let power=2900;if dungeon_cleared {power= -3800;}
            emit_light(0,1650,gz,power);
        }
        let d=dungeon_bound+120;let side= -1;
        while side<=1 && emitters<6 {
            let k= -18000;
            while k<=18000 && emitters<6 {
                if dist2(k-game_x(observed),side*d-game_z(observed))<18000*18000 {
                    emit_light(k,3850,side*d,4100);
                }
                if emitters<6 && dist2(side*d-game_x(observed),k-game_z(observed))<18000*18000 {
                    emit_light(side*d,3850,k,4100);
                }
                k=k+9000;
            }
            side=side+2;
        }
    }
}
fn draw_costumes(material,pass) {
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if showing(p) && species(p)==WIZARD {
            let item=outfit(i);let local=load64(item);let mesh=load64(item+8);
            if !mesh {
                mesh=require(game_batch_mesh(device),"Wizard mesh");
                store64(item+8,mesh);store64(item+96,0);
            }
            if !load64(item+96) {
                require(render_mesh_upload(mesh,game_vertices(local),game_count(local),0x88e4),"Wizard upload");
                store64(item+96,1);
            }
            require(render_block(material,pass,"sw_block10",10,item+32,64) &&
                render_mesh_draw(mesh,material,pass,0,load64(item+104)) &&
                render_block(material,pass,"sw_block10",10,item+112,64) &&
                render_mesh_draw(mesh,material,pass,load64(item+104),load64(item+176)),"Drawing wizard outfit");
        }
        i=i+1;
    }
}
fn draw_world() {
    camera_update();
    draw_view();
}
fn draw_view() {
    finish_size();
    let casters=effects();scene_lights();
    // Interleave the packed, animated models with the SDK's two arena
    // passes so the same pose casts and receives the world shadow.
    let material=load64(renderer+8);let mesh=load64(renderer+16);let shadow=load64(renderer+24);
    // The SDK scene mark separates the cached terrain from moving actors.
    // A crumbling wall updates the terrain buffer, never the outer forest.
    let fixed=load64(scene+24);
    require(game_scene_ok(scene),"Dynamic geometry exceeded its limits");
    if uploaded_revision!=cached_scenery {
        require(render_mesh_upload(arena_mesh,game_vertices(scene),fixed,0x88e4),"Uploading terrain");
        uploaded_revision=cached_scenery;
    }
    require(render_mesh_upload(mesh,game_vertices(scene)+fixed*16,game_count(scene)-fixed,0x88e0) &&
        render_begin(device,shadow,width,height) && render_block(material,2,"sw_block1",1,light,64) &&
        render_block(material,2,"sw_block10",10,identity,64) &&
        render_block(material,2,"sw_block11",11,frame,16) &&
        render_mesh_draw(arena_mesh,material,2,floor_vertices,fixed-floor_vertices) &&
        render_mesh_draw(mesh,material,2,0,casters-fixed) &&
        (rules==DUNGEON || render_mesh_draw(skyline_mesh,material,2,0,game_count(skyline))),"Arena shadows");
    draw_costumes(material,2);draw_actors(2);
    require(render_begin(device,hdr,width,height) &&
        render_block(material,0,"sw_block0",0,view,64) &&
        render_block(material,0,"sw_block1",1,light,64) &&
        render_block(material,0,"sw_block4",4,frame,224) &&
        render_texture(material,0,"sw_r4002",2,0x0de1,render_target_texture(shadow)) &&
        render_texture(material,0,"sw_r4006",6,0x0de1,slate_map) &&
        render_texture(material,0,"sw_r4008",8,0x0de1,oak_map) &&
        render_texture(material,0,"sw_r4012",12,0x0de1,horizon_map) &&
        render_block(material,0,"sw_block10",10,identity,64) &&
        render_block(material,0,"sw_block11",11,frame,16) &&
        render_mesh_draw(arena_mesh,material,0,0,fixed) &&
        render_mesh_draw(mesh,material,0,0,trail_start-fixed) &&
        (rules==DUNGEON || render_mesh_draw(skyline_mesh,material,0,0,game_count(skyline))),"Drawing the arena");
    draw_costumes(material,0);
    require(render_block(sky,0,"sw_block0",0,view,64) &&
        render_block(sky,0,"sw_block1",1,light,64) &&
        render_texture(sky,0,"sw_r4006",6,0x0de1,horizon_map) &&
        render_texture(sky,0,"sw_r4008",8,0x0de1,slate_map) &&
        render_block(sky,0,"sw_block4",4,frame,32) && render_fullscreen(sky,0),"Sky");
    draw_actors(0);
    if trail_start<game_count(scene) {
        // The finish pass reads reciprocal depth from alpha. Blend colour
        // only, keeping both the depth buffer and that channel intact.
        render_gl(device,"glColorMask",1,1,1,0,0,0);
        require(render_block(ribbons,1,"sw_block0",0,view,64) &&
            render_mesh_draw(mesh,ribbons,1,trail_start-fixed,game_count(scene)-trail_start),"Sword trails");
        render_gl(device,"glColorMask",1,1,1,1,0,0);
    }
    finish_world();
}
