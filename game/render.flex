import "scene.flex";
import "../target/shaders.flex";

global device=0;
global renderer=0;
global sky=0;
global models=0;
global orc=0;
global rifle=0;
global blade=0;
global view=0;
global light=0;
global frame=0;
global pose=0;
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

// Uploaded once. Each animation frame occupies one contiguous draw range.
fn model_load(path) {
    let data=read_asset(path);
    let count=load64(data);let frames=load64(data+8);
    require(count>0 && count<=2000000 && frames>0 && frames<=128 &&
            count*frames*36+16==load64(data-8),path);
    let handle=alloc(24);
    let mesh=require(render_packed_mesh(device),path);
    require(render_mesh_upload(mesh,data+16,count*frames,0x88e4),path);
    release_asset(data);
    store64(handle,mesh);store64(handle+8,count);store64(handle+16,frames);
    return handle;
}
fn graphics_init() {
    scene=game_scene(300000);local_points=alloc(96);grips=alloc(max_fighters*24);
    require(build_arena(),"Arena geometry exceeded its limits");
    view=game_view();light=game_view();frame=alloc(224);pose=alloc(48);
    require(game_ortho(light,0,6500,0,720000,-780000,460000,81000,75000,96000),"Light camera");
    renderer=require(game_renderer(device,shader_stone_vertex(device),shader_stone_fragment(device),
        shader_depth_vertex(device),shader_depth_fragment(device),2048),"Arena renderer");
    if !render_is_webgpu(device) {
        require(render_depth_compare(load64(renderer+24),1),"Shadow comparison");
    }
    render_material_state(load64(renderer+8),0,0);
    sky=require(render_material(device,shader_sky_vertex(device),shader_sky_fragment(device)),"Sky material");
    models=require(render_material(device,shader_model_vertex(device),shader_model_fragment(device)),"Model material");
    render_material_state(models,0,0);
    orc=model_load("target/orkki.mesh");
    rifle=model_load("target/ak47.mesh");
    blade=model_load("target/katana.mesh");
}
fn graphics_close() {
    render_mesh_close(load64(orc));render_mesh_close(load64(rifle));render_mesh_close(load64(blade));
    render_material_close(models);render_material_close(sky);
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
fn camera_update() {
    observed=observer();hide_body=0;clock_fx=tick;
    let p=observed;let x=game_x(p);let y=eye(p);let z=game_z(p);
    focal=1540000;
    if overview {
        x=0;y=92000;z=30000;
        let half=as_max(61000,61000*height/width);
        require(game_ortho(view,0,4000,0,0,-980000,-140000,half*width/height,half,130000),"Map camera");
    }else {
        let tx=x+load64(p+AIM_X)*15/1000;
        let ty=y+load64(p+AIM_Y)*15/1000;
        let tz=z+load64(p+AIM_Z)*15/1000;
        if mode==MENU {
            clock_fx=menu_tick;focal=2210000;
            let a=render__sin(menu_tick*300%360000)/5200;
            tx=x+1210;ty=game_y(p)+1150;tz=z-214;
            x=x-1402+a;y=game_y(p)+1371;z=z-2930;
        }else {
            let yaw=load64(p+YAW);
            let dx=render__cos(yaw)*1540/1000000-load64(p+AIM_X)*4370/1000000;
            let dy=702-load64(p+AIM_Y)*4370/1000000;
            let dz=render__sin(yaw)*1540/1000000-load64(p+AIM_Z)*4370/1000000;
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
        let origin=game_vector(view+64,x,y,z);
        let target=game_vector(view+88,tx,ty,tz);
        let up=game_vector(view+112,0,1000000,0);
        require(render_camera_into(view,origin,target,up,width,height,focal,55,180000,view+136),"Perspective camera");
    }
    camera_x=x;camera_y=y;camera_z=z;
    render_float(frame,x,1000);render_float(frame+4,y,1000);render_float(frame+8,z,1000);
    render_float(frame+12,clock_fx,60);
    render_float(frame+16,ring,1000);render_float(frame+20,rules==ROYALE,1);
    render_float(frame+24,game_x(p),1000);render_float(frame+28,game_z(p),1000);
}
fn draw_model(handle,index,kind,x,y,z,sn,cs,flash,action) {
    render_float(pose,x,1000);render_float(pose+4,y,1000);render_float(pose+8,z,1000);
    render_float(pose+12,kind,1);
    render_float(pose+16,sn,1000000);render_float(pose+20,cs,1000000);
    render_float(pose+24,flash,1000);render_float(pose+28,action,1000);
    render_float(pose+32,camera_x,1000);render_float(pose+36,camera_y,1000);
    render_float(pose+40,camera_z,1000);render_float(pose+44,clock_fx,60);
    let count=load64(handle+8);
    require(render_block(models,0,"sw_block4",4,pose,48) &&
        render_mesh_draw(load64(handle),models,0,index*count,count),"Drawing a model");
}
fn draw_actors() {
    require(render_block(models,0,"sw_block0",0,view,64),"Model camera");
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if living(p) && !load64(p+HIDDEN) && !(p==observed && hide_body) {
            let kind=species(p);
            let sn=render__sin(load64(p+YAW));let cs=render__cos(load64(p+YAW));
            if kind==TROLL || kind==ZOMBIE {
                let dance=load64(p+WALK)*load64(orc+16)/360000;
                draw_model(orc,dance,kind,game_x(p),game_y(p),game_z(p),sn,cs,
                    load64(p+HURT)*1000/16,actor_windup(i)*1000/24);
            }else if kind==WIZARD {
                let k=ability(p);let handle=0;
                if k==KATANA || k==METHUSELAH {handle=blade;}
                if k==REPLAY || k==ARC || k==PULSE || k==GRAV_GUN {handle=rifle;}
                if handle {
                    let g=grips+i*24;
                    let arc=0;
                    if load64(p+SWING) {arc=render__sin(load64(p+SWING)*6300)/1000;}
                    draw_model(handle,0,k,load64(g)*2,load64(g+8)*2,load64(g+16)*2,sn,cs,
                        as_min(1000,load64(p+CAST)*83),arc);
                }
            }
        }
        i=i+1;
    }
}
// Six local emitters. Positive energy lights the stone with fire, negative
// energy produces cold light. The shadow pass stays independent of sparks.
fn emit_light(x,y,z,strength) {
    if emitters>=6 || dist2(x-camera_x,z-camera_z)>33000*33000 {return 0;}
    let data=frame+32+emitters*32;
    render_float(data,x,1000);render_float(data+4,y,1000);render_float(data+8,z,1000);
    render_float(data+12,game_abs(strength),1000);
    if strength<0 {
        render_float(data+16,16,100);render_float(data+20,72,100);render_float(data+24,1,1);
    }else {
        render_float(data+16,1,1);render_float(data+20,38,100);render_float(data+24,6,100);
    }
    emitters=emitters+1;
}
fn scene_lights() {
    bytes_fill(frame+32,0,192);emitters=0;
    let i=0;
    while i<shot_max && emitters<6 {
        let b=bolt(i);
        if load64(b) {
            let k=load64(b+KIND);let power= -1900;
            if k==CAST_FLAME || k==BOMB {power=3470;}
            if k==FLAME_JET {power=1540;}
            if k!=PULSE && k!=BOW {emit_light(load64(b+8),load64(b+16),load64(b+24),power);}
        }
        i=i+1;
    }
    i=0;
    while i<32 && emitters<6 {
        let s=spark((next_spark+31-i)%32);
        if load64(s)>3 {
            let power=load64(s)*263;
            if (load64(s+32)&255)>180 {power= -power;}
            emit_light(load64(s+8),load64(s+16),load64(s+24),power);
        }
        i=i+1;
    }
    i=0;
    while i<max_fighters && emitters<6 {
        let p=actor(i);
        if living(p) && !load64(p+HIDDEN) {
            if guarding(p) || parrying(p) {
                emit_light(game_x(p)+load64(p+AIM_X)/1200,eye(p)-280,game_z(p)+load64(p+AIM_Z)/1200,-2140);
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
}
fn draw_world() {
    camera_update();
    let casters=effects();scene_lights();
    require(render_block(load64(renderer+8),0,"sw_block4",4,frame,224),"Scene uniforms");
    require(game_draw(renderer,scene,view,light,width,height,casters),"Drawing the arena");
    if !overview {require(render_block(sky,0,"sw_block0",0,view,64) && render_fullscreen(sky,0),"Sky");}
    draw_actors();
}
