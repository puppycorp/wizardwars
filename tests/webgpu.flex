import "../game/app.flex";

// Each fixture has one packed mesh draw. Exercise a resting and swinging
// sword, plus a skinned orc during its windup and after a wand hit.
fn emit_data(data,size) {
    while size {
        let n=syscall(1,1,data,size,0,0,0);
        require(n>0,"Writing WebGPU fixture");
        data=data+n;size=size-n;
    }
}
fn run_game() {
    let args=process_args();let name=load64(args+load64(args)*8);
    let skinned=same(name,"orc");let slash=same(name,"slash");let fall=same(name,"tumble");
    let hunt=same(name,"hunt");let ward=same(name,"ward");let dungeon=same(name,"dungeon");
    start_slot=8;mode=PLAY;capture="target/blade-gl.png";
    if hunt {rules=RAID;capture="target/hunt-gl.png";}
    if ward {rules=SANDBOX;capture="target/ward-gl.png";}
    if dungeon {rules=DUNGEON;start_slot=1;capture="target/dungeon-gl.png";}
    if skinned {rules=SURVIVAL;start_slot=1;capture="target/orc-gl.png";}
    if slash {rules=SURVIVAL;capture="target/slash-gl.png";}
    if fall {rules=SURVIVAL;start_slot=6;capture="target/tumble-gl.png";}
    survival_init();restart(235);
    if hunt {
        while tick<183 {step_world();}
        require(crater_cells && rubble_next,"Missing excavation");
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
        game_input_sample(input,FIRE);step_world();game_input_sample(input,0);
        while tick<44 {step_world();}
        require(tumbling(q) && game_y(q)>800 && !actor_windup(seat(q)),"Missing ragdoll palette");
    }else if skinned {
        let q=add_mob(1040,0,-1250,TROLL);
        set_angles(self(),0,-12400);
        game_input_sample(input,FIRE);
        while tick<33 {step_world();}
        require(actor_windup(seat(q))==33 && actor_fire_ticks(0)==33,"Missing combat pose");
    }
    device=require(render_open_headless(width,height,4),"Opening OpenGL 4.5");
    graphics_init();hud_init();
    screenshot();
    let casters=effects();
    require((trail_start<game_count(scene))==(slash || hunt),"Unexpected translucent geometry");
    let header=alloc(40);
    store64(header,game_count(scene));store64(header+8,casters);store64(header+16,hud_count);
    store64(header+24,floor_vertices);store64(header+32,trail_start);
    emit_data(header,40);emit_data(view,64);emit_data(light,64);
    emit_data(frame,224);emit_data(pose,pose_bytes);emit_data(hud_size,16);
    emit_data(game_vertices(scene),game_count(scene)*16);
    emit_data(hud_buffer,hud_count*36);
    if !dungeon {
        emit_data(skyline,8);emit_data(identity,64);
        emit_data(game_vertices(skyline),game_count(skyline)*16);
    }
    // Rigid upper-body meshes use the same local-to-world matrix for
    // the colour pass and the shadow pass.
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if showing(p) && species(p)==WIZARD {
            let item=outfit(i);let local=load64(item);
            let head=load64(item+104);
            emit_data(item+104,8);emit_data(item+32,64);
            emit_data(game_vertices(local),head*16);
            emit_data(item+176,8);emit_data(item+112,64);
            emit_data(game_vertices(local)+head*16,load64(item+176)*16);
        }
        i=i+1;
    }
    hud_close();graphics_close();render_close(device);gui_quit();
    return 0;
}
