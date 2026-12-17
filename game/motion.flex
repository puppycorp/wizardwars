import "tether.flex";

fn find_grab(p) {
    let chosen=sighted_object(p,12000);
    if !chosen && last_cell && load8(last_cell)!=WATER {
        let c=last_cell;let price=material_mass(load8(c))*240;
        if !spend(p,spell_cost(p,price)) {return 0;}
        pulled_cell=c;
        affect_cell(c,400,0);rebuild();
        chosen=pulled_chunk;pulled_cell=0;pulled_chunk=0;
    }
    if chosen {
        store64(p+GRAB,chosen);store64(grab_owner(chosen),seat(p)+1);
    }
    return chosen;
}
// Velocity is in mm/tick. Changing the direction of a moving chunk costs
// more than continuing its motion, even when the final speed is the same.
fn velocity_change(body,vx,vy,vz) {
    let vertical=vy-load64(body+40);
    return render_root(dist2(vx-load64(body+72),vz-load64(body+80))+vertical*vertical);
}
fn gravity_tick(p,held,pressed) {
    let id=load64(p+GRAB);
    if !id && pressed&FIRE {id=find_grab(p);}
    if !id {return 0;}
    if load64(grab_owner(id))!=seat(p)+1 {store64(p+GRAB,0);return 0;}
    let mass=grab_mass(id);let body=object_body(id);
    if pressed&ALT {
        let vx=load64(p+AIM_X)*290/1000000;
        let vy=load64(p+AIM_Y)*230/1000000+35;
        let vz=load64(p+AIM_Z)*290/1000000;
        let cost=mass*(45+velocity_change(body,vx,vy,vz));
        if spend(p,spell_cost(p,cost)) {
            store64(body+72,vx);store64(body+40,vy);store64(body+80,vz);
            store64(body+88,6);store64(body+THROWN_BY,actor_address(seat(p)));store64(body+IMPACT_TIME,40);
            release_grab(p);return 1;
        }
    }
    if pressed&THIRD && spend(p,spell_cost(p,150*mass)) {
        store64(body+88,-3);store64(body+IMPACT_TIME,0);release_grab(p);return 1;
    }
    if !(held&FIRE) {release_grab(p);return 0;}
    // Approach the aim point over several ticks. Sweep the entire body so
    // snapping the camera across a corner cannot pull it through a wall.
    let d=as_min(3700,as_max(0,trace(p,4000)-320));
    let dx=game_x(p)+load64(p+AIM_X)*d/1000000-game_x(body);
    let dz=game_z(p)+load64(p+AIM_Z)*d/1000000-game_z(body);
    let dy=as_clamp(eye(p)+load64(p+AIM_Y)*d/1000000-load64(body+32)/2,0,11000)-game_y(body);
    let distance=render_root(dist2(dx,dz)+dy*dy);
    let scale=as_max(1100,distance);
    dx=dx*440/scale;dy=dy*440/scale;dz=dz*440/scale;
    let cost=mass*(5+velocity_change(body,dx,dy,dz)/5);
    if distance>16500 || !spend(p,spell_cost(p,cost)) {release_grab(p);return 0;}
    store64(body+72,game_sweep(body,solids,0,dx));
    store64(body+80,game_sweep(body,solids,16,dz));
    store64(body+40,game_sweep(body,solids,8,dy));
    store64(body+88,6);store64(body+IMPACT_TIME,0);store64(body+THROWN_BY,-1);
    if id<0 {sync_loot(-id-1);}
    store64(p+CHANNEL,GRAVITY);
    return 1;
}
fn move_player(p,held,pressed) {return move_body(p,held,pressed,0);}
// A predicting client moves a scratch body against confirmed terrain.
// Mana, tethers, visibility, effects and inventories only change in a turn.
fn move_body(p,held,pressed,preview) {
    let stance=load64(p+STANCE);
    if pressed&PRONE {if stance==2 {stance=0;}else {stance=2;}}
    if stance!=2 {stance=(held&CROUCH)!=0;}
    let h=1800;
    if stance==1 {h=1220;}
    if stance==2 {h=660;}
    if h<=load64(p+32) || fits(p,game_x(p),game_y(p),game_z(p),h) {
        store64(p+32,h);store64(p+STANCE,stance);
    }else {stance=load64(p+STANCE);}
    let forward=((held&1)!=0)-((held&2)!=0);
    let right=((held&8)!=0)-((held&4)!=0);
    let sn=render__sin(load64(p+YAW));let cs=render__cos(load64(p+YAW));
    let speed=105;
    if held&SPRINT {speed=178;}
    if stance==1 {speed=65;}
    if stance==2 {speed=34;}
    let c=site((game_x(p)+50500)/1000-50,0,(game_z(p)+50500)/1000-50);
    let wy=0;
    if rules==DUNGEON {wy=ground_y(game_x(p),game_z(p));}
    if c && load8(c)==WATER && game_y(p)<wy+330 {speed=speed/2;}
    if forward && right {speed=speed*707/1000;}
    let dx=(sn*forward+cs*right)*speed/1000000;
    let dz=(sn*right-cs*forward)*speed/1000000;
    if pressed&DASH && !load64(p+DASH_CD) && ((preview && mana(self())>=1200) || (!preview && spend(p,1200))) {
        if !forward && !right {dx=sn/9000;dz=-cs/9000;}
        let d=as_max(1,render_root(dist2(dx,dz)));
        store64(p+VX,dx*450/d);store64(p+VZ,dz*450/d);
        store64(p+DASH_CD,75);
        if !preview {burst(game_x(p),game_y(p)+500,game_z(p),0x6cbfff);}
    }
    let flying=ability(p)==FLIGHT && (held&(FIRE|ALT)) &&
        ((preview && mana(self())>=spell_cost(p,56)) || (!preview && spend(p,spell_cost(p,56))));
    if flying {
        store64(p+CHANNEL,FLIGHT);
        dx=dx+load64(p+AIM_X)/5200;dz=dz+load64(p+AIM_Z)/5200;
        let lift=load64(p+AIM_Y)/5000+42;
        if held&ALT {lift=-150;}
        store64(p+40,lift);
    }
    if !preview && ability(p)==LASSO {lasso(p,held,pressed);}
    let jump=0;
    if pressed&JUMP && stance!=2 {jump=137;}
    let vx=as_clamp(load64(p+VX),-490,490);let vz=as_clamp(load64(p+VZ),-490,490);
    walk_world(p,dx+vx,dz+vz,jump,6);
    if game_y(p)>11000 {store64(p+8,11000);store64(p+40,0);}
    let drag=85;
    if load64(p+ROPE) {drag=98;}
    store64(p+VX,vx*drag/100);store64(p+VZ,vz*drag/100);
    if game_grounded(p) && (dx || dz) {store64(p+WALK,(load64(p+WALK)+speed*80)%360000);}
    if preview {return 1;}
    let moving=dx || dz || vx || vz || !game_grounded(p);
    let hidden=load64(p+ROBE)==CLOAK && !moving && !(held&(FIRE|ALT|THIRD)) && !load64(p+HURT);
    if ability(p)==VEIL && held&FIRE && spend(p,spell_cost(p,15+render_root(dist2(dx+vx,dz+vz))/4)) {
        hidden=1;store64(p+CHANNEL,VEIL);
    }
    store64(p+HIDDEN,hidden);
    bounds(p);
}
