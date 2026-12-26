import "../game/app.flex";
import "strike-fixture.flex";

// Each fixture has one or more packed mesh draws. Exercise resting, swinging
// and cut characters, including dynamically sliced limbs and bracer nicks.
global word_out=0;
global guide_event=0;
fn emit_data(data,size) {
    while size {
        let n=syscall(1,1,data,size,0,0,0);
        require(n>0,"Writing WebGPU fixture");
        data=data+n;size=size-n;
    }
}
fn emit_word(value) {
    store64(word_out,value);
    emit_data(word_out,8);
}
// Supply the coarse CPU inputs and compare *both* GPU results with Dawn.
// The volume itself is rebuilt by the WGSL shader, never copied into it.
fn emit_plume() {
    emit_word(smoke_visible);
    if !smoke_visible {return 0;}
    let a=smoke_atlas;let w=air_fine_width(a);let h=air_fine_height(a);
    emit_data(plume_gpu+40,48);
    emit_data(a+64,air_atlas_width(a)*air_atlas_height(a)*4);
    let out=alloc(w*h*3);let i=24;
    while i<=32 {
        require(render_field_begin(load64(plume_gpu+i),w,h) &&
            render_read_rgb8(device,0,0,w,h,out,w*h*3),"Reading refined atmosphere");
        emit_data(out,w*h*3);i=i+8;
    }
}
fn send_pointer(kind,dx,dy) {
    store64(guide_event,kind);store64(guide_event+16,25);
    store64(guide_event+40,dx);store64(guide_event+48,dy);
    store64(guide_event+56,1);handle_event(guide_event);
}
fn emit_draw(shadow,source,start,count,verts) {
    if count<=0 {return 0;}
    emit_word((source<<1)|shadow);
    emit_word(start);
    emit_word(count);
    emit_data(pose,pose_bytes);
    if !source {emit_data(verts,count*36);}
}
fn emit_cut_model(shadow,sev,only) {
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
    if !only {emit_draw(shadow,1,0,orc_region(1),0);}
    part=1;
    while part<=3 {
        if !only || only==part {
            if only || (sev&(1<<(part-1))) {
                let profile=sev;if !only {profile=cut_profile(sev,part);}
                let slot=sliced_part(part,profile,only!=0);
                store64(slot,0);
                slot=sliced_part(part,profile,only!=0);
                emit_draw(shadow,0,0,load64(slot+16),slice_buffer);
            }else {
                let start=orc_region(part);
                emit_draw(shadow,1,start,orc_region(part+1)-start,0);
            }
        }
        part=part+1;
    }
}
fn emit_model(shadow,handle,index,kind,x,y,z,sn,cs,flash,action,sev,only,mark) {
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
    if sev || only {return emit_cut_model(shadow,sev,only);}
    let source=1;
    if handle==blade {source=2;}
    else if handle==rifle {source=3;}
    emit_draw(shadow,source,0,count,0);
}
fn emit_actors() {
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        let vm_actor=(first_person || vr_mode) && p==observed && hide_body && !tumbling(p);
        if living(p) && !load64(p+HIDDEN) && (!(p==observed && hide_body) || vm_actor) {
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
                let flash=as_max(0,load64(p+HURT)-9)*49;
                if sev {flash=as_max(0,load64(p+HURT)-10)*36;}
                emit_model(1,orc,dance,kind,game_x(origin),game_y(origin),game_z(origin),sn,cs,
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
                    emit_model(!vm_actor,blade,0,k,bx,by,bz,0,1000000,0,0,0,0,0);
                }
                if k==REPLAY || k==ARC || k==PULSE {handle=rifle;}
                if handle {
                    let g=grips+i*24;
                    let rsn=sn;let rcs=cs;
                    if vm_actor && vr_hand_mode_r>0 {
                        let fx=load64(vr_hand_basis+72);let fz=load64(vr_hand_basis+88);
                        if fx || fz {
                            let hyaw=(vr_playspace_yaw+angle_toward(fx,-fz)+360000)%360000;
                            rsn=render__sin(hyaw);rcs=render__cos(hyaw);
                        }
                    }
                    emit_model(0,handle,0,k,load64(g)*2,load64(g+8)*2,load64(g+16)*2,rsn,rcs,
                        as_min(1000,load64(p+CAST)*83),0,0,0,0);
                }
            }
        }
        i=i+1;
    }
    bytes_fill(pose+1648,0,16);
    if corpses {
        i=0;
        while i<corpse_max {
            let c=corpse_slot(i);let life=load64(c+64);
            if life>0 {
                let body=corpse_rig(i);let r=sampled_body(body);
                let kind=load64(c+32);let dance=load64(c+48);
                let age=load64(c+56);let fade=as_max(0,24-life)*23;
                let x=game_x(r);let y=game_y(r);let z=game_z(r);
                orc_body_palette(game_ragdoll_scale(body),game_ragdoll_yaw(body),r,pose+80);
                if dance>=0 && age<=5 {
                    let t=ease_ticks((age-1)*1000+pose_phase,5000);
                    blend_corpse(c,r,t);
                }
                render_float(pose+48,load64(c+40)&7,1);render_float(pose+52,0,1);
                bytes_fill(pose+56,0,24);
                emit_model(1,orc,0,kind,x,y-fade,z,0,1000000,0,-2000,load64(c+40),0,c+CORPSE_MARK);
            }
            i=i+1;
        }
    }
    if severed {
        i=0;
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
                    emit_model(1,orc,dance,kind,piece_coord(s,0),y,piece_coord(s,16),sn,cs,0,0,profile,part,s+S_MARK);
                }
            }
            i=i+1;
        }
    }
}
fn run_game() {
    let args=process_args();let name=load64(args+load64(args)*8);
    let skinned=same(name,"orc");let slash=same(name,"slash");let fall=same(name,"tumble");
    let hunt=same(name,"hunt");let ward=same(name,"ward");let dungeon=same(name,"dungeon");
    let cut=same(name,"cut");let nick=same(name,"nick");let frost=same(name,"frost");
    let gallery=same(name,"gallery");let collapse=same(name,"collapse");
    let inferno=same(name,"inferno");let sever=same(name,"sever");let caught=same(name,"caught");
    let burning=same(name,"burning");let fracture=same(name,"fracture");
    let vault=same(name,"vault") || gallery || collapse;
    start_slot=8;mode=PLAY;capture="target/blade-gl.png";
    if hunt {rules=RAID;capture="target/hunt-gl.png";}
    if ward {rules=SANDBOX;capture="target/ward-gl.png";}
    if frost {rules=DUEL;humans=2;start_slot=4;capture="target/frost-gl.png";}
    if burning || fracture {
        rules=DUEL;humans=2;start_slot=7;capture="target/burning-gl.png";
        if fracture {capture="target/fracture-gl.png";}
    }
    if dungeon {rules=DUNGEON;start_slot=1;capture="target/dungeon-gl.png";}
    if vault {rules=DUEL;arena_id=VAULT;capture="target/vault-gl.png";}
    if gallery {capture="target/gallery-gl.png";}
    if collapse {humans=2;start_slot=1;capture="target/collapse-gl.png";}
    if skinned {rules=SURVIVAL;start_slot=1;capture="target/orc-gl.png";}
    if inferno {rules=SANDBOX;start_slot=1;capture="target/inferno-gl.png";}
    if slash {rules=SURVIVAL;capture="target/slash-gl.png";}
    if fall {rules=SURVIVAL;start_slot=6;capture="target/tumble-gl.png";}
    if cut {rules=SURVIVAL;capture="target/cut-gl.png";}
    if sever {rules=DUEL;humans=2;start_slot=1;capture="target/sever-gl.png";}
    if caught {rules=DUEL;humans=2;party_builds=4;start_slot=1;capture="target/caught-gl.png";}
    if nick {rules=SURVIVAL;capture="target/nick-gl.png";}
    survival_init();restart(235);
    let nick_orc=0;
    if caught {
        while tick<134 {return_turn();}
        let id=load64(self()+GRAB);
        require(loose_handle(id) && object_body(id)==impact_piece(reaction(self()),2),"Missing held forearm");
    }else if sever {
        init_impacts();let p=self();let q=actor(1);equip(p,8);
        game_place(p,0,0,1800);game_place(q,0,0,320);bounds(p);bounds(q);
        blade_pass(1000,1,1,13);store64(hand_command(0),0);
        while tick<30 {step_pair();}
        require(health(q)>0 && arm_cut(load64(q+SEVERED),2)<2000,"Missing severed arm");
        blade_pass(1450,-1,-1,13);
        require(fallen(q) && load64(reaction(q)+KO_PIECES)==6,"Detached head and arm");
    }else if collapse {
        game_place(self(),13000,0,16800);set_angles(self(),0,0);bounds(self());
        game_place(actor(1),12600,4000,12100);bounds(actor(1));equip(actor(1),8);
        while tick<265 {
            if tick<=190 && tick%38==0 {
                game_input_sample(input,FIRE);game_input_sample(input,0);
            }
            step_world();
        }
        require(slab_count==41 && game_y(actor(1))<4000 && game_y(actor(1))>0,"Missing falling gallery");
    }else if inferno {
        set_angles(self(),0,-10500);game_input_sample(input,FIRE);
        while tick<90 {step_world();}
        game_input_sample(input,0);
        while tick<112 {step_world();}
        require(crater_cells && explosion_next,"Missing Firebolt impact");
        // A foreground mesh cuts into the near side of the volume.
        add_mob(game_x(self())-2650,0,game_z(self())-3860,TROLL);
    }else if gallery {
        game_place(self(),6000,vault_deck_y,5650);bounds(self());
        set_angles(self(),-28000,-8000);
    }else if hunt {
        while tick<183 {step_world();}
        require(crater_cells && rubble_next,"Missing excavation");
    }else if burning || fracture {
        init_impacts();
        let q=actor(1);game_place(q,0,0,5300);bounds(q);
        let spell=CAST_FLAME;
        if fracture {freeze_fighter(q,self());spell=PULSE;}
        hurt_from(q,self(),200,spell,370,0,-580);
        while tick<45 && !load64(reaction(q)+KO_LAND) {step_world();}
        step_world();if !fracture {step_world();step_world();}
        require(fallen(q) && load64(reaction(q)+KO_LAND),"Missing impact pose");
        if fracture {require(fall_fade(q)>0 && fall_fade(q)<1000,"Missing ice fracture");}
    }else if frost {
        game_place(actor(1),0,0,5300);bounds(actor(1));equip(actor(1),8);
        game_input_sample(input,FIRE);
        while tick<62 {step_world();}
        game_input_sample(input,0);
        chill_surface(0,690,0,5800,0);
        require(frozen(actor(1)) && chill(actor(1))==1000,"Missing frost on the opponent");
    }else if ward {
        set_angles(self(),0,-6000);game_input_sample(input,BLOCK);step_world();
        require(parrying(self()),"Missing parry window");
    }else if dungeon {
        while tick<30 {step_world();}
    }else if slash {
        spawn_in=5000;game_input_sample(input,FIRE);
        while tick<7 {step_world();}
    }else if fall {
        spawn_in=5000;
        let q=add_mob(0,0,-1600,TROLL);
        while tick<27 {step_world();}
        game_input_sample(input,THIRD);step_world();game_input_sample(input,0);
        while tick<44 {step_world();}
        require(tumbling(q) && game_y(q)>800 && !actor_windup(seat(q)),"Missing ragdoll palette");
    }else if skinned {
        let q=add_mob(1040,0,-1250,TROLL);
        set_angles(self(),0,-12400);
        game_input_sample(input,FIRE);
        while tick<33 {step_world();}
        require(actor_windup(seat(q))==33 && actor_fire_ticks(0)==33,"Missing combat pose");
    }else if cut {
        spawn_in=5000;wave=9;
        let q=add_mob(0,0,-4146,TROLL);set_angles(q,180000,0);
        guide_event=gui_event();clock=game_clock(60,8);
        game_clock_reset(clock);advance(0);
        let first=0;let t=0;
        while t<=80 {
            if t==10 {send_pointer(GUI_KEY_DOWN,0,0);}
            if t==30 || t==57 {send_pointer(GUI_MOUSE_DOWN,0,0);}
            if (t>=30 && t<42) || (t>=57 && t<69) {send_pointer(GUI_MOUSE_MOVE,-30,0);}
            if t==42 || t==69 {send_pointer(GUI_MOUSE_UP,0,0);}
            if t>=43 && t<53 {send_pointer(GUI_MOUSE_MOVE,36,-8);}
            advance(((t+1)*1000000+59)/60);
            if t==42 {
                first=cut_profile(load64(q+SEVERED),3);
                require(health(q)==117 && (first&2047)>1000 && game_z(q)> -2000,"Approaching forearm missed");
            }
            if t==56 {require(health(q)==117 && severed_next==1,"Repositioning caused a second hit");}
            t=t+1;
        }
        require(health(q)==54 && severed_next==2 && arm_cut(load64(q+SEVERED),3)<1000 &&
            (load64(severed_piece(1)+S_PROFILE)>>23)==first,"Missing second cut");
    }else if nick {
        spawn_in=5000;
        let p=self();observed=p;equip(p,8);
        let q=add_mob(0,0,-1480,TROLL);set_angles(q,180000,0);stun(q,9);
        vr_alloc_hands();vr_set_hand_mode(1,1);
        game_vector(vr_hand_basis+72,0,0,-1000000);game_vector(vr_hand_basis+120,1000000,0,0);
        let t=0;
        while t<=6 {
            game_vector(vr_hand_pos+24,840-115*as_min(t,5),1200-eye(p),-425);
            game_input_sample(input,vr_sword_poll(p,0));step_world();t=t+1;
        }
        vr_clear_hands();game_input_sample(input,0);choice=0;
        t=0;
        while t<10 {step_world();t=t+1;}
        let m=active_mark(q);
        require(m && load64(m+16)==14 && !load64(q+SEVERED) && actor_windup(seat(q)),"Missing bracer nick");
        nick_orc=q;
    }
    device=require(render_open_headless(width,height,4),"Opening OpenGL 4.5");
    graphics_init();hud_init();
    if nick || collapse || burning || fracture || sever || caught {
        camera_update();
        if caught {
            perspective(4480,2090,1590,0,1310,1190,2070000);
        }else if sever {
            perspective(3100,1750,2020,0,1255,700,2210000);
        }else if burning || fracture {
            let at=fall_rig(actor(1));let x=game_x(at);let z=game_z(at);
            perspective(x+2250,1510,z+2850,x,690,z,1910000);
        }else if collapse {perspective(16120,7040,16230,12300,3880,9710,1220000);}
        else {
            orc_joints(nick_orc,orc_dance_frame(nick_orc));
            let at=hit_point(10);game_ragdoll_mix(at,hit_point(11),440);
            perspective(game_x(at)+1000,game_y(at)+140,game_z(at)+580,game_x(at),game_y(at),game_z(at),2350000);
        }
        draw_view();draw_hud();
        require(render_finish(device,0) && render_capture_png(device,capture,width,height,0),"Writing capture");
        require(!render_gl(device,"glGetError",0,0,0,0,0,0),"OpenGL error");
    }else {
        screenshot();
    }
    let casters=effects();
    if sever {require(!load64(outfit(1)+176) && load64(outfit(0)+176),"Headless torso must not draw a second head");}
    if inferno {require(smoke_visible && plume_gpu,"Missing simulated plume");}
    require((trail_start<fire_start)==(slash || hunt || frost || collapse || inferno || burning || fracture || sever),"Unexpected translucent geometry");
    // Frost also leaves a cold vapour field at the impact point.
    require((fire_start<game_count(scene))==(skinned || hunt || collapse || inferno || frost || burning),"Unexpected gas volumes");
    let rigids=!dungeon && !vault;
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if showing(p) && species(p)==WIZARD {rigids=rigids+1+(load64(outfit(i)+176)!=0);}
        i=i+1;
    }
    word_out=alloc(8);
    let header=alloc(56);
    store64(header,game_count(scene));store64(header+8,casters);store64(header+16,hud_count);
    store64(header+24,floor_vertices);store64(header+32,trail_start);store64(header+40,rigids);
    store64(header+48,fire_start);
    emit_data(header,56);emit_data(view,64);emit_data(light,64);
    emit_data(frame,frame_bytes);emit_data(hud_size,16);
    emit_word(rime_ready);
    if rime_ready {emit_data(rime_bytes,rime_size);}
    emit_plume();
    emit_data(game_vertices(scene),game_count(scene)*16);
    emit_data(hud_buffer,hud_count*36);
    if !dungeon && !vault {
        emit_data(skyline,8);emit_data(identity,64);
        emit_data(game_vertices(skyline),game_count(skyline)*16);
    }
    // Rigid upper-body meshes use the same local-to-world matrix for
    // the colour pass and the shadow pass.
    i=0;
    while i<max_fighters {
        let p=actor(i);
        if showing(p) && species(p)==WIZARD {
            let item=outfit(i);let local=load64(item);
            let head=load64(item+104);
            emit_data(item+104,8);emit_data(item+32,64);
            emit_data(game_vertices(local),head*16);
            if load64(item+176) {
                emit_data(item+176,8);emit_data(item+112,64);
                emit_data(game_vertices(local)+head*16,load64(item+176)*16);
            }
        }
        i=i+1;
    }
    emit_actors();
    hud_close();graphics_close();render_close(device);gui_quit();
    return 0;
}
