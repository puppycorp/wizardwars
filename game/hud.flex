import "render.flex";

global hud_material=0;
global hud_texture=0;
global hud_mesh=0;
global hud_buffer=0;
global hud_size=0;
global hud_count=0;
global hud_digits=0;
global nameplates=0;
global shown_bars=0;
global advances=0;
global sw=1280;
global sh=720;
global ivory=0xfffff4d6;
global gold=0xffffcc79;
global ink=0xe0151028;
global muted=0xffc6bbd1;
global holding_help=0;
global cyan=0xff77e3ff;
global red=0xffff8269;
global pale=0xffedeaf7;
global plum=0xff1a132c;
global hover_x= -1;
global hover_y= -1;

fn hud_init() {
    hud_material=make_hud_material();
    hud_buffer=alloc(32000*36);
    hud_size=alloc(16);hud_digits=alloc(32);
    nameplates=alloc(max_fighters*16);
    hud_mesh=require(render_packed_mesh(device),"HUD mesh");
    let file=read_asset("target/font.atlas");
    require(load64(file-8)==192+1024*768,"Font atlas");
    advances=bytes_copy(alloc(192),file,192);
    hud_texture=require(render_texture_2d(device,1024,768,1,file+192,1024*768,1,1,0),"Font texture");
    release_asset(file);
}
fn vertex(x,y,u,v,col) {
    require(hud_count<32000,"HUD capacity");
    let p=hud_buffer+hud_count*36;
    render_float(p,x,1);render_float(p+4,y,1);
    render_float(p+24,u,1);render_float(p+28,v,1);
    bytes_store32(p+32,col);
    hud_count=hud_count+1;
}
fn triangle(ax,ay,bx,by,cx,cy,c) {
    vertex(ax,ay,-1,0,c);vertex(bx,by,-1,0,c);vertex(cx,cy,-1,0,c);
}
fn rect(x,y,w,h,c) {
    triangle(x,y,x+w,y,x,y+h,c);triangle(x+w,y,x+w,y+h,x,y+h,c);
}
fn gem(x,y,w,h,c) {
    triangle(x-w,y,x,y-h,x+w,y,c);
    triangle(x-w,y,x,y+h,x+w,y,c);
}
// In the shared HUD batch, negative U selects a material and the next
// half-unit carries the horizontal position across the panel.
fn plate(x,y,w,h,c,style) {
    let u= -style*1024;
    vertex(x,y,u,0,c);vertex(x+w,y,u-512,0,c);vertex(x,y+h,u,768,c);
    vertex(x+w,y,u-512,0,c);vertex(x+w,y+h,u-512,768,c);vertex(x,y+h,u,768,c);
}
fn panel(x,y,w,h,c) {
    plate(x,y,w,h,c,1);
}
fn digits(n,pad) {
    let end=hud_digits+31;
    store8(end,0);
    while n>0 || pad>0 {
        end=end-1;store8(end,48+n%10);n=n/10;pad=pad-1;
    }
    return end;
}
fn measure(s,size,face,tracking) {
    let total=0;
    while load8(s) {
        let i=load8(s)-32+face*96;
        total=total+load8(advances+i)*size+tracking*46;
        s=s+1;
    }
    return total/46-tracking;
}
fn label(x,y,s,size,face,tracking,col) {
    let offset=0;
    while load8(s) {
        let i=load8(s)-32+face*96;
        let u=i%16*64;let v=i/16*64;
        if size>=28 && face==1 {v=v+1536;}
        let x0=x+(offset-4*size)/46;let y0=y-size*48/46;
        let x1=x+(offset+60*size)/46;let y1=y+size*16/46;
        vertex(x0,y0,u,v,col);vertex(x1,y0,u+64,v,col);vertex(x1,y1,u+64,v+64,col);
        vertex(x0,y0,u,v,col);vertex(x1,y1,u+64,v+64,col);vertex(x0,y1,u,v+64,col);
        offset=offset+load8(advances+i)*size+tracking*46;s=s+1;
    }
    return x+offset/46;
}
fn center(x,y,s,size,face,tracking,col) {
    return label(x-measure(s,size,face,tracking)/2,y,s,size,face,tracking,col);
}
fn flourish(x,y,r) {
    rect(x-r,y,r-14,1,gold);rect(x+14,y,r-14,1,gold);
    gem(x,y,5,8,gold);gem(x-r,y,3,3,gold);gem(x+r,y,3,3,gold);
}
fn right_label(x,y,s,size,col) {label(x-measure(s,size,0,0),y,s,size,0,0,col);}
fn gradient(x,y,w,h,c,d) {
    vertex(x,y,-1,0,c);vertex(x+w,y,-1,0,d);vertex(x,y+h,-1,0,c);
    vertex(x+w,y,-1,0,d);vertex(x+w,y+h,-1,0,d);vertex(x,y+h,-1,0,c);
}
fn icon_color(k) {
    if k==CAST_FLAME || k==METHUSELAH || k==BOMB {return 0xffff9054;}
    if k==WARD || k==FROST || k==KATANA || k==ARC {return cyan;}
    if k==BLINK || k==GRAVITY || k==VEIL || k==STAFF {return 0xffc399ff;}
    if k==LASSO || k==FLIGHT || k==BUILD_TOOL {return 0xff77eeca;}
    return gold;
}
fn rune(x,y,k,c) {
    if k==CAST_FLAME {
        triangle(x-11,y+3,x+4,y-15,x+2,y+12,c);
        triangle(x+10,y-5,x+11,y+5,x-3,y+12,c);
        triangle(x-10,y+5,x-7,y-7,x+2,y+12,c);
        gem(x,y+6,4,7,0xffffefae);
    }else if k==WARD {
        triangle(x-11,y-7,x+11,y-7,x,y-13,c);
        rect(x-10,y-7,20,10,c);triangle(x-10,y+3,x+10,y+3,x,y+13,c);
        gem(x,y,5,9,plum);gem(x,y,2,5,c);
    }else if k==BLINK {
        let i= -1;
        while i<=1 {
            let b=x+5*i;
            triangle(b-6,y-11,b+6,y,b-1,y,c);
            triangle(b-6,y+11,b+6,y,b-1,y,c);i=i+2;
        }
    }else if k==FLIGHT {
        triangle(x-14,y-10,x-2,y+2,x-1,y+13,c);
        triangle(x+14,y-10,x+2,y+2,x+1,y+13,c);
        gem(x,y-5,3,7,c);
    }else if k==FROST {
        gem(x,y,3,14,c);gem(x,y,14,3,c);
        triangle(x-10,y-10,x+10,y+10,x+4,y,c);
        triangle(x+10,y-10,x-10,y+10,x-4,y,c);
    }else if k==BUILD_TOOL {
        // A mason's hammer distinguishes building from a spell gem.
        triangle(x-11,y+10,x+6,y-9,x+9,y-6,c);
        triangle(x-11,y+10,x+9,y-6,x-8,y+13,c);
        triangle(x-3,y-14,x+12,y,x+8,y+4,c);
        triangle(x-3,y-14,x+8,y+4,x-8,y-9,c);
        triangle(x-3,y-14,x-8,y-9,x-13,y-8,ivory);
    }else if k==GRAVITY || k==VEIL || k==LASSO {
        gem(x,y,14,10,c);gem(x,y,10,7,plum);
        if k==VEIL {gem(x,y,3,6,c);}
        if k==GRAVITY {gem(x,y-9,3,5,c);gem(x,y+9,3,5,c);gem(x,y,5,4,c);}
        if k==LASSO {
            gem(x-3,y+8,4,4,c);
            triangle(x-12,y+14,x,y+5,x-5,y+5,c);
        }
    }else if k==STAFF || k==METHUSELAH || k==KATANA || k==SPEAR {
        triangle(x-11,y+12,x+5,y-7,x+8,y-5,c);
        triangle(x-6,y+1,x+1,y+8,x-9,y+1,c);
        if k==STAFF {gem(x+6,y-7,7,8,c);gem(x+6,y-7,3,4,ivory);}
        else {triangle(x-6,y+3,x+12,y-13,x+5,y-2,c);}
    }else if k==PULSE || k==ARC || k==REPLAY {
        rect(x-12,y-6,17,9,c);rect(x+5,y-5,9,4,c);
        triangle(x-12,y+11,x-9,y+2,x-3,y+2,c);
        rect(x,y+1,4,6,c);rect(x-9,y-9,7,3,c);
        if k==REPLAY {
            triangle(x-1,y+13,x+5,y+7,x+5,y+13,ivory);
            rect(x+4,y+10,9,3,ivory);rect(x+11,y+4,3,7,ivory);
        }
    }else if k==CROSSBOW {
        rect(x-2,y-13,4,25,c);
        rect(x-13,y-8,26,3,c);
        triangle(x-12,y-6,x,y+8,x,y+5,c);
        triangle(x+12,y-6,x,y+8,x,y+5,c);
        gem(x-6,y+3,3,3,ivory);
    }else if k {gem(x,y,10,12,c);gem(x,y,5,7,plum);}
    else {rect(x-5,y,10,1,muted);rect(x,y-5,1,10,muted);}
}
fn slot_ui(p,x,y,n) {
    let s=bag(p,n);let k=load64(s);let c=icon_color(k);
    let bg=0xe019142d;let fg=pale;
    if !k {bg=0x9a171024;fg=muted;}
    if k==BUILD_TOOL {bg=0xf311322e;}
    if n==load64(p+ACTIVE) {
        y=y-6;rect(x-2,y-2,68,67,gold);bg=0xff36213a;
        triangle(x+24,y-6,x+40,y-6,x+32,y-12,gold);
    }
    let style=2;if n==load64(p+ACTIVE) {style=3;}
    plate(x,y,64,63,bg,style);
    if k {rect(x,y+60,64,3,c);}
    label(x+5,y+15,digits(n%10,1),12,0,0,muted);
    rune(x+33,y+24,k,c);
    if k {
        let title=name_of(k);let size=12;
        if measure(title,size,0,0)>60 {size=9;}
        center(x+32,y+52,title,size,0,0,fg);
    }
    if load64(s+LOCKED) {
        rect(x+52,y+10,8,7,gold);rect(x+54,y+6,4,4,gold);
    }else if k {
        let hz=holster_zone_of_slot(p,n);
        if hz==HOLSTER_BACK {right_label(x+59,y+15,"B",10,gold);}
        else if hz==HOLSTER_LEFT {right_label(x+59,y+15,"L",10,cyan);}
        else if hz==HOLSTER_RIGHT {right_label(x+59,y+15,"R",10,gold);}
    }
    let cd=as_max(load64(s+WAIT),load64(s+LOADING));
    if k==FROST {
        cd=as_max(cd,load64(s+POWER_CD));
        if ice_physics && load64(p+FROST_HELD)>=10 {cd=0;}
    }
    if cd>0 {
        rect(x+2,y+2,60,55,0x96140f25);
        if cd>=15 {center(x+32,y+33,digits((cd+59)/60,1),18,0,0,ivory);}
        rect(x,y+60,64*as_min(1+cd,75)/75,3,ivory);
    }
}
fn hint(k) {
    if k==CAST_FLAME {return "Hold to charge  /  Flame jet";}
    if k==WARD {return "Front  /  All sides";}
    if k==BLINK {return "Blink within sight";}
    if k==FLIGHT {return "Fly  /  Descend";}
    if k==FROST {
        if ice_physics {return "Tap bolt or hold jet  /  Melt";}
        return "Ice bolt  /  Melt terrain";
    }
    if k==VEIL {return "Hold to vanish";}
    if k==GRAVITY {return "Grab  /  Throw  /  Lift";}
    if k==LASSO {return "Reel  /  Slack  /  Bind";}
    if k==STAFF {if vr_mode {return "Bolt / Flick / Levitate / Stun";} return "Bolt / Flick / Stun / Disarm / Levitate";}
    if k==KATANA {if vr_mode {return "Swing  /  Thrust  /  Chop  /  Parry";} return "Slash  /  Block  /  Heavy  /  Thrust";}
    if k==PULSE {return "Rapid fire  /  Grenade";}
    if k==REPLAY {return "Mark  /  Replay";}
    if k==ARC {return "Charge to detonate";}
    if k==METHUSELAH {if vr_mode {return "Swing  /  Thrust  /  Sea of flames";} return "Slash  /  Sea of flames  /  Thrust";}
    if k==SPEAR {if vr_mode {return "Thrust forward";} return "Thrust";}
    if k==BOW {if vr_mode {return "Two hands: pull string and release";} return "Hold and release";}
    if k==CROSSBOW {if vr_mode {return "Two hands: wind crank  /  Trigger fire";} return "Hold RMB to wind  /  LMB fire";}
    if k==BOMB {return "Throw";}
    if k==BUILD_TOOL {return "Place  /  Erase  /  Cycle";}
    return "";
}
fn material_name(k) {
    if k==WOOD {return "Wood";}
    if k==ROCK {return "Stone";}
    if k==ICE {return "Ice";}
    return "Water";
}
fn skill_help(p) {
    let y=sh-82;let k=ability(p);let s=hand(p);
    gradient(0,y-18,sw/2-350,100,0xd90d0b1c,0x86100e1d);
    let right=label(26,y+11,name_of(k),20,1,1,ivory);
    if capacity(k) {
        if load64(s+LOADING) {label(right+13,y+10,"RELOADING",11,0,0,gold);}
        else {
            right=label(right+13,y+11,digits(load64(s+AMMO),1),17,0,0,gold);
            right=label(right+3,y+10,"/",13,0,0,muted);
            label(right+3,y+10,digits(capacity(k),1),13,0,0,muted);
        }
    }else if k==STAFF {
        let tint=cyan;if mana(p)<wand_bolt_cost {tint=red;}
        right=label(right+14,y+10,"4.5",14,0,0,tint);
        label(right+6,y+10,"MANA",11,0,1,tint);
    }else if k==FROST && ice_physics {
        if load64(p+FROST_HELD)>=10 {label(right+13,y+10,"ICE JET",13,0,1,cyan);}
        else {
            right=label(right+14,y+10,digits(spell_cost(p,1400)/100,1),14,0,0,cyan);
            label(right+6,y+10,"MANA",11,0,1,cyan);
        }
    }else if k==CAST_FLAME && actor_fire_ticks(seat(p)) {
        let cost=fire_cost(actor_fire_ticks(seat(p)));
        right=label(right+14,y+10,digits(cost/100,1),14,0,0,cyan);
        if cost%100 {
            right=label(right,y+10,".",14,0,0,cyan);
            right=label(right,y+10,digits(cost%100/10,1),14,0,0,cyan);
        }
        label(right+6,y+10,"MANA",11,0,1,cyan);
    }else if k==BUILD_TOOL {label(right+8,y+10,material_name(load64(p+BLOCK_TYPE)),14,0,1,cyan);}
    else if k==METHUSELAH && load64(s+POWER_CD) {
        label(right+12,y+11,digits((load64(s+POWER_CD)+59)/60,1),16,0,0,red);
    }
    let action=hint(k);
    if k==FROST {
        if !ice_physics && load64(s+POWER_CD) && !load64(s+WAIT) {action="Recharging  /  Melt terrain";}
        if ice_physics && load64(p+FROST_HELD)>=10 {action="Release to stop  /  Melt";}
    }
    if k==CAST_FLAME && actor_fire_ticks(seat(p)) {action="Release to cast  /  Q cancels";}
    if guide_active {
        if ability(p)==STAFF {
            action="Move to aim  /  LMB bolt  /  Flick to reflect";
        }else {
            action="Move to aim  /  Drag LMB to cut";
            if guide_down {action="Release LMB to reset the edge";}
        }
    }
    label(27,y+37,action,13,0,0,ivory);
    let binding="LMB   /   RMB";
    if k==LASSO || k==GRAVITY || k==KATANA || k==BUILD_TOOL {
        binding="LMB   /   RMB   /   MMB";
    }
    if k==BLINK || k==VEIL || k==ARC || k==BOMB || k==SPEAR || k==BOW {binding="LMB";}
    if (sword(k) || k==STAFF) && !vr_mode {
        binding="LMB / RMB / MMB / R    Hold V to aim";
        if k==STAFF {binding="LMB / RMB / MMB / R / T    Hold V";}
        if guide_active {
            if k==STAFF {binding="Release V to return to view aim";}
            else {binding="Release V to return to combos";}
        }
    }else if k==STAFF && vr_mode {
        binding="Trig / Flick / R-Stick U-D";
    }
    label(27,y+60,binding,11,0,1,muted);
    gradient(sw/2+350,y-18,sw/2-350,100,0x86100e1d,0xd90d0b1c);
    let x=sw-191;
    right=label(x,y+10,"Q",14,0,0,gold);
    label(x+26,y+10,"Parry",14,0,0,pale);
    let c=cyan;
    if parry_cooldown(p) {c=muted;}
    rect(x+90,y+3,75,5,0xff433453);rect(x+90,y+3,75*(34-parry_cooldown(p))/34,5,c);
    label(x,y+34,"F",14,0,0,gold);label(x+26,y+34,"Dash",14,0,0,pale);
    rect(x+90,y+27,75,5,0xff433453);rect(x+90,y+27,75-load64(p+DASH_CD),5,cyan);
    let tab="Controls";if humans>1 {tab="Players / Controls";}
    label(x,y+59,"TAB",11,0,0,gold);label(x+39,y+59,tab,12,0,0,muted);
}
fn meter(x,y,w,n,cap,c) {
    rect(x,y,w,8,0xff443351);plate(x,y,w*n/cap,8,c,4);
    let i=1;while i<5 {rect(x+w*i/5,y,2,8,0x850d0a1c);i=i+1;}
}
// Hold the portion actually lost to each hit, then let it drain into
// the current bar. Eight overlapping samples cover continuous damage.
fn health_trail(p) {
    if !impacts {return 0;}
    let c=reaction(p);let i=0;let missing=0;
    while i<hit_samples {
        let h=c+HIT_HISTORY+i*hit_stride;
        if load64(h) {
            missing=missing+load64(h+24)*(1000-pose_weight(impact_phase(load64(h)),6,23));
        }
        i=i+1;
    }
    return as_clamp((missing+500)/1000,0,as_max(0,load64(p+MAX_HP)-health(p)));
}
fn lost_health(p,x,y,w,h) {
    let n=health_trail(p);
    if !n {return 0;}
    let maxhp=load64(p+MAX_HP);let hp=health(p);let edge=hp*w/maxhp;
    rect(x+edge,y,(hp+n)*w/maxhp-edge,h,0xffffbf74);
}
fn vitals(p) {
    gradient(0,14,332,83,0xeb100d21,0x98150e29);
    let h=health(p);let m=mana(p);
    gem(46,55,24,29,gold);gem(46,55,22,27,plum);
    gem(46,55,13,16,icon_color(ability(p)));gem(46,55,5,10,ivory);
    meter(86,37,177,h,load64(p+MAX_HP),0xffef546c);meter(86,64,177,m,10000,0xff45c9ff);
    lost_health(p,86,37,177,8);
    // Briefly highlight the part of the bar spent on this impact.
    let flash=load64(p+SHIELD_FLASH);
    if flash {
        let edge=177*m/10000;let end=177*as_min(10000,m+load64(p+SHIELD_PAID))/10000;
        rect(86+edge,64,end-edge,8,((flash*235/shield_ticks)<<24)|0xd4faff);
    }
    right_label(309,47,digits(h,1),17,ivory);
    right_label(309,74,digits(m/100,1),17,cyan);
    if ice_physics && chill(p) {
        let cold=chill(p);
        let color=0xffa4f6ff;
        label(27,92,"FROST",11,0,1,color);
        rect(86,85,177,5,0xff443351);
        gradient(86,85,177*cold/1000,5,0xff2889fd,color);
        let mark=1;
        while mark<4 {rect(86+mark*177/4,85,1,5,ink);mark=mark+1;}
        right_label(297,92,digits(cold/10,1),13,color);label(298,92,"%",12,0,0,color);
    }
    gradient(0,97,332,28,0xb1100d21,0x30100d21);
    label(25,116,"X",13,0,0,gold);label(46,116,"Flask",13,0,0,ivory);
    label(94,116,digits(load64(p+BOTTLES),1),13,0,0,cyan);
    let at=126;
    if load64(p+HELMET) {at=label(at,116,"Helm",12,0,0,gold)+9;}
    if load64(p+ROBE) {at=label(at,116,name_of(load64(p+ROBE)),12,0,0,gold)+9;}
    if load64(p+MANA_BOOST) {label(at,116,"Tonic",12,0,0,cyan);}
}
fn compass_dot(x,y,dx,dz,c) {
    compass_marker(x,y,dx,dz,c,0);
}
fn compass_marker(x,y,dx,dz,c,dy) {
    let sn=render__sin(load64(observed+YAW));let cs=render__cos(load64(observed+YAW));
    let scale=as_max(26000,render_root(dist2(dx,dz)));
    let u=x+(dx*cs+dz*sn)*51/scale/1000000;
    let v=y+(dz*cs-dx*sn)*51/scale/1000000;
    if vault_upstairs && game_abs(dy)>2000 {
        let tip=1;if dy>0 {tip= -1;}
        triangle(u-5,v-3*tip,u+5,v-3*tip,u,v+6*tip,c);
    }else {gem(u,v,4,5,c);}
}
// Draw the walkable layout in the same rotating frame as the player
// markers. A firing port keeps its mark until the sill is gone.
fn vault_radar(x,y) {
    let sn=render__sin(load64(observed+YAW));let cs=render__cos(load64(observed+YAW));
    let edge=vault_bound/1000+1;let depth=vault_depth/1000+1;
    let upper=vault_upstairs && game_y(observed)>=vault_deck_y-500;
    let range=26000;if arena_id==MINISTRY {range=38000;}
    let rc=range/1000+1;
    let ox=(game_x(observed)+50500)/1000-50;
    let oz=(game_z(observed)+50500)/1000-50;
    let iz=as_max(-depth,oz-rc);
    let z_end=as_min(depth,oz+rc);
    let x_start=as_max(-edge,ox-rc);
    let x_end=as_min(edge,ox+rc);
    while iz<=z_end {
        let ix=x_start;
        while ix<=x_end {
            let i=cell(ix,iz);let c=0;
            if arena_id==MINISTRY && !ministry_inside(ix,iz) {
                if ministry_border(ix,iz) {c=0xdd33ad86;}
            }else if upper {
                if !load8(occupied+10201+i) {
                    c=0xaa8098b7;
                    if arena_id==MINISTRY {c=0xaa4ca88e;}
                    if load8(site(ix,3,iz))==BRIDGE {c=0xfff9c168;}
                }else if load8(site(ix,4,iz)) {c=0xddf1e4c4;}
            }else if load8(occupied+i) {
                c=0xbd8993b5;
                if arena_id==MINISTRY {c=0xbd4c8f7d;}
                if load8(site(ix,0,iz))==BRICK {c=0xd6e8b977;}
            }
            if vault_upstairs && load8(stair_levels+i) {c=0xff55ced6;}
            if c {
                let dx=ix*1000-game_x(observed);let dz=iz*1000-game_z(observed);
                if dist2(dx,dz)<(range+1000)*(range+1000) {
                    let u=x+(dx*cs+dz*sn)*51/range/1000000;
                    let v=y+(dz*cs-dx*sn)*51/range/1000000;
                    rect(u-1,v-1,2,2,c);
                }
            }
            ix=ix+1;
        }
        iz=iz+1;
    }
    if vault_upstairs {
        let floor="HALL";if upper {floor="GALLERY";}
        if arena_id==MINISTRY {
            let z_id=ministry_zone((game_x(observed)+50500)/1000-50,(game_z(observed)+50500)/1000-50);
            floor="ROTUNDA";
            if z_id==1 {floor="COURTROOM";}
            else if z_id==2 {floor="MYSTERIES";}
            else if z_id==3 {floor="OFFICES";}
            else if z_id==4 {floor="VAULTS";}
            else if z_id==5 {floor="LIBRARY";}
            else if z_id==6 {floor="GARDEN";}
            else if z_id>=7 {floor="SANCTUM";}
        }
        if load8(stair_levels+world_cell(game_x(observed),game_z(observed))) {floor="STAIRS";}
        plate(x-42,y+47,84,20,0xed181329,2);
        center(x,y+61,floor,10,0,1,gold);
    }
}
fn radar(x,y) {
    let i=0;
    while i<40 {
        let a=i*9000;
        let u=render__sin(a);let v=render__cos(a);
        let b=render__sin(a+9000);let c=render__cos(a+9000);
        triangle(x,y,x+u*58/1000000,y-v*58/1000000,x+b*58/1000000,y-c*58/1000000,0xc7100d24);
        gem(x+u*58/1000000,y-v*58/1000000,1+i%2,1+i%2,0xdfedcc90);
        i=i+1;
    }
    triangle(x,y,x-30,y-47,x+30,y-47,0x3046cdfc);
    if indoor_arena() {vault_radar(x,y);}
    i=0;
    while i<max_fighters {
        let q=actor(i);
        if q!=observed && living(q) && !load64(q+HIDDEN) {
            let c=red;
            if !hostile(q,observed) {c=cyan;}
            compass_marker(x,y,game_x(q)-game_x(observed),game_z(q)-game_z(observed),c,game_y(q)-game_y(observed));
        }
        i=i+1;
    }
    if rules==CAMPAIGN && chapter==2 {
        let z= -4000;if gate_open() {z= -14500;}
        compass_dot(x,y,-game_x(observed),z-game_z(observed),gold);
    }
    if rules==ESCAPE {compass_dot(x,y,rune_x(mission)-game_x(observed),rune_z(mission)-game_z(observed),gold);}
    if rules==ROYALE {compass_dot(x,y,-game_x(observed),-game_z(observed),gold);}
    if rules==DUNGEON {
        let c=gold;if dungeon_cleared {c=cyan;}
        compass_dot(x,y,-game_x(observed),dungeon_gate_z-game_z(observed),c);
    }
    if rules==CTF {
        let my_side=team(observed);
        let ofl=flag_at(my_side-1);let efl=flag_at(2-my_side);
        let fc=cyan;
        if load64(ofl+FLAG_STATE)!=FLAG_HOME {fc=0xff88e8ff;}
        compass_marker(x,y,load64(ofl+FLAG_X)-game_x(observed),load64(ofl+FLAG_Z)-game_z(observed),fc,load64(ofl+FLAG_Y)-game_y(observed));
        let ec=gold;
        if load64(efl+FLAG_STATE)==FLAG_DROPPED {ec=0xffffdf6d;}
        compass_marker(x,y,load64(efl+FLAG_X)-game_x(observed),load64(efl+FLAG_Z)-game_z(observed),ec,load64(efl+FLAG_Y)-game_y(observed));
    }
    triangle(x,y-7,x-5,y+5,x+5,y+5,ivory);
}
fn timer(x,y,t) {
    t=(t+59)/60;
    let u=label(x-20,y,digits(t/60,1),13,0,0,gold);
    label(label(u,y,":",13,0,0,gold),y,digits(t%60,2),13,0,0,gold);
}
fn king_action(style) {
    if style==1 {return "EARTHSHATTER";}
    if style==2 {return "CINDER VOLLEY";}
    if style==3 {return "BASALT SPIRES";}
    return "REAPING CLAWS";
}
fn king_counter(style) {
    if style==1 {return "JUMP THE WAVE";}
    if style==2 {return "REFLECT";}
    if style==3 {return "GET CLEAR";}
    return "BACK AWAY";
}
fn king_bar(x) {
    let boss=sovereign();let style=actor_heavy(humans);let age=actor_windup(humans);
    let hp=health(boss);let cap=load64(boss+MAX_HP);
    panel(x-206,12,412,75,ink);
    center(x,35,"THE HOLLOW KING",18,1,2,ivory);
    let fill=hp*360/cap;
    rect(x-181,44,362,11,0xff653837);
    if fill {gradient(x-180,45,fill,9,0xffbf2536,0xffff7141);rect(x-180,45,fill,2,0xffffb274);}
    let i= -1;
    while i<=1 {
        gem(x+i*183,49,7,10,gold);gem(x+i*183,49,4,6,0xffb63630);i=i+2;
    }
    rect(x,44,2,11,0xff452432);
    if !hp {center(x,76,"KING FALLEN",13,0,2,gold);return 1;}
    let impact=king_impact(style);
    if !age || age>impact+59 {
        if enraged() {center(x,76,"ENRAGED",13,0,1,red);}
        else if rules==DUNGEON {
            let end=label(x-28,76,"FLOOR",12,0,2,gold);
            label(end+7,76,digits(dungeon_floor,1),13,0,0,ivory);
        }else {center(x,76,"BOSS HUNT",12,0,2,gold);}
    }else {
        right_label(x-13,76,king_action(style),13,ivory);
        gem(x,71,3,4,gold);
        label(x+12,76,king_counter(style),12,0,1,cyan);
        if age<impact {rect(x-179,84,358*age/impact,3,gold);}
    }
}
fn scoreboard(x) {
    if rules==DUNGEON {dungeon_status();}
    if has_king() {return king_bar(x);}
    if rules==DUNGEON && dungeon_boss==1 && living(actor(humans)) {
        let boss=actor(humans);let hp=health(boss);let cap=load64(boss+MAX_HP);
        panel(x-206,12,412,75,ink);
        center(x,35,dungeon_floor_title(),18,1,2,ivory);
        let fill=hp*360/cap;
        rect(x-181,44,362,11,0xff653837);
        if fill {gradient(x-180,45,fill,9,0xffbf2536,0xffff7141);rect(x-180,45,fill,2,0xffffb274);}
        gem(x-183,49,7,10,gold);gem(x+183,49,7,10,gold);
        let end=label(x-86,76,"FLOOR",12,0,2,gold);
        end=label(end+7,76,digits(dungeon_floor,1),13,0,0,ivory);
        end=label(end+18,76,digits(alive+dungeon_reserve,1),13,0,0,gold);
        label(end+6,76,"LEFT",12,0,1,muted);
        return 1;
    }
    panel(x-148,14,296,62,ink);rect(x-139,14,278,2,gold);
    if rules==MOBA || rules==CTF {center(x,41,mode_name(rules),15,1,1,ivory);}
    else {center(x,41,mode_name(rules),19,1,2,ivory);}
    if rules==DUEL {
        let a=score_a;let b=score_b;
        if local_id {a=score_b;b=score_a;}
        center(x-100,48,digits(a,1),28,1,0,cyan);
        center(x+100,48,digits(b,1),28,1,0,red);
        center(x-100,66,"YOU",10,0,1,muted);
        if humans==2 {center(x+100,66,"RIVAL",10,0,1,muted);}
        else {center(x+100,66,"BOT",10,0,1,muted);}
        timer(x+2,63,5400-round_tick);
        let i=0;
        while i<duel_score() {
            let ca=0xff4a4866;let cb=ca;
            if a>i {ca=cyan;}
            if b>i {cb=red;}
            gem(x-39-i*12,59,4,5,ca);gem(x+39+i*12,59,4,5,cb);i=i+1;
        }
    }else if rules==SURVIVAL {
        let end=label(x-89,63,"WAVE",12,0,1,muted);
        label(end+7,63,digits(wave,1),14,0,0,gold);
        end=label(x+7,63,digits(quota-spawned+alive,1),14,0,0,gold);
        label(end+6,63,"LEFT",12,0,1,muted);
    }else if rules==ESCAPE {
        if mission==3 {label(x-86,63,"EXTRACT",12,0,1,cyan);}
        else {label(x-86,63,"RUNE",12,0,1,muted);label(x-25,63,digits(mission+1,1),14,0,0,cyan);}
        timer(x+60,63,10800-tick);rect(x-136,72,272*capture_ticks/goal_ticks(),4,cyan);
    }else if rules==ROYALE {
        let end=label(x-80,63,digits(alive,1),14,0,0,gold);
        label(end+6,63,"ALIVE",12,0,1,muted);
        end=label(x+21,63,digits(ring/1000,1),14,0,0,gold);
        label(end+3,63,"m",12,0,0,muted);
    }else if rules==MOBA {lane_status();}
    else if rules==CTF {ctf_status(x);}
    else if rules==CAMPAIGN {
        let name="I    THE SOUTH GATE";
        if chapter==2 {name="II    ICE LOCKS";}
        if chapter==3 {name="III    THE REGENT";}
        center(x,63,name,12,0,1,gold);
    }else if rules==DUNGEON {
        let end=label(x-92,63,"FLOOR",12,0,1,muted);
        label(end+7,63,digits(dungeon_floor,1),14,0,0,gold);
        if dungeon_cleared {
            label(x+22,63,"DESCEND",12,0,1,cyan);
            rect(x-136,72,272*dungeon_gate_ticks/dungeon_gate_goal,4,cyan);
        }else {
            end=label(x+16,63,digits(alive+dungeon_reserve,1),14,0,0,gold);
            label(end+6,63,"LEFT",12,0,1,muted);
        }
    }else {center(x,63,"0   /   BUILD TOOL",12,0,1,cyan);}
}
// Reserve the limited space over a crowd for attacks about to land on
// the viewer. Every attacker still draws its own warning on the ground.
fn label_priority(p,q,i) {
    if species(q)==WIZARD {return 0;}
    if species(q)!=TROLL || !actor_windup(i) {return 3;}
    let style=actor_heavy(i);let left=orc_impact_tick(style)-actor_windup(i);
    if left<=0 {return 3;}
    if !in_orc_attack(q,p,style) {return 2;}
    if left<=12 {return 0;}
    return 1;
}
fn label_space(x,y) {
    let i=0;
    while i<shown_bars {
        let b=nameplates+i*16;
        if game_abs(load64(b)-x)<88 && game_abs(load64(b+8)-y)<40 {return 0;}
        i=i+1;
    }
    return 1;
}
fn label_visible(p,q,i,priority) {
    if priority>=0 && label_priority(p,q,i)!=priority {return 0;}
    if priority==3 && alive>12 && health(q)==load64(q+MAX_HP) && !stunned(q) && !chill(q) {return 0;}
    if !project(game_x(q),eye(q)+940,game_z(q),sw,sh) {return 0;}
    if species(q)==TROLL && actor_windup(i) {projected_y=projected_y-22;}
    return projected_depth>1100 && projected_y>101 && projected_y<sh-72 &&
        projected_x>=0 && projected_x<=sw && (priority<0 || label_space(projected_x,projected_y)) && see(p,q);
}
fn effect_label(q,x,y,w) {
    if ice_physics && chill(q) && !frozen(q) {
        let bar=y+5;
        if tumbling(q) || load64(q+LEVITATING) {bar=bar+5;}
        rect(x-w/2-2,bar,w+4,5,ink);
        gradient(x-w/2,bar+1,w*chill(q)/1000,3,0xff2889fd,0xffa4f6ff);
    }
    if frozen(q) {
        if observed && living(observed) && ability(observed)==FROST && can_shatter(observed,q) {
            rect(x-38,y-21,76,17,ink);
            center(x,y-8,"SHATTER",11,0,1,0xffffda8b);
        }else {
            rect(x-30,y-21,60,17,ink);
            center(x,y-8,"FROZEN",11,0,1,0xffa4f6ff);
        }
        rect(x-w/2,y+5,w*frozen(q)/frost_duration(),3,0xff48dfff);
    }else if tumbling(q) {
        center(x,y-8,"STUN",11,0,1,0xffe6cfff);
        rect(x-w/2,y+5,w*tumbling(q)/wand_duration(),3,0xffbc87ff);
    }else if load64(q+LEVITATING) {
        center(x,y-8,"LEVITATE",11,0,1,0xff7affc8);
        rect(x-w/2,y+5,w*load64(q+LEVITATING)/levitate_duration,3,0xff48f2a8);
    }else if stunned(q) {center(x,y-8,"STUN",11,0,1,gold);}
    else {return 0;}
    return 1;
}
fn actor_bars(p,priority) {
    let i=0;
    while i<max_fighters {
        let q=actor(i);
        if living(q) && species(q)!=KING && p!=q && !load64(q+HIDDEN) && range2(p,q)<34000*34000 &&
            label_visible(p,q,i,priority) {
            let x=projected_x;let y=projected_y;let col=red;
            store64(nameplates+shown_bars*16,x);store64(nameplates+shown_bars*16+8,y);
            shown_bars=shown_bars+1;
            if species(q)==TROLL && actor_windup(i) {
                let age=actor_windup(i);let style=actor_heavy(i);
                let impact=orc_impact_tick(style);
                if age<impact {
                    let cue="SLAM";if style==2 {cue="SWEEP";}
                    let w=72;
                    rect(x-w/2-2,y-25,w+4,25,ink);
                    center(x,y-10,cue,12,0,2,gold);
                    rect(x-w/2,y-6,w*age/impact,3,gold);
                }
            }
            if !hostile(p,q) {col=cyan;}
            let w=as_clamp(890000/projected_depth,38,77);
            let maxhp=load64(q+MAX_HP);
            let far=rules==MOBA && projected_depth>14500 && species(q)==WIZARD;
            if far {gem(x,y,4,5,col);}
            else if species(q)!=CREEP || projected_depth<8500 {
                rect(x-w/2-2,y-2,w+4,8,ink);
                rect(x-w/2,y,w*health(q)/maxhp,4,col);
                lost_health(q,x-w/2,y,w,4);
            }
            if !effect_label(q,x,y,w) && humans>1 && player_present(i) && !far {
                let name="";
                if replay_playing {name=replay_name(i);}
                else if room_stage==LIVE {name=room_name(i);}
                let width=32;if load8(name) {width=width+measure(name,11,0,0)+6;}
                rect(x-width/2,y-21,width,17,ink);
                let at=seat_label(x-width/2+5,y-8,i,11,col);
                if load8(name) {label(at+5,y-8,name,11,0,0,col);}
            }
            if rules==CTF && ctf_carrying(q)>=0 {
                let fy=y-23;if !effect_label(q,x,y,w) && humans>1 && player_present(i) && !far {fy=y-41;}
                rect(x-22,fy,44,15,ink);
                center(x,fy+12,"FLAG",10,0,1,gold);
            }
        }
        i=i+1;
    }
}
fn gravity_hint(p,x,y) {
    let id=load64(p+GRAB);
    if id || ability(p)!=GRAVITY {
        if !loose_handle(id) {return 0;}
        let label="THROW";let color=0xffffbefc;
        if ability(p)==STAFF {label="RELEASE";color=0xff87ffca;}
        panel(x-38,y+24,76,19,ink);center(x,y+38,label,11,0,2,color);
        return 1;
    }
    let old=last_cell;id=sighted_object(p,12000);last_cell=old;
    if !loose_handle(id) {return 0;}
    let s=object_body(id);let part=load64(s+64)&255;
    let label="GRAB ARM";
    if part==1 {label="GRAB HEAD";}
    if part>3 {
        label="GRAB LEG";if load64(s+56)==WIZARD {label="GRAB ICE";}
    }
    panel(x-46,y+24,92,19,ink);center(x,y+38,label,11,0,1,0xffffbefc);
}
fn aim_hud(p) {
    shown_bars=0;
    if rules==SURVIVAL || rules==DUNGEON {
        let priority=0;
        while priority<4 {actor_bars(p,priority);priority=priority+1;}
    }else {actor_bars(p,-1);}
    if !living(p) || tumbling(p) || !project(cursor_x,cursor_y,cursor_z,sw,sh) {return 0;}
    let x=projected_x;let y=projected_y;let color=ivory;
    if guide_active {color=gold;if guide_down {color=cyan;}}
    let hit=load64(p+HIT)-paused_turns();
    let confirmed=0;
    if impacts {
        let at=load64(reaction(p)+HIT_CONFIRM);
        if at {confirmed=as_max(0,22-impact_stamp()+at);}
    }
    let gap=7;
    if confirmed {color=gold;gap=10+confirmed/5;}
    else if hit>0 {color=0xff77ffe5;}
    gem(x,y,3,3,ink);gem(x,y,2,2,color);
    let i= -1;
    while i<=1 {
        rect(x+i*(gap+4)-4,y-2,9,4,ink);rect(x-2,y+i*(gap+4)-4,4,9,ink);
        rect(x+i*(gap+4)-3,y-1,7,2,color);rect(x-1,y+i*(gap+4)-3,2,7,color);
        if confirmed {
            let j= -1;
            while j<=1 {
                let r=gap+2;
                triangle(x+i*(r-5),y+j*(r-5),x+i*r,y+j*(r+5),x+i*(r+5),y+j*r,gold);
                j=j+2;
            }
        }else if hit>0 {gem(x+i*12,y+12,3,3,color);gem(x+i*12,y-12,3,3,color);}
        i=i+2;
    }
    if loose_enabled && (ability(p)==GRAVITY || ability(p)==STAFF) {gravity_hint(p,x,y);}
    let power=actor_fire_ticks(seat(p));
    if power {
        let limit=fire_limit();let fill=90*power/limit;
        rect(x-48,y+22,96,10,ink);
        gradient(x-45,y+25,fill,4,0xffff5d33,0xffffd675);
        if power==limit {
            gem(x-48,y+27,4,5,gold);gem(x+48,y+27,4,5,gold);
            panel(x-32,y+35,64,19,ink);center(x,y+49,"FULL",12,0,2,gold);
        }
    }
    if load64(p+CHARGE) {rect(x-30,y+22,60,3,plum);rect(x-30,y+22,load64(p+CHARGE),3,gold);}
    if ability(p)==CROSSBOW && load64(p+CHARGE)>0 {
        let cmsg="WINDING";let cc=cyan;
        if load64(p+CHARGE)>=60 {cmsg="WOUND";cc=gold;}
        panel(x-38,y+29,76,19,ink);center(x,y+43,cmsg,11,0,2,cc);
    }
}
fn toast(y,text,color) {
    let w=measure(text,14,0,1)+48;
    panel((sw-w)/2,y-22,w,32,ink);center(sw/2,y,text,14,0,1,color);
}
// Point back along the incoming path in the observer's current view.
fn damage_edges(p) {
    let level=load64(p+HURT)*60;let side=0;let front=0;
    if impacts {
        let c=reaction(p);
        let h=c+HIT_HISTORY+(load64(c+HIT_NEXT)+hit_samples-1)%hit_samples*hit_stride;
        if !load64(h) {return 0;}
        let t=impact_phase(load64(h));
        if t>=21000 {return 0;}
        let dx=load64(h+8);let dz=load64(h+16);let yaw=load64(p+YAW);
        let sn=render__sin(yaw);let cs=render__cos(yaw);
        side= -(dx*cs+dz*sn)/1000000;front=(dz*cs-dx*sn)/1000000;
        level=as_min(1000,300+load64(h+24)*25)*(1000-pose_weight(t,2,19))/1000;
    }
    if level<=0 {return 0;}
    if vr_mode {level=level/2;}
    let i=0;
    while i<16 {
        let a=(16-i)*level;
        rect(0,i*3,sw,3,0xff3926|((a*(400+as_max(0,front))/144000)<<24));
        rect(0,sh-i*3-3,sw,3,0xff3926|((a*(400+as_max(0,-front))/144000)<<24));
        rect(i*3,0,3,sh,0xff3926|((a*(400+as_max(0,-side))/144000)<<24));
        rect(sw-i*3-3,0,3,sh,0xff3926|((a*(400+as_max(0,side))/144000)<<24));
        i=i+1;
    }
    let size=render_root(dist2(side,front));
    if size>300 && living(p) && !vr_mode {
        let x=sw/2;let y=sh/2;
        triangle(x+side*79/size,y-front*79/size,
            x+(side*66+front*15)/size,y+(-front*66+side*15)/size,
            x+(side*66-front*15)/size,y+(-front*66-side*15)/size,0xff6742|((level/4)<<24));
    }
}
fn status() {
    let p=observed;let x=sw/2;
    damage_edges(p);
    let score_x=x;let radar_y=87;
    if sw<1000 {score_x=sw-216;radar_y=188;}
    aim_hud(p);scoreboard(score_x);vitals(p);radar(sw-91,radar_y);
    let i=1;
    while i<=10 {slot_ui(p,x-339+(i-1)*68,sh-78,i);i=i+1;}
    if sw>=1000 {skill_help(p);}
    let d=closest_pickup(p);
    if d && living(p) && !stunned(p) {
        panel(x-111,sh-143,222,34,ink);
        if vr_mode {label(x-98,sh-121,"GRIP",14,0,0,gold);center(x+22,sh-121,name_of(load64(d)),15,0,1,ivory);}
        else {label(x-84,sh-121,"E",14,0,0,gold);center(x+12,sh-121,name_of(load64(d)),15,0,1,ivory);}
    }else if living(p) && !stunned(p) && !tumbling(p) {
        let slot=load64(p+PULL_ITEM);
        if slot>=1 && slot<=loot_max && load64(pickup(slot-1)) {d=pickup(slot-1);}
        else {d=aimed_pickup(p,8500);}
        if d {
            panel(x-111,sh-143,222,34,ink);
            let key="HOLD E";if vr_mode {key="HOLD";}
            label(x-98,sh-121,key,13,0,0,cyan);center(x+24,sh-121,name_of(load64(d)),15,0,1,ivory);
        }
    }
    if floor_danger(p) {
        let warning="Ceiling collapsing!";
        if game_y(p)>=vault_deck_y-500 {warning="Floor collapsing!";}
        toast(sh-165,warning,0xffffae53);
    }else if load64(p+TOAST) {toast(sh-165,load64(p+MESSAGE),gold);}
    if fp_toast && !vr_mode {
        if first_person {toast(sh-205,"First-person view   (C)",cyan);}
        else {toast(sh-205,"Third-person view   (C)",ivory);}
        fp_toast=fp_toast-1;
    }
    if holster_hover>=0 && !stunned(p) && !tumbling(p) {
        let hs=holster_slot(p,holster_hover);
        let zname="BACK";
        if holster_hover==HOLSTER_LEFT {zname="LEFT HIP";}
        else if holster_hover==HOLSTER_RIGHT {zname="RIGHT HIP";}
        let iname="Stow";
        if hs && hs!=load64(p+ACTIVE) && load64(bag(p,hs)) {iname=name_of(load64(bag(p,hs)));}
        panel(x-121,sh-183,242,34,ink);
        label(x-106,sh-161,zname,12,0,0,gold);
        center(x+32,sh-161,iname,15,0,1,cyan);
    }
    if holster_toast>0 {
        toast(sh-205,holster_toast_msg,gold);
        holster_toast=holster_toast-1;
    }
    if frozen(p) {
        toast(117,"FROZEN",0xffa4f6ff);
        gradient(x-48,121,frozen(p)*96/frost_duration(),3,0xff2889fd,0xffa4f6ff);
    }else if tumbling(p) {
        toast(117,"STUNNED",0xffe6cfff);
        gradient(x-48,121,tumbling(p)*96/wand_duration(),3,0xff9555e6,0xffe7c2ff);
    }else if stunned(p) {toast(117,"STUNNED",red);}
    else if load64(p+HIDDEN) {toast(117,"INVISIBLE",cyan);}
    else if parrying(p) {toast(117,"PARRY",gold);}
    else if guarding(p)==1 {toast(117,"FRONT GUARD",cyan);}
    else if guarding(p)==2 {toast(117,"ALL SIDES",cyan);}
    else if rules==ROYALE && dist2(game_x(p),game_z(p))>=ring*ring {toast(117,"LAVA   /   MOVE INWARD",red);}
    else if rules==ESCAPE {
        if mission==0 {toast(117,"Charge the rune inside the circle",gold);}
        if mission==1 {
            if remaining_seals() {toast(117,"Break both ice seals at the rune",gold);}
            else {toast(117,"Return to the rune",gold);}
        }
        if mission==2 {
            if banished<5 {toast(117,"Defeat five zombies near the rune",gold);}
            else {toast(117,"Return to the rune",gold);}
        }
        if mission==3 {toast(117,"Hold the extraction gate",gold);}
    }
    else if rules==CAMPAIGN {
        if chapter==1 {toast(117,"Defend the south gate",gold);}
        if chapter==2 && !gate_open() {toast(117,"Shatter the two marked blocks of ice",gold);}
        if chapter==2 && gate_open() {toast(117,"Reach the northern beacon",cyan);}
        if chapter==3 {toast(117,"Defeat the Ember Regent",gold);}
    }
    else if rules==DUNGEON {
        if dungeon_banner {toast(117,dungeon_floor_title(),gold);}
        else if dungeon_cleared && dungeon_gate_ticks {toast(117,"DESCENDING...",cyan);}
        else if dungeon_cleared {toast(117,"FLOOR CLEARED   /   ENTER THE DESCENT GATE",cyan);}
    }
    else if rules==CTF {
        if ctf_banner_ticks>0 {
            let btext="OVERTIME!";let bcol=gold;
            if ctf_banner_kind==1 {
                btext="BLUE FLAG TAKEN";bcol=red;
                if ctf_banner_team==2 {btext="RED FLAG TAKEN";bcol=cyan;}
            }else if ctf_banner_kind==2 {
                btext="BLUE FLAG DROPPED";if ctf_banner_team==2 {btext="RED FLAG DROPPED";}
            }else if ctf_banner_kind==3 {
                btext="BLUE FLAG RETURNED";bcol=cyan;
                if ctf_banner_team==2 {btext="RED FLAG RETURNED";bcol=red;}
            }else if ctf_banner_kind==4 {
                btext="BLUE TEAM SCORES!";bcol=cyan;
                if ctf_banner_team==2 {btext="RED TEAM SCORES!";bcol=red;}
            }
            if team(p)==2 && ctf_banner_kind==1 {
                if ctf_banner_team==2 {bcol=red;}else {bcol=cyan;}
            }
            toast(117,btext,bcol);
        }else if ctf_carrying(p)>=0 {
            if load64(flag_at(team(p)-1)+FLAG_STATE)==FLAG_HOME {
                toast(117,"CARRYING FLAG   /   RETURN TO BASE   (G TO TOSS)",gold);
            }else {
                toast(117,"HOLD FLAG   /   RETURN YOUR FLAG   (G TO TOSS)",gold);
            }
        }
    }
    if !replay_playing && !living(self()) && p!=self() && !round_wait {toast(154,"SPECTATING",muted);}
    if intermission {toast(154,"WAVE CLEARED",gold);}
    if round_wait && !recent_fall() {
        panel(x-188,sh/2-55,376,110,ink);
        let text="ROUND LOST";
        if winner==team(p) {text="ROUND WON";}
        if winner== -1 {text="DRAW";}
        center(x,sh/2-2,text,31,1,2,ivory);
        center(x,sh/2+27,"Next round",15,0,1,gold);
    }
}
fn description(id) {
    if id==DUEL {return "First to three wins";}
    if id==SURVIVAL {return "Endless waves";}
    if id==SANDBOX {return "Build and experiment";}
    if id==ROYALE {return "Last wizard standing";}
    if id==CAMPAIGN {return "Three encounters";}
    if id==MOBA {return "One lane, two teams";}
    if id==RAID {return "The Hollow King";}
    if id==DUNGEON {return "Descend with friends";}
    if id==CTF {return "Two teams, capture three";}
    return "Capture and escape";
}
fn build_description(id) {
    if id==0 {return "Frost, Gravity, Pulse and Katana";}
    if id==1 {return "Flight, Veil, Arc and Katana";}
    return "Lasso, Gravity, Replay and Methuselah";
}
fn menu_left() {return as_max(54,sw/2-553);}
fn menu_top() {return (sh-720)/2;}
fn hover(x,y,w,h) {return hover_x>=x && hover_x<x+w && hover_y>=y && hover_y<y+h;}
fn main_menu() {
    let x=menu_left();let y=menu_top();
    plate(0,0,x+374,sh,0xf1100e22,5);
    gradient(x+374,0,as_max(184,sw/2-x-260),sh,0xf1100e22,0x00100e22);
    label(x,y+100,"WizardWars",62,1,0,ivory);
    flourish(x+207,y+127,200);
    let first=0;let count=5;
    if rules>=CAMPAIGN {
        first=CAMPAIGN;count=5;
        label(x,y+173,"EXPERIMENTAL",13,0,2,gold);
        right_label(x+411,y+173,"V   Main modes",13,pale);
    }else {
        label(x,y+173,"GAME MODE",13,0,3,gold);
        right_label(x+411,y+173,"V   More modes",13,pale);
    }
    let i=0;
    while i<count {
        let yy=y+192+i*48;let c=ivory;
        if rules==first+i {
            panel(x-7,yy,434,43,0xff493657);
            gem(x+14,yy+22,6,8,gold);c=gold;
        }else if hover(x,yy,420,43) {panel(x-7,yy,434,43,0xff302642);}
        else {gem(x+14,yy+22,3,4,0xff7c718a);}
        label(x+35,yy+28,mode_name(first+i),16,1,1,c);
        right_label(x+405,yy+27,description(first+i),13,muted);
        i=i+1;
    }
    if valid_arena(rules,VAULT) {
        let bg=0xe630253f;if hover(x,y+431,420,38) {bg=0xff493657;}
        panel(x-7,y+431,434,32,bg);
        label(x+11,y+452,"M",13,1,1,gold);
        label(x+35,y+452,arena_name(arena_id),15,1,1,ivory);
        let detail="Open grounds";
        if arena_id==VAULT {detail="Two floors, breakable bridge";}
        if arena_id==MINISTRY {detail="9-wing palace, 16 pillars, 8 stairs";}
        right_label(x+405,y+452,detail,13,muted);
    }else if rules>=CAMPAIGN {
        panel(x-7,y+431,434,32,0xe630253f);
        let summary="Destroy the rival core. Press B for the shop.";
        if rules==CAMPAIGN {summary="Defend the gate, break the ice, defeat the Regent.";}
        if rules==RAID {summary="Leap the shockwave, dodge spires, reflect fire.";}
        if rules==DUNGEON {summary="Clear each floor and enter the northern gate.";}
        center(x+210,y+452,summary,13,0,0,muted);
    }
    label(x,y+483,"SPELL BUILD",13,0,3,gold);
    i=0;
    while i<3 {
        let xx=x+i*143;let c=0xe630253f;
        if hover(xx,y+495,133,44) {c=0xff483053;}
        if i==build {c=0xff493657;}
        plate(xx,y+495,133,44,c,2);
        if i==build {rect(xx,y+536,133,3,gold);}
        center(xx+66,y+522,build_name(i),14,0,1,ivory);
        i=i+1;
    }
    label(x,y+568,build_description(build),14,0,0,pale);
    let color=gold;
    if hover(x,y+597,200,52) {color=ivory;}
    panel(x-5,y+597,207,52,color);
    center(x+98,y+629,"ENTER   Solo",16,0,1,plum);
    let i2=0;
    while i2<2 {
        let left=x+211+i2*109;let bg=0xff493657;
        if hover(left,y+597,99,52) {bg=0xff63456d;}
        panel(left,y+597,99,52,bg);
        let text="H  Host";if i2 {text="J  Join";}
        center(left+49,y+629,text,14,0,0,ivory);
        i2=i2+1;
    }
    center(x+210,y+684,"Arrows   Select       Tab   Build       Esc   Quit",13,0,0,muted);
}
fn guide_row(x,y,key,action) {
    label(x,y,key,13,0,1,gold);label(x+111,y,action,14,0,0,ivory);
}
fn controls() {
    let x=sw/2;let y=sh/2;
    rect(0,0,sw,sh,0x48120323);
    panel(x-392,y-224,784,448,0xf1100d22);
    let title="CONTROLS";if mode==PAUSE {title="PAUSED";}
    center(x,y-164,title,38,1,3,ivory);flourish(x,y-138,210);
    let a=x-338;let b=x+5;
    guide_row(a,y-94,"WASD","Move");guide_row(b,y-94,"MOUSE","Aim");
    guide_row(a,y-62,"SHIFT","Sprint");guide_row(b,y-62,"1 - 0","Select slot");
    guide_row(a,y-30,"SPACE","Jump");guide_row(b,y-30,"L / R / MID","Primary, secondary, third");
    guide_row(a,y+2,"CTRL / Z","Crouch, toggle prone");guide_row(b,y+2,"Q","Time a parry or hold guard");
    guide_row(a,y+34,"F","Dash");guide_row(b,y+34,"E / G","Take, drop");
    guide_row(a,y+66,"X","Drink mana flask");guide_row(b,y+66,"L / R","Lock item, reload");
    if mode==PAUSE {
        panel(x-144,y+107,288,46,gold);center(x,y+136,"ENTER   /   RESUME",15,0,2,plum);
        center(x,y+190,"M   Main menu        Esc   Quit",14,0,1,muted);
    }else {
        if sword(ability(self())) && !vr_mode {
            center(x,y+128,"Hold V to aim the edge. Drag LMB through the arm. Release LMB to reposition.",15,0,0,gold);
        }else if ability(self())==STAFF {
            center(x,y+128,"LMB bolt, RMB flick block/reflect, MMB stun, R disarm, T levitate. Hold V to aim wand.",15,0,0,gold);
        }else {
            center(x,y+128,"Parry with Q. The gold centre returns along your aim. Blue wings deflect for less mana.",15,0,0,gold);
        }
        center(x,y+176,"Release Tab to close",13,0,1,muted);
    }
}
fn outcome_title() {
    let title="DEFEAT";
    if result==team(self()) {title="VICTORY";}
    if rules==ESCAPE && result==1 {title="ESCAPED";}
    if rules==MOBA && result== -1 {title="DRAW";}
    if rules==CTF && result== -1 {title="DRAW";}
    if rules==CAMPAIGN && result==1 {title="REGENT FALLEN";}
    if rules==RAID && result==1 {title="KING FALLEN";}
    if rules==DUNGEON {title="FALLEN";}
    if net_error {title="DISCONNECTED";}
    return title;
}
fn outcome() {
    let x=sw/2;let y=sh/2;let title=outcome_title();
    rect(0,0,sw,sh,0x68100323);panel(x-313,y-166,626,332,0xe2100d22);
    center(x,y-111,mode_name(rules),16,0,3,gold);
    center(x,y-46,title,46,1,3,ivory);flourish(x,y-18,188);
    if net_error {center(x,y+24,net_error,16,0,0,muted);}
    else if rules==DUEL && departed {center(x,y+24,"Rival left the duel",16,0,1,muted);}
    else if rules==DUEL {
        let a=score_a;let b=score_b;
        if local_id {a=score_b;b=score_a;}
        center(x-43,y+30,digits(a,1),29,1,0,cyan);center(x,y+28,"/",24,0,0,muted);
        center(x+43,y+30,digits(b,1),29,1,0,red);
    }else if rules==CTF {
        let a=score_a;let b=score_b;
        if team(self())==2 {a=score_b;b=score_a;}
        center(x-43,y+24,digits(a,1),29,1,0,cyan);center(x,y+22,"/",24,0,0,muted);
        center(x+43,y+24,digits(b,1),29,1,0,red);
        let n=label(x-67,y+50,"DEFEATED",13,0,2,muted);
        label(n+12,y+51,digits(load64(self()+KILLS),1),16,1,0,gold);
    }else if rules==RAID {
        center(x,y+21,"THE HOLLOW KING",18,1,2,muted);
        timer(x+2,y+49,tick);
    }else if rules==DUNGEON {
        let end=label(x-116,y+26,"FLOOR",15,0,2,muted);
        end=label(end+10,y+28,digits(dungeon_floor,1),21,1,0,gold);
        end=label(end+26,y+26,"DEFEATED",15,0,2,muted);
        label(end+10,y+28,digits(dungeon_total_kills,1),21,1,0,gold);
        timer(x+2,y+54,tick);
    }else {
        let n=label(x-67,y+26,"DEFEATED",15,0,2,muted);
        label(n+12,y+29,digits(load64(self()+KILLS),1),21,1,0,gold);
    }
    let prompt="ENTER   /   RETRY";
    if humans>1 {prompt="ENTER   /   MENU";}
    panel(x-135,y+63,270,45,gold);center(x,y+92,prompt,15,0,2,plum);
    center(x,y+140,"M   Main menu        Esc   Quit",14,0,1,muted);
}
fn hud_scale() {sh=as_max(720,1160*height/width);sw=sh*width/height;}
fn replay_spectator_bars() {
    let i=0;
    while i<max_fighters {
        let q=actor(i);
        if living(q) && species(q)==WIZARD && (i<humans || rules==DUEL || rules==ROYALE || rules==MOBA || rules==CTF) &&
            project(game_x(q),eye(q)+940,game_z(q),sw,sh) &&
            projected_depth>1100 && projected_y>72 && projected_y<sh-76 &&
            projected_x>=0 && projected_x<=sw {
            let x=projected_x;let y=projected_y;
            let col=cyan;
            if team(q)!=1 {col=red;}
            let w=as_clamp(890000/projected_depth,36,74);
            let maxhp=as_max(1,load64(q+MAX_HP));
            rect(x-w/2-2,y-2,w+4,8,ink);
            rect(x-w/2,y,w*health(q)/maxhp,4,col);
            if !effect_label(q,x,y,w) {
                let name="";
                if i<humans {name=replay_name(i);}
                let width=32;if load8(name) {width=width+measure(name,11,0,0)+6;}
                rect(x-width/2,y-21,width,17,ink);
                let at=seat_label(x-width/2+5,y-8,i,11,col);
                if load8(name) {label(at+5,y-8,name,11,0,0,col);}
            }
        }
        i=i+1;
    }
}
fn replay_clock_label(x,y,ticks,col) {
    let sec=ticks/60;
    let u=label(x,y,digits(sec/60,1),12,0,0,col);
    u=label(u,y,":",12,0,0,col);
    return label(u,y,digits(sec%60,2),12,0,0,col);
}
fn replay_hud_bar() {
    replay_layout(sw,sh);
    let bx=replay_bar_x;let by=replay_bar_y;let bw=replay_bar_w;let bh=replay_bar_h;
    let cur=game_replay_cursor(replay_player);
    let total=game_replay_ticks(replay_player);
    panel(bx,by,bw,bh,0xea100d22);
    rect(bx+8,by,bw-16,2,gold);
    // Play / Pause / Restart button
    let play_bg=0xff352849;if hover(bx+12,by+8,36,26) {play_bg=0xff523b68;}
    plate(bx+12,by+8,36,26,play_bg,2);
    if cur>=total {center(bx+30,by+26,"END",10,0,1,gold);}
    else if game_replay_paused(replay_player) {
        triangle(bx+25,by+14,bx+38,by+21,bx+25,by+28,gold);
    }else {
        rect(bx+24,by+14,4,14,cyan);rect(bx+32,by+14,4,14,cyan);
    }
    // Step back / forward
    let bg=0xff2a203b;if hover(bx+54,by+8,26,26) {bg=0xff483657;}
    plate(bx+54,by+8,26,26,bg,2);center(bx+67,by+26,"<",13,0,0,ivory);
    bg=0xff2a203b;if hover(bx+86,by+8,26,26) {bg=0xff483657;}
    plate(bx+86,by+8,26,26,bg,2);center(bx+99,by+26,">",13,0,0,ivory);
    // Speed pill
    bg=0xff2a203b;if hover(bx+118,by+8,56,26) {bg=0xff483657;}
    plate(bx+118,by+8,56,26,bg,2);
    center(bx+146,by+25,replay_speed_text(game_replay_speed_index(replay_player)),12,0,0,gold);
    // Timeline scrubber
    let tx=replay_track_x;let tw=replay_track_w;let ty=by+18;
    rect(tx,ty,tw,6,0xff3a2f4d);
    let fill=0;if total>0 {fill=cur*tw/total;}
    if fill>0 {gradient(tx,ty,fill,6,0xff3ec5f0,gold);}
    gem(tx+fill,ty+3,5,7,ivory);
    // Timestamp
    let end=replay_clock_label(tx+tw+12,by+25,cur,ivory);
    end=label(end+2,by+25,"/",12,0,0,muted);
    replay_clock_label(end+2,by+25,total,muted);
    // Camera badge
    let cbg=0xff2a203b;if hover(bx+bw-134,by+8,122,26) {cbg=0xff483657;}
    plate(bx+bw-134,by+8,122,26,cbg,2);
    if replay_cam==REPLAY_CAM_GOD {
        center(bx+bw-73,by+25,"GOD VIEW",11,0,1,cyan);
    }else if replay_cam==REPLAY_CAM_OVERHEAD {
        let badge="OVERHEAD";
        if vault_upstairs {
            badge="L  HALL";if vault_upper_view() {badge="L  GALLERY";}
        }
        center(bx+bw-73,by+25,badge,11,0,1,gold);
    }else {
        let name=replay_name(replay_seat);
        if load8(name) {
            let at=seat_label(bx+bw-124,by+25,replay_seat,11,cyan);
            label(at+6,by+25,name,11,0,0,ivory);
        }else {
            let at=seat_label(bx+bw-98,by+25,replay_seat,11,cyan);
            label(at+6,by+25,"VIEW",11,0,1,ivory);
        }
    }
    if replay_desync {
        panel(bx+bw-112,by-28,112,24,0xd06b1420);
        center(bx+bw-56,by-12,"DESYNC",11,0,2,ivory);
    }
    center(bx+bw/2,by+47,"Space Play   ,/. Step   [/] Speed   Left/Right Seek   G God   O Overhead   1-0 Player   C View   H HUD",10,0,0,muted);
}
fn match_hud() {
    if holding_help {party_board();return 1;}
    status();
    if room_stage==LIVE {party_badge();}
    if market_open {store_ui();}
}
fn hud_submit() {
    render_float(hud_size,sw,1);render_float(hud_size+4,sh,1);
    render_float(hud_size+8,clock_fx,60);
    require(render_mesh_upload(hud_mesh,hud_buffer,hud_count,0x88e0) &&
        render_texture(hud_material,1,"sw_r4000",0,0x0de1,hud_texture) &&
        render_block(hud_material,1,"sw_block5",5,hud_size,16) &&
        render_mesh_draw(hud_mesh,hud_material,1,0,hud_count),"HUD");
}
fn ctf_flag_state_text(f,enemy) {
    let st=load64(flag_at(f)+FLAG_STATE);
    if st==FLAG_HOME {return "HOME";}
    if st==FLAG_DROPPED {return "DROPPED";}
    if enemy {return "CARRIED";}
    return "TAKEN";
}
fn ctf_status(x) {
    let p=self();let mine=team(observed);
    let a=score_a;let b=score_b;
    let of=mine-1;let ef=2-mine;
    if mine==2 {a=score_b;b=score_a;}
    center(x-105,50,digits(a,1),26,1,0,cyan);
    center(x+105,50,digits(b,1),26,1,0,red);
    let i=0;
    while i<ctf_goal {
        let ca=0xff4a4866;let cb=ca;
        if a>i {ca=cyan;}
        if b>i {cb=red;}
        gem(x-42-i*12,61,4,5,ca);gem(x+42+i*12,61,4,5,cb);
        i=i+1;
    }
    if tick>=ctf_limit {
        let rem=as_max(0,ctf_ot_limit-tick);
        center(x,52,"OT",10,0,1,gold);
        timer(x+2,67,rem);
    }else {timer(x+2,63,ctf_limit-tick);}
    panel(x-148,76,296,19,ink);
    let ost=ctf_flag_state_text(of,0);
    let est=ctf_flag_state_text(ef,1);
    let oc=cyan;if load64(flag_at(of)+FLAG_STATE)!=FLAG_HOME {oc=red;}
    let ec=muted;if load64(flag_at(ef)+FLAG_STATE)!=FLAG_HOME {ec=gold;}
    label(x-136,90,"YOURS",10,0,1,muted);
    label(x-92,90,ost,10,0,1,oc);
    right_label(x+92,90,"ENEMY",10,muted);
    right_label(x+136,90,est,10,ec);
    if !living(p) {
        panel(sw/2-105,171,210,40,ink);
        label(sw/2-76,198,"RESPAWN",16,1,1,ivory);
        label(sw/2+50,198,digits((actor_respawn(seat(p))+59)/60,1),20,0,0,gold);
    }
}
fn lane_status() {
    let p=self();
    gradient(0,128,337,60,0xe90d1020,0x65100a1f);
    label(26,151,"LV",13,0,1,gold);label(53,151,digits(load64(p+LEVEL),1),16,0,1,ivory);
    let at=label(88,151,digits(load64(p+GOLD),1),16,0,0,gold);
    label(at+5,151,"gold",13,0,0,ivory);
    meter(27,165,148,load64(p+XP),100,0xffac86f4);
    label(201,151,"B   Shop",14,0,0,ivory);
    if load64(p+POINTS) {
        label(201,174,digits(load64(p+POINTS),1),13,0,0,cyan);
        label(218,174,"unspent",12,0,0,cyan);
    }
    let i=1;
    while i<=2 {
        let q=tower(i);let text="TOWER";
        if !living(q) {q=nexus(i);text="CORE";}
        let c=cyan;let x=sw/2-105;
        if i!=team(p) {c=red;x=sw/2+105;}
        center(x,34,text,11,0,1,c);
        center(x,60,digits(health(q),1),19,0,0,ivory);
        i=i+1;
    }
    timer(sw/2+2,63,10800-tick);
    if !living(p) {
        panel(sw/2-105,171,210,40,ink);
        label(sw/2-76,198,"RESPAWN",16,1,1,ivory);
        label(sw/2+50,198,digits((actor_respawn(seat(p))+59)/60,1),20,0,0,gold);
    }
}
fn dungeon_status() {
    let p=self();
    gradient(0,128,337,60,0xe90d1020,0x65100a1f);
    label(26,151,"LV",13,0,1,gold);label(53,151,digits(load64(p+LEVEL),1),16,0,1,ivory);
    let at=label(88,151,digits(load64(p+GOLD),1),16,0,0,gold);
    label(at+5,151,"gold",13,0,0,ivory);
    meter(27,165,148,load64(p+XP),100,0xffac86f4);
    label(201,151,"B   Shrine",14,0,0,ivory);
    if load64(p+POINTS) {
        label(201,174,digits(load64(p+POINTS),1),13,0,0,cyan);
        label(218,174,"unspent",12,0,0,cyan);
    }
}
fn store_ui() {
    let p=self();let x=sw/2;let y=sh/2;
    panel(x-360,y-204,720,408,0xf5100d22);
    let title="NEXUS MARKET";if rules==DUNGEON {title="DUNGEON SHRINE";}
    center(x,y-151,title,29,1,2,ivory);flourish(x,y-128,242);
    let a=x-306;let b=x+18;
    label(a,y-94,"SPELLS",14,0,2,gold);label(a+119,y-94,digits(load64(p+POINTS),1),15,0,1,cyan);
    label(a+142,y-94,"points",13,0,0,muted);
    label(b,y-94,"ITEMS",14,0,2,gold);
    right_label(b+209,y-94,digits(load64(p+GOLD),1),15,gold);label(b+216,y-94,"gold",13,0,0,muted);
    let i=1;
    while i<=5 {
        let top=y-51+(i-1)*35;let n=i+5;let c=gold;
        if price(n)>load64(p+GOLD) {c=muted;}
        gem(a+6,top-5,13,14,0xff483652);center(a+6,top,digits(i,1),14,0,0,ivory);
        label(a+37,top,name_of(load64(bag(p,i))),15,0,0,pale);
        let j=0;
        while j<3 {
            let on=0xff4a3e68;
            if j<skill_rank(p,i) {on=cyan;}
            gem(a+188+j*20,top-5,6,9,on);j=j+1;
        }
        gem(b+6,top-5,13,14,0xff483652);center(b+6,top,digits(n%10,1),14,0,0,ivory);
        let item_name=name_of(wares(n));
        if rules==DUNGEON && n==9 {item_name="Mend +40 HP";}
        label(b+37,top,item_name,15,0,0,pale);right_label(b+246,top,digits(price(n),1),16,c);
        i=i+1;
    }
    center(x,y+142,"1 - 5   Upgrade a spell       6 - 0   Buy an item",14,0,1,gold);
    center(x,y+173,"The match continues. Press B to close.",13,0,0,muted);
    if load64(p+TOAST) {toast(y+242,load64(p+MESSAGE),gold);}
}

fn seat_label(x,y,i,size,c) {
    return label(label(x,y,"P",size,0,0,c),y,digits(i+1,1),size,0,0,c);
}
fn party_badge() {
    let x=sw-92;let y=174;
    if sw<1000 {y=278;}
    panel(x-72,y-17,144,31,ink);
    seat_label(x-59,y+4,local_id,13,cyan);
    if room_host {right_label(x+56,y+4,"HOST",12,ivory);}
    else {
        let c=ivory;if latency>120 {c=gold;}
        right_label(x+30,y+4,digits(latency,1),13,c);right_label(x+56,y+4,"ms",12,c);
        if server_idle()>600 {toast(190,"Waiting for host",gold);}
    }
}
// Keep the combat controls nearby while Tab shows the live roster.
fn party_board() {
    let x=sw/2;let y=sh/2;
    rect(0,0,sw,sh,0x62120323);panel(x-411,y-239,822,478,0xf5100d22);
    label(x-362,y-180,mode_name(rules),25,1,1,ivory);
    if rules==DUNGEON {
        let at=label(x-216,y-180,"FLOOR",15,0,2,gold);
        label(at+8,y-180,digits(dungeon_floor,1),18,0,0,ivory);
    }
    label(x+114,y-180,"Controls",24,1,1,ivory);
    rect(x-362,y-156,724,1,gold);
    label(x-355,y-125,"PLAYER",12,0,1,muted);
    label(x-184,y-125,"BUILD",12,0,1,muted);
    label(x-82,y-125,"STATUS",12,0,1,muted);
    right_label(x+44,y-125,"KILLS",12,muted);
    let i=0;
    while i<humans {
        let line=y-94+i*29;let p=actor(i);let c=cyan;let state_text="ALIVE";
        if hostile(p,self()) {c=red;}
        if !living(p) {state_text="DOWN";}
        if !player_present(i) {
            state_text="LEFT";if rules==ROYALE || rules==MOBA || rules==CTF {state_text="BOT";}
        }
        if i==local_id {
            rect(x-365,line-19,426,26,0xff342a46);rect(x-365,line-19,3,26,gold);
        }
        let name=room_name(i);let nc=ivory;
        if i==local_id {nc=gold;if !load8(name) {name="YOU";}}
        seat_label(x-355,line,i,14,c);label(x-311,line,name,13,0,0,nc);
        label(x-184,line,build_name(player_build(i)),13,0,1,ivory);
        label(x-82,line,state_text,12,0,1,c);right_label(x+44,line,digits(load64(p+KILLS),1),14,ivory);
        i=i+1;
    }
    let a=x+114;
    guide_row(a,y-107,"WASD","Move");guide_row(a,y-76,"MOUSE","Aim");
    guide_row(a,y-45,"L / R / MID","Use ability");guide_row(a,y-14,"1 - 0","Select slot");
    guide_row(a,y+17,"Q","Parry or guard");guide_row(a,y+48,"F / SHIFT","Dash or sprint");
    guide_row(a,y+79,"SPACE","Jump");guide_row(a,y+110,"E / G","Take or drop");
    guide_row(a,y+141,"X / R","Flask or reload");
    center(x,y+207,party_hint(),13,0,1,muted);
}
