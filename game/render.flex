import "scene.flex";
import "fallen-orc.flex";
import "slice-mesh.flex";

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
global flames=0;
global flow_map=0;
global orc=0;
global rifle=0;
global blade=0;
global view=0;
global light=0;
global frame=0;
global pose=0;
global pose_bytes=1664;
global frame_bytes=1712;
global max_lights=16;
global joint_bytes=1536;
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
global first_person=0;
global vr_mode=0;
global vr_ipd=64;
global vr_session=0;
global vr_eye= -1;
global vr_view_origin=0;
global vr_view_basis=0;
global vr_base_basis=0;
global vr_eye_pos=0;
global vr_hand_pos=0;
global vr_hand_basis=0;
global vr_hand_in=0;
global vr_prev_yaw=0;
global vr_prev_pitch=0;
global vr_has_head=0;
global vr_held=0;
global vr_prev_btns=0;
global vr_prev_stick_r=0;
global vr_playspace_yaw=0;
global vr_hand_mode_l=0;
global vr_hand_mode_r=0;
global vr_hand_joints=0;
global vr_hand_gest=0;
global vr_prev_gest=0;
global HOLSTER_BACK=0;
global HOLSTER_LEFT=1;
global HOLSTER_RIGHT=2;
global holster_slots=0;
global holster_hover= -1;
global holster_hover_hand= -1;
global holster_prev_grab_l=0;
global holster_prev_grab_r=0;
global holster_toast=0;
global holster_toast_msg=0;
global fp_toast=0;
global vr_bow_active=0;
global vr_crank_angle=0;
global vr_wind_progress=0;
global vr_wind_last_charge=0;
global vr_wind_prev_x=0;
global vr_wind_prev_y=0;
global vr_wind_prev_z=0;
global vr_wind_has_prev=0;
global vr_bow_pull_mm=0;
global vr_bow_front_hand=1;
global vr_bow_aim_set=0;
global vr_bow_aim_x=0;
global vr_bow_aim_y=0;
global vr_bow_aim_z=0;
global vr_bow_hold_aim=0;
global vr_sword_from=0;
global vr_sword_to=0;
global vr_sword_sample=0;
global vr_sword_phase=0;
global vr_sword_mode=0;
global vr_sword_has_prev=0;
global vr_sword_owner=0;
global vr_sword_kind=0;
global vr_sword_reset=0;
fn model_load(path,frames) {
    let data=read_asset(path);
    let count=load64(data);let size=0;
    if frames>1 {size=frames*joint_bytes;}
    require(count>0 && count<=2000000 && frames==load64(data+8) &&
            count*36+16+size==load64(data-8),path);
    let handle=alloc(24+size);
    let mesh=require(render_packed_mesh(device),path);
    require(render_mesh_upload(mesh,data+16,count,0x88e4),path);
    if size {
        slices_init(data+16,count);
        bytes_copy(handle+24,data+16+count*36,size);
    }
    release_asset(data);
    store64(handle,mesh);store64(handle+8,count);store64(handle+16,frames);
    return handle;
}
fn graphics_init() {
    init_impacts();
    scene=game_scene(world_triangles);local_points=alloc(96);grips=alloc(max_fighters*24);
    require(build_arena() && build_skyline(),"Arena geometry exceeded its limits");
    skyline_mesh=require(game_batch_mesh(device),"Skyline mesh");
    require(render_mesh_upload(skyline_mesh,game_vertices(skyline),game_count(skyline),0x88e4),"Skyline geometry");
    arena_mesh=require(game_batch_mesh(device),"Terrain mesh");uploaded_revision= -1;
    identity=render_identity(alloc(64));
    view=game_view();light=game_view();frame=alloc(frame_bytes);pose=alloc(pose_bytes);
    horizon_map=landscape_texture("target/horizon.rgba",6144,512);
    slate_map=landscape_texture("target/slate.rgba",1024,1024);
    oak_map=landscape_texture("target/oak.rgba",1024,1024);
    flow_map=landscape_texture("target/flow.rgba",528,528);
    // Opposite the sun used for the mountain bake. The shaders recover
    // the same direction from this matrix for every material and the sky.
    require(game_ortho(light,0,12500,0,560000,-360000,1000000,81000,49000,96000),"Light camera");
    init_materials();
    orc=model_load("target/orkki.mesh",walk_frames+attack_samples*(orc_duration(1)+orc_duration(2)));
    rifle=model_load("target/ak47.mesh",1);
    blade=model_load("target/katana.mesh",1);
    finish_init();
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
    if guide_active && p==self() && display_hand(p) {
        if ability(p)==STAFF {
            let b=drawn_blade(p);
            let x=game_x(b+B_TIP);let y=game_y(b+B_TIP);let z=game_z(b+B_TIP);
            let dx=game_x(b+B_AXIS)*90/1000;let dy=game_y(b+B_AXIS)*90/1000;let dz=game_z(b+B_AXIS)*90/1000;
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
            return 1;
        }
        // Mark the bevel at the working distance, including blade curvature.
        // The view direction stays fixed while the player draws the stroke.
        blade_point(drawn_blade(p),blade_pt,2255,89);
        cursor_x=game_x(blade_pt);cursor_y=game_y(blade_pt);cursor_z=game_z(blade_pt);
        return 1;
    }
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
    if replay_playing {return actor(as_clamp(replay_seat,0,max_fighters-1));}
    if living(self()) || rules==DUEL || result || watching_fall(self()) {return self();}
    let i=0;
    while i<max_fighters {
        if living(actor(i)) && species(actor(i))==WIZARD && !load64(actor(i)+HIDDEN) &&
            ((rules!=MOBA && rules!=CTF) || !hostile(actor(i),self())) {return actor(i);}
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
// Retract against the nearest obstruction at the centre or either corner.
fn view_clearance(x,y,z,dx,dy,dz) {
    let t=scenery_hit(x,y,z,dx,dy,dz);
    let s= -1;
    while s<=1 {
        t=as_min(t,scenery_hit(x,y,z,dx+s*205,dy+157,dz+s*205));
        t=as_min(t,scenery_hit(x,y,z,dx+s*205,dy-157,dz-s*205));
        s=s+2;
    }
    if t<=1000000 {return as_max(0,t-61000);}
    return 1000000;
}
fn camera_update() {
    observed=observer();hide_body=0;clock_fx=tick+impact_extra;
    let p=observed;let x=game_x(p);let y=view_eye(p);let z=game_z(p);
    let fall=0;let down=fallen(p) && !vr_mode && mode!=MENU;
    if down {
        let age=impact_phase(load64(reaction(p)+KO_BORN));
        let blend=13;if load64(reaction(p)+KO_SPELL)==CAST_FLAME {blend=9;}
        fall=pose_weight(age,0,blend)-pose_weight(age,impact_duration-22,22);
        let pelvis=sampled_fall(p);let chest=game_ragdoll_chest(pelvis);
        x=blend_thousand(x,(game_x(pelvis)*2+game_x(chest))/3,fall);
        z=blend_thousand(z,(game_z(pelvis)*2+game_z(chest))/3,fall);
        y=blend_thousand(y,game_y(pelvis)+410,fall);
    }else if tumbling(p) {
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
        if arena_id==VAULT {half=as_max(20700,20700*height/width);}
        if arena_id==VAULT && vault_upstairs {half=as_max(22800,22800*height/width);}
        if arena_id==MINISTRY {half=as_max(51500,51500*height/width);}
        require(game_ortho(view,0,4000,0,0,-980000,-140000,half*width/height,half,130000),"Map camera");
        camera_x=x;camera_y=y;camera_z=z;
        render_float(frame,x,1000);render_float(frame+4,y,1000);render_float(frame+8,z,1000);
    }else if replay_playing && replay_cam==REPLAY_CAM_GOD {
        hide_body=0;
        game_freecam_target(replay_freecam,replay_cam_tmp,10000);
        perspective(game_x(replay_freecam),game_y(replay_freecam),game_z(replay_freecam),
            game_x(replay_cam_tmp),game_y(replay_cam_tmp),game_z(replay_cam_tmp),1360000);
    }else if replay_playing && replay_cam==REPLAY_CAM_OVERHEAD {
        hide_body=0;
        let cx=0;let cy=0;let cz=0;let n=0;let i=0;
        while i<max_fighters {
            let q=actor(i);
            if living(q) && species(q)==WIZARD && (i<humans || rules==DUEL || rules==ROYALE || rules==MOBA || rules==CTF) {
                cx=cx+game_x(q);cy=cy+game_y(q);cz=cz+game_z(q);n=n+1;
            }
            i=i+1;
        }
        if n>0 {cx=cx/n;cy=cy/n;cz=cz/n;}
        else {cx=game_x(p);cy=game_y(p);cz=game_z(p);}
        if arena_id==VAULT {
            // Frame the entire floor at the default zoom, then follow the
            // duel as the viewer zooms in. Leave room for the transport.
            let wide=as_clamp((replay_overhead_zoom-12500)/14,0,1000);
            cx=blend_thousand(cx,0,wide);cz=blend_thousand(cz,4600,wide);
        }
        if arena_id==MINISTRY {
            let wide=as_clamp((replay_overhead_zoom-18500)/24,0,1000);
            cx=blend_thousand(cx,0,wide);cz=blend_thousand(cz,6000,wide);
        }
        cx=cx+replay_pan_x;cz=cz+replay_pan_z;
        perspective(cx,cy+replay_overhead_zoom,cz+replay_overhead_zoom*82/100,cx,cy+900,cz,1480000);
    }else {
        let ahead=15000-12*fall;
        // Keep the crystal clear of the pickup and flight path at Gravity's
        // shorter working distance. Never offset first-person or VR aim.
        let pulling=loose_enabled && !first_person && !vr_mode && !down && !tumbling(p) &&
            mode!=MENU && ability(p)==GRAVITY;
        if pulling {ahead=8200;}
        let tx=x+load64(p+AIM_X)*ahead/1000000;
        let ty=y+load64(p+AIM_Y)*ahead/1000000-fall/3;
        let tz=z+load64(p+AIM_Z)*ahead/1000000;
        if mode==MENU {
            clock_fx=menu_tick;focal=2210000;
            let a=render__sin(menu_tick*300%360000)/5200;
            tx=x+1210;ty=game_y(p)+1150;tz=z-214;
            x=x-1402+a;y=game_y(p)+1371;z=z-2930;
        }else if (first_person || vr_mode) && !tumbling(p) && !down {
            hide_body=1;
            focal=1280000;
            aim_point(p);
        }else {
            let yaw=load64(p+YAW);
            // Leave room for the wizard and keep the staff clear of the
            // crosshair on tall displays.
            let shoulder=1540+fall;
            if pulling {shoulder=2290;}
            if width<height {
                shoulder=shoulder*(height+width)/(2*height);
                focal=focal*(3*height+width)/(4*height);
                // In portrait, keep both stair entrances in view from
                // the centre of a Vault spawn court.
                if vault_upstairs {
                    focal=as_max(750000,as_min(focal,1810000*width/height));
                    shoulder=shoulder*2/3;
                }
            }
            let back=4370;let lift=702;
            if pulling {back=3940;lift=920;}
            if down {
                // Settle the camera over the last heading, even when the
                // killing shot arrived while looking straight up or down.
                tx=blend_thousand(tx,x,fall);ty=blend_thousand(ty,y-370,fall);tz=blend_thousand(tz,z,fall);
                shoulder=blend_thousand(shoulder,650,fall);
                if first_person {
                    shoulder=shoulder*fall/1000;back=back*fall/1000;lift=lift*fall/1000;
                    if fall<260 {hide_body=1;}
                }
            }else if guide_focus && p==self() && !tumbling(p) {
                // Ease into reach over 150 ms. Interpolate inverse depth
                // so the view turns evenly as the camera comes forward.
                let focus=ease_ticks(guide_focus,9000000);
                shoulder=blend_thousand(shoulder,1640,focus);
                back=blend_thousand(back,730,focus);lift=blend_thousand(lift,920,focus);
                let depth=19370*2310*1000/(2310*(1000-focus)+19370*focus);
                ahead=depth-back;
                tx=x+load64(p+AIM_X)*ahead/1000000;
                ty=y+load64(p+AIM_Y)*ahead/1000000-215*focus/1000;
                tz=z+load64(p+AIM_Z)*ahead/1000000;
            }
            let dx=render__cos(yaw)*shoulder/1000000-load64(p+AIM_X)*back/1000000;
            let dy=lift+fall*3/2-load64(p+AIM_Y)*back/1000000;
            let dz=render__sin(yaw)*shoulder/1000000-load64(p+AIM_Z)*back/1000000;
            if down {
                // Front-on hits would hide the whole fall behind the hat.
                // Keep the existing shoulder and ease sideways for a clear
                // view of the landing. Side hits already read in profile.
                let c=reaction(p);let sn=render__sin(yaw);let cs=render__cos(yaw);
                let along=game_abs(sn*load64(c+KO_DX)-cs*load64(c+KO_DZ))/1000000;
                let drift=pose_weight(impact_phase(load64(c+KO_BORN)),2,28)*along/1000;
                let offset=1150+drift*13/10;let depth=3610-drift*89/100;
                if load64(c+KO_SPELL)==CAST_FLAME {
                    // Move off the flight line before the body reaches a
                    // wall behind the victim. Keep following the rebound.
                    let swing=pose_weight(impact_phase(load64(c+KO_BORN)),0,13)*along/1000;
                    offset=offset+2*swing;depth=depth-4*swing;
                }
                dx=blend_thousand(dx,(cs*offset-sn*depth)/1000000,fall);
                dy=blend_thousand(dy,1940,fall);
                dz=blend_thousand(dz,(sn*offset+cs*depth)/1000000,fall);
            }
            let tremor=0;
            if has_king() {
                // A slightly higher shoulder keeps the arena floor and
                // raised hands visible when aiming up at the core.
                dy=as_max(-780,dy+348);
                tremor=king_shake();
            }
            if !(replay_playing && game_replay_paused(replay_player)) {
                tremor=tremor+blast_shake();
                if vault_supports && tick>=landing_tick && tick-landing_tick<20 {
                    let near=as_max(0,20000-render_root(dist2(x-landing_x,z-landing_z)));
                    tremor=tremor+near*(20-tick+landing_tick)/2700;
                }
            }
            if tremor>0 {
                dx=dx+render__sin(tick*87800)*tremor/1000000;
                dy=dy+render__cos(tick*79500)*tremor/1000000;
                ty=ty-render__cos(tick*69500)*tremor*2/1000000;
            }
            focal=focal-fall*170;
            let t=view_clearance(x,y,z,dx,dy,dz);
            if down && fall>420 && t<790000 {
                // In a corner, prefer an open side to hiding the body on
                // impact. Check the blended direction against cover too.
                let a=render__cos(yaw);let b=render__sin(yaw);
                let side=1;let best=t;let chosen_x=dx;let chosen_z=dz;
                while side>= -1 && best<930000 {
                    let u=(a*side*3440+b*1220)/1000000;
                    let v=(b*side*3440-a*1220)/1000000;
                    let clear=view_clearance(x,y,z,u,dy,v);
                    if clear>best {best=clear;chosen_x=u;chosen_z=v;}
                    side=side-2;
                }
                if best>t {
                    let w=ease_ticks(790000-t,460000);
                    let u=blend_thousand(dx,chosen_x,w);let v=blend_thousand(dz,chosen_z,w);
                    let clear=view_clearance(x,y,z,u,dy,v);
                    if clear>t {dx=u;dz=v;t=clear;}
                    else if t<340000 {dx=chosen_x;dz=chosen_z;t=best;}
                }
            }
            if t<406000 && (!down || t<158000) {hide_body=1;}
            x=x+dx*t/1000000;y=y+dy*t/1000000;z=z+dz*t/1000000;
            aim_point(p);
        }
        perspective(x,y,z,tx,ty,tz,focal);
    }
    render_float(frame+12,clock_fx,60);
    render_float(frame+16,ring,1000);render_float(frame+20,rules==ROYALE,1);
    let mood=0;let biome=0;
    if indoor_arena() {mood= -1000;}
    if arena_id==MINISTRY {biome=1;}
    if rules==DUNGEON {mood=1000+as_min(3000,(dungeon_floor-1)*375);biome=dungeon_biome;}
    render_float(frame+24,mood,1000);render_float(frame+28,biome,1);
}
fn draw_model(pass,handle,index,kind,x,y,z,sn,cs,flash,action,sev,only,mark) {
    render_float(pose,x,1000);render_float(pose+4,y,1000);render_float(pose+8,z,1000);
    render_float(pose+12,kind,1);
    render_float(pose+16,sn,1000000);render_float(pose+20,cs,1000000);
    render_float(pose+24,flash,1000);render_float(pose+28,action,1000);
    render_float(pose+32,camera_x,1000);render_float(pose+36,camera_y,1000);
    render_float(pose+40,camera_z,1000);render_float(pose+44,clock_fx,60);
    draw_skin_mark(pose+80+joint_bytes,mark);
    let count=load64(handle+8);
    if handle==orc && action>=0 {
        require(index>=0 && index<load64(handle+16),"Orc animation index");
        bytes_copy(pose+80,handle+24+index*joint_bytes,joint_bytes);
    }
    if sev || only {return draw_cut_model(pass,sev,only);}
    require(render_block(models,pass,"sw_block4",4,pose,pose_bytes) &&
        render_mesh_draw(load64(handle),models,pass,0,count),"Drawing a model");
}
fn draw_actors(pass) {
    let lens=view;
    if pass==2 {lens=light;}
    else {
        require(render_block(models,0,"sw_block1",1,light,64) &&
            render_texture(models,0,"sw_r4002",2,0x0de1,render_target_texture(load64(renderer+24))) &&
            render_block(models,0,"sw_block5",5,frame,frame_bytes),"Model lighting");
    }
    require(render_block(models,pass,"sw_block0",0,lens,64),"Model camera");
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        let vm_actor=(first_person || vr_mode) && p==observed && hide_body && !pass && !tumbling(p);
        if living(p) && !(load64(p+HIDDEN) && !(replay_playing && replay_cam!=REPLAY_CAM_PLAYER)) && (!(p==observed && hide_body) || vm_actor) {
            let kind=species(p);
            bytes_copy(pose+1648,frame+560+i*16,16);
            let sn=render__sin(frost_yaw(p));let cs=render__cos(frost_yaw(p));
            if kind==TROLL || kind==ZOMBIE {
                let dance=orc_pose_frame(p,pose_phase);
                let age=actor_windup(i);let action=age*1000/24;
                if kind==TROLL && age {
                    let style=actor_heavy(i);
                    let impact=orc_impact_tick(style);
                    action=as_min(age*1000/impact,as_max(0,1000-(age-impact)*90));
                }
                let origin=p;
                if tumbling(p) {
                    origin=sampled_rag(p);sn=0;cs=1000000;action= -1000;
                    orc_palette(p,origin,pose+80);
                }
                let sev=load64(p+SEVERED);
                let wound=as_min(1000,(load64(p+IMPALE)&65535)*60);
                render_float(pose+48,sev&7,1);render_float(pose+52,0,1);
                render_float(pose+56,0,1);render_float(pose+60,0,1);
                render_float(pose+64,0,1000);render_float(pose+68,0,1000);
                render_float(pose+72,wound,1000);render_float(pose+76,0,1);
                // Keep the bevel, armour and wound legible on a contact frame.
                let flash=as_max(0,load64(p+HURT)-9)*49;
                if sev {flash=as_max(0,load64(p+HURT)-10)*36;}
                draw_model(pass,orc,dance,kind,game_x(origin),game_y(origin),game_z(origin),sn,cs,
                    flash,action,sev,0,active_mark(p));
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
                    let bx=game_x(b);let by=game_y(b);let bz=game_z(b);
                    if vm_actor && vr_hand_mode_r>0 {
                        let g=grips+i*24;
                        bx=load64(g)*2;by=load64(g+8)*2;bz=load64(g+16)*2;
                        let bscale=470;if k==METHUSELAH {bscale=545;}
                        render_float(pose+60,bscale,1000);
                        let fx=load64(vr_hand_basis+72);let fy=load64(vr_hand_basis+80);let fz=load64(vr_hand_basis+88);
                        let ux=load64(vr_hand_basis+120);let uy=load64(vr_hand_basis+128);let uz=load64(vr_hand_basis+136);
                        if !(fx || fy || fz) {fx=0;fy=0;fz= -1000000;}
                        if !(ux || uy || uz) {ux=0;uy=1000000;uz=0;}
                        let byaw=vr_playspace_yaw;
                        if !byaw && !vr_has_head && !vr_session {byaw=load64(p+YAW);}
                        byaw=(byaw%360000+360000)%360000;
                        let sn_p=render__sin(byaw);let cs_p=render__cos(byaw);
                        render_float(pose+48,(cs_p*fx-sn_p*fz)/1000000,1000000);
                        render_float(pose+52,fy,1000000);
                        render_float(pose+56,(sn_p*fx+cs_p*fz)/1000000,1000000);
                        render_float(pose+64,(cs_p*ux-sn_p*uz)/1000000,1000000);
                        render_float(pose+68,uy,1000000);
                        render_float(pose+72,(sn_p*ux+cs_p*uz)/1000000,1000000);
                    }
                    draw_model(pass,blade,0,k,bx,by,bz,0,1000000,0,0,0,0,0);
                }
                if k==REPLAY || k==ARC || k==PULSE {handle=rifle;}
                // The detailed held prop is narrower than one shadow texel.
                if handle && !pass {
                    let g=grips+i*24;
                    let rsn=sn;let rcs=cs;
                    if vm_actor && vr_hand_mode_r>0 {
                        let fx=load64(vr_hand_basis+72);let fz=load64(vr_hand_basis+88);
                        if fx || fz {
                            let hyaw=(vr_playspace_yaw+angle_toward(fx,-fz)+360000)%360000;
                            rsn=render__sin(hyaw);rcs=render__cos(hyaw);
                        }
                    }
                    draw_model(pass,handle,0,k,load64(g)*2,load64(g+8)*2,load64(g+16)*2,rsn,rcs,
                        as_min(1000,load64(p+CAST)*83),0,0,0,0);
                }
            }
        }
        i=i+1;
    }
    draw_gore_models(pass);
}
fn draw_gore_models(pass) {
    bytes_fill(pose+1648,0,16);
    if corpses {
        let i=0;
        while i<corpse_max {
            let c=corpse_slot(i);let life=load64(c+64);
            if life>0 {
                let body=corpse_rig(i);let r=sampled_body(body);
                let kind=load64(c+32);let dance=load64(c+48);
                let age=load64(c+56);let fade=as_max(0,24-life)*23;
                let x=game_x(r);let y=game_y(r);let z=game_z(r);
                orc_body_palette(game_ragdoll_scale(body),game_ragdoll_yaw(body),r,pose+80);
                if dance>=0 && age<=5 {
                    // Start exactly on the last rendered attack. The physical
                    // joints take over as the knees give way.
                    let t=ease_ticks((age-1)*1000+pose_phase,5000);
                    blend_corpse(c,r,t);
                }
                render_float(pose+48,load64(c+40)&7,1);render_float(pose+52,0,1);
                bytes_fill(pose+56,0,24);
                draw_model(pass,orc,0,kind,x,y-fade,z,0,1000000,0,-2000,load64(c+40),0,c+CORPSE_MARK);
            }
            i=i+1;
        }
    }
    if severed {
        let i=0;
        while i<severed_max {
            let s=severed_piece(i);let life=load64(s+120);
            if life>0 {
                let kind=load64(s+56);
                if kind==TROLL || kind==ZOMBIE {
                    let packed=load64(s+64);
                    let part=packed&255;
                    let dance=as_clamp(packed>>8,0,walk_frames+attack_samples*(orc_duration(1)+orc_duration(2))-1);
                    let profile=load64(s+S_PROFILE);
                    let y=piece_coord(s,8);
                    if life<24 {y=y-(24-life)*18;}
                    let yaw=piece_angle(s,0);let sn=render__sin(yaw);let cs=render__cos(yaw);
                    let pm=piece_angle(s,8)*17453/1000000;
                    let rm=piece_angle(s,16)*17453/1000000;
                    render_float(pose+48,0,1);render_float(pose+52,part,1);
                    render_float(pose+56,profile&2047,1000);render_float(pose+60,(profile>>23)&2047,1000);
                    render_float(pose+64,pm,1000);render_float(pose+68,rm,1000);
                    render_float(pose+72,0,1);render_float(pose+76,0,1);
                    draw_model(pass,orc,dance,kind,piece_coord(s,0),y,piece_coord(s,16),sn,cs,0,0,profile,part,s+S_MARK);
                }
            }
            i=i+1;
        }
    }
}
// Sixteen local emitters. Positive energy lights the stone with fire, negative
// energy produces cold light. The shadow pass stays independent of sparks.
fn emit_color(x,y,z,strength,red,green,blue) {
    if emitters>=max_lights || dist2(x-camera_x,z-camera_z)>44000*44000 {return 0;}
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
    bytes_fill(frame+32,0,512);emitters=0;
    if has_king() {king_light();}
    fall_lights();
    let i=0;
    while i<explosion_max && emitters<max_lights {
        let f=explosion((explosion_next+explosion_max-1-i)%explosion_max);
        let age=clock_fx-load64(f+24);let radius=load64(f+32);
        if radius && age>=0 && age<32 {
            if load64(f+40)==1 {
                if age<18 {
                    let power=radius*22*(18-age)/(18*10);
                    emit_color(game_x(f),game_y(f)+650,game_z(f),power,36,90,100);
                }
            }else {
                let power=radius*26*(32-age)/(32*10);
                let flash=1000-ease_ticks(age,8);
                let cool=ease_ticks(age-7,18);
                let height=radius*(85+age*12)/1000;
                emit_color(game_x(f),game_y(f)+height,game_z(f),power,
                    100-cool/72,56+flash/30-cool/39,14+flash/25-cool/100);
            }
        }
        i=i+1;
    }
    if vault_supports && loose_count {
        i=0;
        while i<pillar_count && emitters<max_lights {
            let m=pillar(i);
            if fracture_deadline(m)>=0 {
                let c=fracture_member_site(m,0);
                emit_light(cx(c),vault_deck_y+370,cz(c),1750+clock_fx%10*70);
            }
            i=i+1;
        }
    }
    i=0;
    while i<shot_max && emitters<max_lights {
        let b=bolt(i);
        if load64(b) {
            let k=load64(b+KIND);let power= -1900;
            if k==CAST_FLAME || k==BOMB {power=3470+load64(b+FIRE_POWER)*29;}
            if k==FLAME_JET {power=1540;}
            if k==STAFF {wand_light(load64(b+8),load64(b+16),load64(b+24),2210);}
            else if k==CAST_FLAME || k==FLAME_JET {
                emit_color(load64(b+8),load64(b+16),load64(b+24),power*fire_flicker(i)/1000,100,53,13);
            }
            else if k==FROST {emit_color(load64(b+8),load64(b+16),load64(b+24),2360,23,81,100);}
            else if k==FROST_JET {emit_color(load64(b+8),load64(b+16),load64(b+24),1270,39,74,92);}
            else if k==WAND_BOLT {emit_color(load64(b+8),load64(b+16),load64(b+24),2100,48,74,100);}
            else if k==LEVITATE {emit_color(load64(b+8),load64(b+16),load64(b+24),2150,35,100,68);}
            else if k==PULSE {emit_color(load64(b+8),load64(b+16),load64(b+24),2350,100,24,28);}
            else if k==ARC {emit_color(load64(b+8),load64(b+16),load64(b+24),2100,32,96,100);}
            else if k==REPLAY {emit_color(load64(b+8),load64(b+16),load64(b+24),2100,52,74,100);}
            else if k!=BOW && k!=CROSSBOW {emit_light(load64(b+8),load64(b+16),load64(b+24),power);}
        }
        i=i+1;
    }
    i=0;
    while i<32 && emitters<max_lights {
        let s=spark((next_spark+31-i)%32);
        let life=spark_life(s);
        if life>3 && !(load64(s+32)&0x06000000) {
            let power=life*263;
            if (load64(s+32)&255)>180 {power= -power;}
            if load64(s+32)==bolt_color(STAFF) {wand_light(load64(s+8),load64(s+16),load64(s+24),power);}
            else {emit_light(load64(s+8),load64(s+16),load64(s+24),power);}
        }
        i=i+1;
    }
    i=0;
    while i<max_fighters && emitters<max_lights {
        let p=actor(i);
        if living(p) && !load64(p+HIDDEN) {
            if ice_physics && chill(p) {
                emit_color(game_x(p),game_y(p)+load64(p+32)/2,game_z(p),780+chill(p)/2,36,68,85);
            }else if frozen(p) {
                emit_color(game_x(p),game_y(p)+load64(p+32)/2,game_z(p),2310,18,72,100);
            }else if load64(p+LEVITATING)>0 {
                emit_color(game_x(p),game_y(p)+600,game_z(p),1650,35,100,68);
            }else if tumbling(p) {
                let v=game_ragdoll_chest(sampled_rag(p));
                wand_light(game_x(v),game_y(v)+212,game_z(v),620+42*tumbling(p));
            }else if guarding(p) || parrying(p) {
                emit_light(game_x(p)+load64(p+AIM_X)/1200,eye(p)-280,game_z(p)+load64(p+AIM_Z)/1200,-2140);
            }else if actor_fire_ticks(i) {
                let grip=grips+i*24;
                let power=(1500+actor_fire_ticks(i)*29)*fire_flicker(i)/1000;
                emit_color(game_x(grip)*2,game_y(grip)*2+720,game_z(grip)*2,power,100,54,14);
            }else if species(p)==TROLL && actor_windup(i) {
                let style=actor_heavy(i);let charge=actor_windup(i)*1000/orc_impact_tick(style);
                if charge<1000 {emit_light(orc_center_x(p,style),game_y(p)+350,orc_center_z(p,style),600+charge);}
            }else if load64(p+CHANNEL)==FLIGHT {
                emit_light(game_x(p),game_y(p)-310,game_z(p),-2010);
            }
            let time=load64(p+SEA_TIME);
            if time {
                let d=as_min(7700,(96-time)*323)*3/4;
                let a=0;
                while a<360000 && emitters<max_lights {
                    let reach=as_min(d+1750,as_min(time*215,5400));
                    emit_color(load64(p+SEA_X)+d*render__cos(a)/1000000,load64(p+SEA_Y)+740,
                        load64(p+SEA_Z)+d*render__sin(a)/1000000,reach*fire_flicker(a)/1000,100,48,9);
                    a=a+90000;
                }
            }
        }
        i=i+1;
    }
    i=0;
    while i<piece_count && emitters<max_lights {
        let c=piece(i);
        if load8(c+4) {
            let flicker=fire_flicker(index_of(c));
            let reach=as_min(2850,1300+load8(c+4)*134);
            emit_color(cx(c),cy(c)+flicker+165,cz(c),reach*flicker/1000,100,49,10);
        }
        i=i+1;
    }
    if rules==ESCAPE {emit_light(rune_x(mission),1290,rune_z(mission),-3650);}
    if arena_id==MINISTRY {
        if emitters<max_lights && dist2(camera_x,camera_z)<44000*44000 {emit_color(0,3200,0,7200,100,78,36);}
        if emitters<max_lights && dist2(camera_x,camera_z)<44000*44000 {emit_color(0,5600,0,9800,100,74,28);}
        if emitters<max_lights && dist2(camera_x+33000,camera_z)<44000*44000 {emit_color(-33000,5200,0,9200,100,32,26);}
        if emitters<max_lights && dist2(camera_x-33000,camera_z)<44000*44000 {emit_color(33000,5200,0,9400,28,82,100);}
        if emitters<max_lights && dist2(camera_x+27000,camera_z+27000)<44000*44000 {emit_color(-27000,5500,-27000,8400,14,100,56);}
        if emitters<max_lights && dist2(camera_x+27000,camera_z-27000)<44000*44000 {emit_color(-27000,5500,27000,8400,100,62,22);}
        if emitters<max_lights && dist2(camera_x-27000,camera_z+27000)<44000*44000 {emit_color(27000,5500,-27000,8400,100,78,38);}
        if emitters<max_lights && dist2(camera_x-27000,camera_z-27000)<44000*44000 {emit_color(27000,5500,27000,8400,24,100,82);}
        if emitters<max_lights && dist2(camera_x,camera_z+40000)<44000*44000 {emit_color(0,6200,-40000,8600,16,96,68);}
        if emitters<max_lights && dist2(camera_x,camera_z-40000)<44000*44000 {emit_color(0,6200,40000,8600,100,68,26);}
        let side= -1;
        while side<=1 && emitters<max_lights {
            let fz= -12000;
            while fz<=12000 && emitters<max_lights {
                if dist2(side*46800-camera_x,fz-camera_z)<28000*28000 {
                    let flick=render__sin((clock_fx*9000+fz*7)%360000)/4000;
                    emit_color(side*46800,2100,fz,6800+flick,16,100,56);
                }
                fz=fz+8000;
            }
            let ez= -25000;
            while ez<=25000 && emitters<max_lights {
                if dist2(side*36800-camera_x,ez-camera_z)<28000*28000 {
                    let flick=render__sin((clock_fx*9000+ez*5)%360000)/4000;
                    emit_color(side*36800,2100,ez,6800+flick,16,100,56);
                }
                ez=ez+50000;
            }
            let nz= -40500;
            while nz<=40500 && emitters<max_lights {
                if dist2(side*22800-camera_x,nz-camera_z)<28000*28000 {
                    let flick=render__sin((clock_fx*9000+nz*3)%360000)/4000;
                    emit_color(side*22800,2100,nz,6800+flick,16,100,56);
                }
                nz=nz+81000;
            }
            side=side+2;
        }
    }
    if arena_id==VAULT {
        let side= -1;
        let upper=0;let centre=4210;
        if vault_upstairs {
            upper=as_clamp((camera_y-3000)/3,0,1000);
            if camera_y>=vault_height && !vault_upper_view() {upper=0;}
            centre=blend_thousand(3250,7500,upper);
        }
        while side<=1 && emitters<max_lights {
            // Each pier has two sconces. Blend across its depth as
            // the camera crosses an arch, sharing one light per pair.
            let z=side*5000;let offset=as_clamp(camera_z-z,-1220,1220);
            let x= -2000;
            while x<=2000 && emitters<max_lights {
                let row=2;if upper>=500 {row=6;}
                let flick=render__sin((clock_fx*9000+x*3+side*5000)%360000)/5500;
                if load8(site(x/1000,row,side*5))==ROCK {
                    let h=blend_thousand(2600,6550,upper);
                    if side<0 {emit_color(x,h,z+offset,4240+upper+flick,100-76*upper/1000,47+25*upper/1000,12+88*upper/1000);}
                    else {emit_color(x,h,z+offset,4240+upper+flick,100,47,12);}
                }
                x=x+4000;
            }
            side=side+2;
        }
        if emitters<max_lights {emit_color(0,centre,0,7820,12,46,87);}
        if emitters<max_lights {emit_color(0,2900,-15700,7420,8,55,96);}
        if emitters<max_lights {emit_color(0,3200,15200,7200,100,52,16);}
        if emitters<max_lights && vault_upstairs {emit_color(0,7600,-14500,6800,16,62,100);}
        if vault_upstairs && emitters<max_lights {
            side= -1;
            while side<=1 && emitters<max_lights {
                let z=side*5000;let offset=as_clamp(camera_z-z,-1220,1220);
                let x= -2000;
                while x<=2000 && emitters<max_lights {
                    let other_row=6;let h=6550;
                    if upper>=500 {other_row=2;h=2600;}
                    let flick=render__sin((clock_fx*9000+x*5+side*7000)%360000)/5500;
                    if load8(site(x/1000,other_row,side*5))==ROCK {
                        if side<0 && other_row==6 {emit_color(x,h,z+offset,4240+flick,24,72,100);}
                        else {emit_color(x,h,z+offset,4240+flick,100,47,12);}
                    }
                    x=x+4000;
                }
                side=side+2;
            }
        }
    }
    if rules==DUNGEON && emitters<max_lights {
        let gz=dungeon_gate_z;
        if dist2(camera_x,gz-camera_z)<=44000*44000 {
            let power=2900;if dungeon_cleared {power= -3800;}
            emit_light(0,1650,gz,power);
        }
        let tr=100;let tg=48;let tb=12;
        if dungeon_biome==1 {tr=24;tg=82;tb=100;}
        else if dungeon_biome>=2 {tr=100;tg=28;tb=6;}
        let d=dungeon_bound+120;let side= -1;
        let ref_x=game_x(observed);let ref_z=game_z(observed);
        if replay_playing && replay_cam!=REPLAY_CAM_PLAYER {ref_x=camera_x;ref_z=camera_z;}
        while side<=1 && emitters<max_lights {
            let k= -18000;
            while k<=18000 && emitters<max_lights {
                let flick=render__sin((clock_fx*9000+k*7+side*11000)%360000)/5500;
                if dist2(k-ref_x,side*d-ref_z)<28000*28000 {
                    emit_color(k,3850,side*d,4800+flick,tr,tg,tb);
                }
                if emitters<max_lights && dist2(side*d-ref_x,k-ref_z)<28000*28000 {
                    emit_color(side*d,3850,k,4800+flick,tr,tg,tb);
                }
                k=k+9000;
            }
            side=side+2;
        }
    }
    if arena_id==COURTYARD && rules!=DUNGEON && emitters<max_lights {
        let lamps=0;i=0;
        while i<piece_count && emitters<max_lights && lamps<6 {
            let c=piece(i);
            if cy(c)==4000 && load8(c)==ROCK && dist2(cx(c)-camera_x,cz(c)-camera_z)<26000*26000 {
                let gx=cx(c)/1000;let gz=cz(c)/1000;
                if load8(site(gx,3,gz))==WOOD && !load8(site(gx,5,gz)) {
                    emit_color(cx(c),5300,cz(c),6200,100,62,22);
                    lamps=lamps+1;
                }
            }
            i=i+1;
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
                (!load64(item+176) || (render_block(material,pass,"sw_block10",10,item+112,64) &&
                render_mesh_draw(mesh,material,pass,load64(item+104),load64(item+176)))),"Drawing wizard outfit");
        }
        i=i+1;
    }
}
fn draw_world() {
    camera_update();
    draw_view();
}
fn draw_shadows(casters) {
    frost_frame();
    smoke_solve();
    let material=load64(renderer+8);let mesh=load64(renderer+16);let shadow=load64(renderer+24);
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
        (rules==DUNGEON || indoor_arena() || render_mesh_draw(skyline_mesh,material,2,0,game_count(skyline))),"Arena shadows");
    draw_costumes(material,2);draw_actors(2);
    return fixed;
}
fn draw_eye_color(target,fixed,casters) {
    let material=load64(renderer+8);let mesh=load64(renderer+16);let shadow=load64(renderer+24);
    require(render_begin(device,hdr,width,height) &&
        render_block(material,0,"sw_block0",0,view,64) &&
        render_block(material,0,"sw_block1",1,light,64) &&
        render_block(material,0,"sw_block4",4,frame,frame_bytes) &&
        render_texture(material,0,"sw_r4002",2,0x0de1,render_target_texture(shadow)) &&
        render_texture(material,0,"sw_r4006",6,0x0de1,slate_map) &&
        render_texture(material,0,"sw_r4008",8,0x0de1,oak_map) &&
        render_texture(material,0,"sw_r4012",12,0x0de1,horizon_map) &&
        render_texture(material,0,"sw_r4014",14,0x0de1,frost_map()) &&
        render_block(material,0,"sw_block10",10,identity,64) &&
        render_block(material,0,"sw_block11",11,frame,16) &&
        render_mesh_draw(arena_mesh,material,0,0,fixed) &&
        render_mesh_draw(mesh,material,0,0,trail_start-fixed) &&
        (rules==DUNGEON || indoor_arena() || render_mesh_draw(skyline_mesh,material,0,0,game_count(skyline))),"Drawing the arena");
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
        write_alpha(0);
        if fire_start>trail_start {
            require(render_block(ribbons,1,"sw_block0",0,view,64) &&
                render_mesh_draw(mesh,ribbons,1,trail_start-fixed,fire_start-trail_start),"Sword trails");
        }
        if fire_start<game_count(scene) {
            require(fire_depth() && smoke_bind() && render_block(flames,1,"sw_block0",0,view,64) &&
                render_block(flames,1,"sw_block1",1,frame,16) &&
                render_texture(flames,1,"sw_r4006",6,0x0de1,flow_map) &&
                render_mesh_draw(mesh,flames,1,fire_start-fixed,game_count(scene)-fire_start),"Fire volumes");
        }
        write_alpha(1);
    }
    finish_world_to(target);
}
fn draw_view() {
    finish_size();
    let casters=effects();scene_lights();
    let fixed=draw_shadows(casters);
    draw_eye_color(0,fixed,casters);
}
fn vr_hand_mode(h) {
    if h==0 {return vr_hand_mode_l;}
    return vr_hand_mode_r;
}
fn vr_set_hand_mode(h,m) {
    if h==0 {vr_hand_mode_l=m;}
    else {vr_hand_mode_r=m;}
}
fn vr_alloc_hands() {
    if !vr_hand_joints {
        vr_hand_pos=alloc(48);vr_hand_basis=alloc(144);
        vr_hand_joints=alloc(2*VR_HAND_JOINTS*32);vr_hand_gest=alloc(64);
        vr_hand_in=alloc(48);
        vr_sword_from=alloc(96);vr_sword_to=alloc(96);vr_sword_sample=alloc(96);
    }
    bytes_fill(vr_hand_pos,0,48);bytes_fill(vr_hand_basis,0,144);
    bytes_fill(vr_hand_joints,0,2*VR_HAND_JOINTS*32);bytes_fill(vr_hand_gest,0,64);
    bytes_fill(vr_hand_in,0,48);
}
fn vr_bow_reset() {
    vr_bow_active=0;vr_crank_angle=0;vr_wind_progress=0;vr_wind_last_charge=0;
    vr_wind_prev_x=0;vr_wind_prev_y=0;vr_wind_prev_z=0;vr_wind_has_prev=0;
    vr_bow_pull_mm=0;vr_bow_front_hand=1;
    vr_bow_aim_set=0;vr_bow_aim_x=0;vr_bow_aim_y=0;vr_bow_aim_z=0;vr_bow_hold_aim=0;
    if humans==1 && tracking && fighters {stop_tracking(self());}
    vr_sword_mode=0;vr_sword_has_prev=0;
}
fn vr_clear_hands() {
    vr_hand_mode_l=0;vr_hand_mode_r=0;vr_prev_gest=0;vr_prev_stick_r=0;vr_bow_reset();
}
fn holster_reset() {
    if !holster_slots {holster_slots=alloc(24);}
    bytes_fill(holster_slots,0,24);
    holster_hover= -1;holster_hover_hand= -1;
    holster_prev_grab_l=0;holster_prev_grab_r=0;
    holster_toast=0;holster_toast_msg=0;
}
fn holster_default(p,zone) {
    if zone==HOLSTER_BACK {
        if load64(bag(p,1)) {return 1;}
        return 0;
    }
    if zone==HOLSTER_LEFT {
        let n=1;
        while n<=max_slots {
            let k=load64(bag(p,n));
            if sword(k) || k==SPEAR {return n;}
            n=n+1;
        }
        n=1;
        while n<=max_slots {
            let k=load64(bag(p,n));
            if k==BOW || k==CROSSBOW {return n;}
            n=n+1;
        }
        n=2;
        while n<=max_slots {
            if load64(bag(p,n))==STAFF {return n;}
            n=n+1;
        }
        return 0;
    }
    let left=holster_default(p,HOLSTER_LEFT);
    let n=1;
    while n<=max_slots {
        let k=load64(bag(p,n));
        if k==PULSE || k==REPLAY || k==ARC {return n;}
        n=n+1;
    }
    n=1;
    while n<=max_slots {
        if load64(bag(p,n))==BOMB {return n;}
        n=n+1;
    }
    n=1;
    while n<=max_slots {
        if load64(bag(p,n))==CROSSBOW && n!=left {return n;}
        n=n+1;
    }
    n=2;
    while n<=max_slots {
        if load64(bag(p,n))==STAFF && n!=left {return n;}
        n=n+1;
    }
    return 0;
}
fn holster_slot(p,zone) {
    if !p || zone<0 || zone>2 {return 0;}
    if p==self() && holster_slots {
        let v=load64(holster_slots+zone*8);
        if v== -1 {return 0;}
        if v>=1 && v<=max_slots {
            if load64(bag(p,v)) {return v;}
            store64(holster_slots+zone*8,-1);return 0;
        }
    }
    let d=holster_default(p,zone);
    if p==self() && holster_slots && d {
        if load64(holster_slots)==d || load64(holster_slots+8)==d || load64(holster_slots+16)==d {return 0;}
    }
    if d && load64(bag(p,d)) {return d;}
    return 0;
}
fn holster_kind(p,zone) {
    let s=holster_slot(p,zone);
    if !s || s==load64(p+ACTIVE) {return 0;}
    return load64(bag(p,s));
}
fn holster_materialize(p) {
    if !holster_slots {holster_slots=gui__zero(alloc(24),24);}
    let z=0;
    while z<3 {
        if !load64(holster_slots+z*8) {
            let d=holster_slot(p,z);
            if !d {d= -1;}
            store64(holster_slots+z*8,d);
        }
        z=z+1;
    }
}
fn holster_zone_of_slot(p,slot) {
    let z=0;
    while z<3 {
        if holster_slot(p,z)==slot {return z;}
        z=z+1;
    }
    return -1;
}
fn holster_other_slot(p,exclude_slot) {
    let z=0;
    while z<3 {
        let s=holster_slot(p,z);
        if s && s!=exclude_slot {return s;}
        z=z+1;
    }
    let n=1;
    while n<=max_slots {
        if n!=exclude_slot && load64(bag(p,n)) {return n;}
        n=n+1;
    }
    return exclude_slot;
}
fn holster_stow_msg(zone) {
    if zone==HOLSTER_BACK {return "Stowed on back";}
    if zone==HOLSTER_LEFT {return "Stowed on left hip";}
    return "Stowed on right hip";
}
fn holster_draw_msg(zone) {
    if zone==HOLSTER_BACK {return "Drew from back";}
    if zone==HOLSTER_LEFT {return "Drew from left hip";}
    return "Drew from right hip";
}
fn holster_stow(p,zone) {
    if !p || zone<0 || zone>2 {return 0;}
    let cur=load64(p+ACTIVE);
    if cur<1 || cur>max_slots || !load64(bag(p,cur)) {return 0;}
    holster_materialize(p);
    let old_z=holster_zone_of_slot(p,cur);
    let prev=load64(holster_slots+zone*8);
    if old_z>=0 && old_z!=zone {store64(holster_slots+old_z*8,prev);}
    store64(holster_slots+zone*8,cur);
    let next=holster_other_slot(p,cur);
    if next && next!=cur {choice=next;}
    sounds=sounds|512;holster_toast=75;holster_toast_msg=holster_stow_msg(zone);
    return 1;
}
fn holster_draw(p,zone) {
    if !p || zone<0 || zone>2 {return 0;}
    let s=holster_slot(p,zone);let cur=load64(p+ACTIVE);
    if !s || !load64(bag(p,s)) || s==cur {return holster_stow(p,zone);}
    if holster_zone_of_slot(p,cur)<0 {
        let ez=0;
        while ez<3 {
            if !holster_slot(p,ez) {
                holster_materialize(p);
                store64(holster_slots+ez*8,cur);
                ez=3;
            }
            ez=ez+1;
        }
    }
    choice=s;sounds=sounds|512;holster_toast=75;holster_toast_msg=holster_draw_msg(zone);
    return 1;
}
fn vr_holster_zone(hx,hy,hz) {
    if (hz> -150 && hy> -80 && game_abs(hx)>80) || (hz>40 && hy> -220) {return HOLSTER_BACK;}
    if hx< -165 && hy< -260 && hy> -820 && hz> -380 && hz<180 {return HOLSTER_LEFT;}
    if hx>165 && hy< -260 && hy> -820 && hz> -380 && hz<180 {return HOLSTER_RIGHT;}
    return -1;
}
fn vr_holster_poll(p,grab_l,grab_r) {
    if !p {p=self();}
    if !p || !living(p) || stunned(p) || tumbling(p) {
        holster_hover= -1;holster_hover_hand= -1;
        holster_prev_grab_l=grab_l;holster_prev_grab_r=grab_r;
        return 0;
    }
    let zl= -1;let zr= -1;
    if vr_hand_mode_l>0 {zl=vr_holster_zone(load64(vr_hand_pos),load64(vr_hand_pos+8),load64(vr_hand_pos+16));}
    if vr_hand_mode_r>0 {zr=vr_holster_zone(load64(vr_hand_pos+24),load64(vr_hand_pos+32),load64(vr_hand_pos+40));}
    holster_hover= -1;holster_hover_hand= -1;
    if zr>=0 {holster_hover=zr;holster_hover_hand=1;}
    else if zl>=0 {holster_hover=zl;holster_hover_hand=0;}
    if zl>=0 {
        if grab_l && !holster_prev_grab_l {
            let s=holster_slot(p,zl);
            if s && s!=load64(p+ACTIVE) {holster_draw(p,zl);}
            else {holster_stow(p,zl);}
        }else if !grab_l && holster_prev_grab_l {
            if holster_slot(p,zl)!=load64(p+ACTIVE) {holster_stow(p,zl);}
        }
    }
    if zr>=0 {
        if grab_r && !holster_prev_grab_r {
            let s=holster_slot(p,zr);
            if s && s!=load64(p+ACTIVE) {holster_draw(p,zr);}
            else {holster_stow(p,zr);}
        }else if !grab_r && holster_prev_grab_r {
            if holster_slot(p,zr)!=load64(p+ACTIVE) {holster_stow(p,zr);}
        }
    }
    holster_prev_grab_l=grab_l;holster_prev_grab_r=grab_r;
    let sup=0;
    if zl>=0 {sup=sup|1;}
    if zr>=0 {sup=sup|2;}
    return sup;
}
fn vr_can_pull(p) {
    if !p {p=self();}
    if !p || !living(p) || stunned(p) || tumbling(p) {return 0;}
    return load64(p+PULL_ITEM) || aimed_pickup(p,8500) || closest_pickup(p);
}
fn vr_hand_gesture_bits() {
    let bits=0;
    if vr_hand_mode_l==2 {
        let fl=load64(vr_hand_gest);
        if fl&VR_GESTURE_PINCH_INDEX {bits=bits|ALT;}
        if fl&VR_GESTURE_GRAB {bits=bits|BLOCK;}
        if fl&VR_GESTURE_PINCH_MIDDLE {bits=bits|JUMP;}
        if fl&VR_GESTURE_PINCH_RING {bits=bits|DASH;}
        if observed && ability(observed)==STAFF && (fl&VR_GESTURE_PINCH_LITTLE) {bits=bits|THIRD;}
    }
    if vr_hand_mode_r==2 {
        let fr=load64(vr_hand_gest+32);
        if fr&VR_GESTURE_PINCH_INDEX {bits=bits|FIRE;}
        if (fr&VR_GESTURE_PINCH_MIDDLE) && !(vr_prev_gest&VR_GESTURE_PINCH_MIDDLE) {choice=11;}
        if fr&VR_GESTURE_PINCH_RING {bits=bits|ELIXIR;}
        if observed && ability(observed)==STAFF && (fr&VR_GESTURE_PINCH_LITTLE) &&
           !(vr_prev_gest&VR_GESTURE_PINCH_LITTLE) {choice=13;}
        if (fr&VR_GESTURE_GRAB) && !(fr&VR_GESTURE_PINCH_INDEX) {
            if vr_can_pull(observed) {bits=bits|PICK;}
            else {bits=bits|SPRINT;}
        }
        vr_prev_gest=fr;
    }else {
        vr_prev_gest=0;
    }
    return bits;
}
fn vr_bow_poll(p,next_vr,trig_l,grab_l,trig_r,grab_r) {
    if !p {p=self();}
    if !p || !living(p) || stunned(p) || tumbling(p) || !vr_hand_mode_l || !vr_hand_mode_r {
        vr_bow_active=0;vr_wind_has_prev=0;vr_bow_pull_mm=0;vr_bow_aim_set=0;vr_bow_hold_aim=0;
        vr_wind_progress=0;vr_wind_last_charge=0;
        return next_vr;
    }
    let k=ability(p);
    if k!=CROSSBOW && k!=BOW {
        vr_bow_active=0;vr_wind_has_prev=0;vr_bow_pull_mm=0;vr_bow_aim_set=0;vr_bow_hold_aim=0;
        vr_wind_progress=0;vr_wind_last_charge=0;
        return next_vr;
    }
    let lx=load64(vr_hand_pos);let ly=load64(vr_hand_pos+8);let lz=load64(vr_hand_pos+16);
    let rx=load64(vr_hand_pos+24);let ry=load64(vr_hand_pos+32);let rz=load64(vr_hand_pos+40);
    let dx=lx-rx;let dy=ly-ry;let dz=lz-rz;
    let dist=render_root(dx*dx+dy*dy+dz*dz);
    vr_bow_aim_set=0;
    if k==CROSSBOW {
        next_vr=next_vr&(ALT^ -1);vr_bow_pull_mm=0;vr_bow_hold_aim=0;
        let s=hand(p);let ammo=load64(s+AMMO);let charge=load64(p+CHARGE);
        if charge<vr_wind_last_charge {vr_wind_progress=charge*1000/60;}
        if vr_wind_progress<charge*1000/60 {vr_wind_progress=charge*1000/60;}
        vr_wind_last_charge=charge;
        let left_hold=grab_l || trig_l;
        if left_hold && dist<=460 && charge<60 && ammo>0 {
            next_vr=next_vr&(BLOCK^ -1);vr_bow_active=1;
            if vr_wind_has_prev {
                let mdx=dx-vr_wind_prev_x;let mdy=dy-vr_wind_prev_y;let mdz=dz-vr_wind_prev_z;
                let motion=render_root(mdx*mdx+mdy*mdy+mdz*mdz);
                if motion>=4 {
                    let step=as_min(motion,48);
                    vr_crank_angle=(vr_crank_angle+step*750)%360000;
                    let cap=as_min(1000,(charge+2)*1000/60+18);
                    vr_wind_progress=as_min(cap,vr_wind_progress+step*2);
                }
            }
            vr_wind_prev_x=dx;vr_wind_prev_y=dy;vr_wind_prev_z=dz;vr_wind_has_prev=1;
            if charge*1000/60<vr_wind_progress {next_vr=next_vr|ALT;}
        }else if left_hold && dist<=460 && !ammo {
            next_vr=next_vr&(BLOCK^ -1);vr_bow_active=1;
            if vr_wind_has_prev && (dz-vr_wind_prev_z)>25 {next_vr=next_vr|RELOAD;}
            vr_wind_prev_x=dx;vr_wind_prev_y=dy;vr_wind_prev_z=dz;vr_wind_has_prev=1;
        }else if left_hold && dist>=140 && dist<=680 && lz<rz-70 {
            next_vr=next_vr&(BLOCK^ -1);vr_bow_active=0;vr_wind_has_prev=0;
            vr_bow_aim_set=1;vr_bow_aim_x=dx;vr_bow_aim_y=dy;vr_bow_aim_z=dz;
        }else {
            vr_bow_active=0;vr_wind_has_prev=0;
        }
        return next_vr;
    }
    next_vr=next_vr&(FIRE^ -1);vr_wind_progress=0;vr_wind_last_charge=0;vr_wind_has_prev=0;
    if !vr_bow_active {
        if lz<rz-60 {vr_bow_front_hand=0;}else {vr_bow_front_hand=1;}
    }
    let fx=rx;let fy=ry;let fz=rz;let bx=lx;let by=ly;let bz=lz;
    let rear_hold=grab_l || trig_l;
    if !vr_bow_front_hand {
        fx=lx;fy=ly;fz=lz;bx=rx;by=ry;bz=rz;rear_hold=grab_r || trig_r;
    }
    let ax=fx-bx;let ay=fy-by;let az=fz-bz;
    let sep=render_root(ax*ax+ay*ay+az*az);
    if !vr_bow_active && rear_hold && sep<=360 {vr_bow_active=1;}
    if vr_bow_active {
        if rear_hold && sep<=850 {
            if !vr_bow_front_hand {next_vr=next_vr&((SPRINT|PICK)^ -1);}
            else {next_vr=next_vr&(BLOCK^ -1);}
            vr_bow_pull_mm=as_clamp(sep-150,0,420);
            if vr_bow_pull_mm>=40 {
                next_vr=next_vr|FIRE;
                vr_bow_aim_set=1;vr_bow_aim_x=ax;vr_bow_aim_y=ay;vr_bow_aim_z=az;
                vr_bow_hold_aim=4;
            }
        }else {
            vr_bow_active=0;vr_bow_pull_mm=0;
        }
    }
    if !vr_bow_aim_set && vr_bow_hold_aim>0 {
        if vr_bow_aim_x || vr_bow_aim_y || vr_bow_aim_z {vr_bow_aim_set=1;}
        vr_bow_hold_aim=vr_bow_hold_aim-1;
    }
    return next_vr;
}
fn vr_sword_poll(p,next_vr) {
    return vr_sword_pose(p,next_vr,vr_hand_pos+24,vr_hand_basis+72);
}
fn vr_wrist_yaw(p) {
    let yaw=vr_playspace_yaw;
    if !yaw && !vr_has_head && !vr_session {yaw=load64(p+YAW);}
    return (yaw%360000+360000)%360000;
}
fn vr_sword_pose(p,next_vr,rp,rb) {
    if !p {p=self();}
    return next_vr|track_sword(p,rp,rb,vr_hand_mode_r,vr_wrist_yaw(p));
}
// OpenXR presents at the headset rate. Sample the interval between two
// tracked poses at each 60 Hz simulation boundary. Fast displays therefore
// do not dilute a swing, and a catch-up frame cannot repeat a single jump.
fn vr_blade_frame(count,phase) {
    let p=self();let k=ability(p);
    if !vr_hand_mode_r || !living(p) || stunned(p) || tumbling(p) || !(sword(k) || k==SPEAR || k==STAFF) ||
       !valid_hand_pose(vr_hand_pos+24,vr_hand_basis+72) {
        if humans==1 {stop_tracking(p);}
        vr_sword_mode=0;vr_sword_has_prev=0;return 0;
    }
    let span=count*1000000+phase-vr_sword_phase;
    vr_sword_phase=phase;
    // Two polls can share a timestamp. Leave a live stroke and its last
    // timed sample intact until the clock advances.
    if !span && vr_sword_mode==vr_hand_mode_r && vr_sword_has_prev &&
       vr_sword_owner==actor_address(seat(p)) && vr_sword_kind==k {return 0;}
    bytes_copy(vr_sword_from,vr_sword_to,96);
    bytes_copy(vr_sword_to,vr_hand_pos+24,24);bytes_copy(vr_sword_to+24,vr_hand_basis+72,72);
    if vr_sword_mode!=vr_hand_mode_r || vr_sword_owner!=actor_address(seat(p)) || vr_sword_kind!=k ||
       !vr_sword_has_prev || span<=0 || count>=8 {
        // Never bridge a tracking loss, weapon change or clock reset.
        vr_sword_mode=vr_hand_mode_r;vr_sword_has_prev=1;
        vr_sword_owner=actor_address(seat(p));vr_sword_kind=k;
        bytes_copy(vr_sword_from,vr_sword_to,96);vr_sword_reset=1;
        if humans==1 {
            stop_tracking(p);
            let v=vr_sample_wrist(0,1);
            if v {vr_sword_pose(p,0,v,v+24);}
        }
        return 0;
    }
    return span;
}
fn vr_sample_wrist(span,remaining) {
    let t=1000000;
    if span {t=t-((remaining-1)*1000000+vr_sword_phase)*1000000/span;}
    let v=vr_sword_sample;let i=0;
    while i<96 {
        let start=load64(vr_sword_from+i);
        store64(v+i,start+(load64(vr_sword_to+i)-start)*t/1000000);
        i=i+8;
    }
    // Preserve blade length and roll through the interpolation.
    let axis=v+24;let side=v+48;let edge=v+72;
    if !fixed3_normalize(axis) {return 0;}
    fixed3_cross(side,axis,edge);
    if !fixed3_normalize(side) {return 0;}
    fixed3_cross(edge,side,axis);return v;
}
fn vr_blade_step(span,remaining) {
    let p=self();let v=vr_sample_wrist(span,remaining);let keys=0;
    if v {keys=vr_sword_pose(p,0,v,v+24);}else {stop_tracking(p);}
    sample_command();
    let c=command(local_id);
    store64(c,load64(c)|keys);store64(c+8,load64(c+8)|(keys&(load64(p+HELD)^ -1)));
    step_pair();
}
// Network input may be queued ahead of the confirmed match. Preserve the
// samples without running attacks or changing fighter state on the client.
fn vr_room_blade(count,phase) {
    if hand_sent<hand_ready {vr_sword_has_prev=0;}
    hand_ready=0;hand_sent=0;
    count=as_clamp(count,0,8);
    let span=vr_blade_frame(count,phase);
    if !vr_sword_mode {return 0;}
    while hand_ready<count {
        let out=hand_outbox+hand_ready*hand_bytes;
        let v=vr_sample_wrist(span,count-hand_ready);
        store64(out,0);
        if v && encode_hand(out,v,v+24,vr_sword_mode,vr_wrist_yaw(self()),vr_sword_reset) {
            vr_sword_reset=0;
        }else {vr_sword_reset=1;}
        hand_ready=hand_ready+1;
    }
}
