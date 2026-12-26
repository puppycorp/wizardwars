import "wizard.flex";
import "architecture.flex";
import "landscape.flex";
import "king-model.flex";
import "king-fx.flex";
import "breakage.flex";
import "frost.flex";
import "ctf-art.flex";
import "impact-art.flex";
import "injury-art.flex";

global cached_scenery= -1;
global floor_vertices=0;
global trail_start=0;
// In a heavily excavated sandbox the floor alone can split into 10,201
// boxes alongside 2,048 separate supports, grass, actors and effects.
global world_triangles=765760;

fn draw_leg_link(a,b,base,r,t,col) {
    let x=0;let y=0;let z=0;
    if base {x=game_x(base);y=game_y(base);z=game_z(base);}
    rod(game_x(a)-x,game_y(a)-y,game_z(a)-z,game_x(b)-x,game_y(b)-y,game_z(b)-z,r,t,5,col);
}
fn draw_leg(u,loose,col) {
    let base=0;let knee=leg_nodes+24;let foot=leg_nodes+48;
    let a=leg_nodes;let b=foot;let cut=leg_point(leg_nodes+72,u);
    let r=blend_thousand(64,46,u);
    if u>1000 {r=blend_thousand(55,7,u-1000);}
    if loose {
        base=leg_point(leg_nodes+96,1000+u/2);a=cut;
        if u<1000 {draw_leg_link(a,knee,base,r,46,col);a=knee;}
        draw_leg_link(a,b,base,as_min(55,r),7,col);
    }else {
        if u>1000 {
            draw_leg_link(a,knee,0,64,46,col);
            draw_leg_link(knee,cut,0,55,r,col);
        }else if u {draw_leg_link(a,cut,0,64,r,col);}
    }
    if u<2000 {
        let x=game_x(cut);let y=game_y(cut);let z=game_z(cut);
        if base {x=x-game_x(base);y=y-game_y(base);z=z-game_z(base);}
        jewel(x,y,z,r+3,r+3,0x098e1e6e);
    }
}
fn draw_spider(p) {
    basis(game_x(p),game_y(p),game_z(p),load64(p+YAW),0);
    let rag=0;let curl=0;
    if tumbling(p) {
        rag=sampled_rag(p);
        fall_basis(rag,game_ragdoll_yaw(ragdoll(seat(p))),rag,game_ragdoll_chest(rag));
        // Rotate around the abdomen. Fold the eight legs toward the
        // front and rear pairs of physical joints while in flight.
        let center=point(0,0,434,0);
        base_x=base_x+game_x(p)-2*game_x(center);
        base_y=base_y+game_y(p)+463-2*game_y(center);
        base_z=base_z+game_z(p)-2*game_z(center);
        curl=ease_ticks(wand_duration()-tumbling(p),6)*ease_ticks(tumbling(p)-1,10)/1000;
    }
    let col=0x08302047;
    if species(p)==CREEP {
        if team(p)==1 {col=0x082b75ca;}else {col=0x08d33a48;}
    }
    if load64(p+HURT)>10 {col=0x03ff8c4a;}
    let sev=load64(p+SEVERED);
    loft(0,177,170,155,201,0,510,132,425,453,9,col);
    loft(0,510,132,425,453,0,826,161,82,150,9,0x08603166);
    jewel(0,724,184,165,148,0x09d85d74);
    if !(sev&1) {jewel(0,409,-323,329,309,col);}
    else {jewel(0,409,-180,145,145,0x098e1e6e);}
    let s= -1;
    while s<=1 {
        if !(sev&1) {
            jewel(s*104,471,-566,61,72,0x03ff6241);
            rod(109*s,318,-538,116*s,119,-664,57,0,5,0x09fff0b0);
        }
        let i=0;
        while i<4 {
            let gait=spider_gait(p,s,i);if rag {gait=0;}
            leg_shape(s,i,gait);
            if rag {
                let pair=game_ragdoll_elbow(rag,s);if i>=2 {pair=game_ragdoll_knee(rag,s);}
                let limb=grip_local(rag_local,pair+24);
                let kick=render__sin((clock_fx*16700+i*87000+s*41000)%360000)/8000;
                store64(leg_nodes+56,blend_thousand(30,379+game_y(limb)/3+kick,curl));
                store64(leg_nodes+32,blend_thousand(645,699+kick/2,curl));
                store64(leg_nodes+48,s*blend_thousand(915,527+game_abs(game_x(limb))/3,curl));
            }
            draw_leg(leg_station(sev,spider_part(s,i)),0,col);
            i=i+1;
        }
        s=s+2;
    }
}
fn draw_gashes() {
    if !gashes {return 0;}
    let i=0;
    while i<gash_max {
        let g=gash_slot(i);let life=load64(g+72);
        if life>0 {
            let gx=game_x(g);let gy=game_y(g);let gz=game_z(g);
            let ax=load64(g+24);let ay=load64(g+32);let az=load64(g+40);
            let mat=load64(g+48);let hot=load64(g+56);let stab=load64(g+64);
            let col=0x31141114;
            if mat==WOOD {col=0x0a1c1008;}
            else if mat==ICE {col=0x0c88d8f0;}
            basis(gx,gy,gz,0,0);
            if stab {
                jewel(0,0,0,46,46,col);
                rod(-ax*95/1000000,-ay*95/1000000,-az*95/1000000,ax*95/1000000,ay*95/1000000,az*95/1000000,18,6,5,col);
            }else {
                let len=280;
                rod(-ax*len/1000000,-ay*len/1000000,-az*len/1000000,
                    ax*len/1000000,ay*len/1000000,az*len/1000000,22,22,5,col);
            }
            if hot && life>240 {
                let ember=80;if stab {ember=45;}
                rod(-ax*ember/1000000,12-ay*ember/1000000,-az*ember/1000000,
                    ax*ember/1000000,12+ay*ember/1000000,az*ember/1000000,10,10,4,0x03ff7224);
            }
        }
        i=i+1;
    }
}
fn draw_blood() {
    if !drops {return 0;}
    let i=0;
    while i<drop_max {
        let d=drop_slot(i);let life=load64(d+D_LIFE);
        if life {
            let x=game_x(d);let y=game_y(d);let z=game_z(d);
            let v=d+24;let r=load64(d+D_SIZE);let col=load64(d+D_COLOR);
            let dx=game_x(v);let dy=game_y(v);let dz=game_z(v);
            if r>0 {
                if col>>24==3 {r=as_max(1,r*as_min(5,life)/5);}
                let behind=1000-pose_phase;
                x=x-dx*behind/1000;y=y-dy*behind/1000;z=z-dz*behind/1000;
                basis(0,0,0,0,0);
                rod(x-dx,y-dy,z-dz,x,y,z,1,r,5,col);
                rod(x,y,z,x+dx/4,y+dy/4,z+dz/4,r,1,5,col);
            }else {
                r= -r*as_min(36,life)/36;
                if r>1 {
                    basis(x,y,z,angle_toward(dx,-dz),0);
                    let stretch=r*2+as_min(r*3,render_root(dist2(dx,dz))/2);
                    loft(0,0,0,r*2,stretch,0,2,0,0,0,8,col);
                    if r>=9 {loft(r,0,-stretch,r/2,r, r,2,-stretch,0,0,6,col);}
                }
            }
        }
        i=i+1;
    }
}
fn draw_wounds() {
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if living(p) && !load64(p+HIDDEN) {
            let kind=species(p);let imp=load64(p+IMPALE);
            if (imp&65535)>0 {
                let icol=0x09a61418;
                if kind==ZOMBIE {icol=0x094e821e;}
                else if kind==SPIDER || kind==CREEP {icol=0x096e1e94;}
                basis(game_x(p),game_y(p)+((imp>>24)&65535),game_z(p),load64(p+YAW),0);
                jewel(0,0,-240,56,56,icol);
            }
        }
        i=i+1;
    }
}
// Interpolate the pivot, including the changing height of the spinning piece.
fn piece_coord(s,axis) {
    let to=load64(s+axis);
    if axis==8 {to=to+load64(s+32)/2;}
    return blend_thousand(load64(s+S_PREV+axis),to,pose_phase);
}
fn piece_angle(s,axis) {
    let from=load64(s+S_PREV+24+axis);
    return from+angle_delta(load64(s+S_YAW+axis),from)*pose_phase/1000;
}
fn draw_severed_spiders() {
    if !severed {return 0;}
    let i=0;
    while i<severed_max {
        let s=severed_piece(i);let life=load64(s+120);
        if life>0 {
            let kind=load64(s+56);
            if kind==SPIDER || kind==CREEP {
                let part=load64(s+64)&255;
                let col=0x08302047;
                if kind==CREEP {col=0x08d33a48;}
                let fade=0;if life<24 {fade=(24-life)*6;}
                basis(piece_coord(s,0),piece_coord(s,8)-fade,piece_coord(s,16),piece_angle(s,0),piece_angle(s,8));
                if part==1 {
                    jewel(0,0,0,220,200,col);
                    jewel(0,0,80,105,105,0x098e1e6e);
                    let k= -1;
                    while k<=1 {
                        jewel(k*80,45,-190,46,52,0x03ff6241);
                        rod(85*k,-40,-165,92*k,-175,-245,42,0,5,0x09fff0b0);
                        k=k+2;
                    }
                }else {
                    let side=1;if part>=8 {side= -1;}
                    let profile=load64(s+S_PROFILE);
                    leg_shape(side,(part-4)%4,(profile>>11)-192);
                    draw_leg(profile&2047,1,col);
                }
            }
        }
        i=i+1;
    }
}
// Vertical strips follow the same flat centre and round wings used by
// projectile sweeps. Pack local UVs so the honeycomb spans the seams.
fn ward_face(parry) {
    let first=game_count(scene);let unit=section(48);
    let x=ward_radius;let y=0;let z= -ward_depth(x);let i=0;
    while i<24 {
        let u=load64(unit+i*16)*ward_radius/1000000;
        let h=load64(unit+i*16+8)*ward_radius/1000000;
        let f= -ward_depth(u);
        plane(x,y,z,u,h,f,u,-h,f,x,-y,z,0x1e000000);
        x=u;y=h;z=f;i=i+1;
    }
    // The sign of the central strip's width signals an open parry.
    let stripe=ward_flat*127/ward_radius;
    if !parry {stripe= -stripe;}
    let v=game_vertices(scene)+first*16;let end=game_vertices(scene)+game_count(scene)*16;
    while v<end {
        let dx=signed_short(v)*2-base_x;let dz=signed_short(v+4)*2-base_z;
        let side=(dx*yaw_cos+dz*yaw_sin)/1000000;
        store8(v+12,as_clamp(128+side*127/ward_radius,0,255));
        store8(v+13,as_clamp(128+(signed_short(v+2)*2-base_y)*127/ward_radius,0,255));
        store8(v+14,128+stripe);v=v+16;
    }
}
// Follow the bent face and clip the wave at its rim.
fn ward_wave(p,r,width) {
    let u=load64(p+WARD_U);let h=load64(p+WARD_H);
    let unit=section(48);let i=0;
    let x=u+r;let y=h;let ix=x-width;let iy=h;
    while i<48 {
        let cs=load64(unit+i*16);let sn=load64(unit+i*16+8);
        let a=u+r*cs/1000000;let b=h+r*sn/1000000;
        let c=u+(r-width)*cs/1000000;let d=h+(r-width)*sn/1000000;
        if dist2(x,y)<=ward_radius*ward_radius && dist2(a,b)<=ward_radius*ward_radius {
            plane(x,y,-ward_depth(x)-9,a,b,-ward_depth(a)-9,c,d,-ward_depth(c)-9,
                ix,iy,-ward_depth(ix)-9,0x03daffff);
        }
        x=a;y=b;ix=c;iy=d;i=i+1;
    }
}
fn draw_guard(p) {
    let guard=guarding(p);let parry=parrying(p);
    let flash=load64(p+SHIELD_FLASH);
    if !guard && !parry && !flash {return 0;}
    let c=0x0363cfff;
    if parry {c=0x03fffba7;}
    let x=game_x(p);let y=ward_height(p);let z=game_z(p);
    let v=p+SHIELD_PUSH;
    if flash {
        let give=ward_flex(p)*188/as_max(1,shield_speed(p));
        x=x+game_x(v)*give/1000;y=y+game_y(v)*give/1000;z=z+game_z(v)*give/1000;
    }
    basis(x,y,z,load64(p+YAW),0);
    if guard==2 {
        let first=game_count(scene);let i= -4;
        while i<6 {
            let a=i*15000;let b=a+15000;
            let ra=render__cos(a)*1410/1000000;let rb=render__cos(b)*1410/1000000;
            loft(0,render__sin(a)*1410/1000000,0,ra,ra,0,render__sin(b)*1410/1000000,0,rb,rb,24,0x1d000000);
            i=i+1;
        }
        spell_uv(first,0,0,0,1410);
        band(0,0,0,12,1416,1416,c);
    }else if guard || parry {ward_face(parry);}
    // A quick tap can use up the parry and release the guard in the same
    // tick. Let the ripple finish even when the shield itself has gone.
    if flash && shield_time(p)<12000 {
        let t=pose_weight(shield_time(p),0,12);
        let r=105+846*t/1000;
        let width=(1000-t)*as_min(56,12+shield_speed(p)/3)/1000;
        if !width {return 0;}
        if guard==2 {
            basis(x,y,z,angle_toward(-game_x(v),game_z(v)),
                angle_toward(game_y(v),render_root(dist2(game_x(v),game_z(v)))));
            halo(0,0,-render_root(1420*1420-r*r),r,r,width,0,0x03daffff);
        }else {ward_wave(p,r,width);}
    }
}
fn draw_tether(p) {
    let id=load64(p+GRAB);
    if !load64(p+ROPE) && !id {return 0;}
    basis(0,0,0,0,0);
    let x=game_x(p);let y=eye(p)-298;let z=game_z(p);
    let tx=load64(p+ANCHOR_X);let ty=load64(p+ANCHOR_Y);let tz=load64(p+ANCHOR_Z);
    let color=0x03ffcf69;
    if id {
        if ability(p)==STAFF {
            let g=grips+seat(p)*24;
            x=load64(g)*2;y=load64(g+8)*2;z=load64(g+16)*2;
            if !x && !y && !z {
                x=game_x(p)+load64(p+AIM_X)*360/1000000;
                y=eye(p)-210+load64(p+AIM_Y)*360/1000000;
                z=game_z(p)+load64(p+AIM_Z)*360/1000000;
            }
            color=0x0352ffb8;
        }else {color=0x03ef86ff;}
        if loose_handle(id) {
            let v=object_body(id);
            tx=piece_coord(v,0);ty=piece_coord(v,8);tz=piece_coord(v,16);
        }else if id>0 {let v=chunk(id-1);tx=game_x(v);ty=game_y(v)+129;tz=game_z(v);}
        else {let v=pickup(-id-1);tx=load64(v+48);ty=load64(v+64)+433;tz=load64(v+56);}
    }
    let sag=as_max(0,load64(p+LENGTH)-render_root(dist2(tx-x,tz-z)+(ty-y)*(ty-y)))/3+92;
    if id {sag=30;}
    draw_cable(x,y,z,tx,ty,tz,sag,color);
    if loose_handle(id) {
        let s=object_body(id);let size=load64(s+24)+92;
        if (load64(s+64)&255)==1 {size=size+63;}
        // Two moving tips wrap around the catch. A gap on each side keeps
        // the silhouette and the actual cut visible through the spell.
        basis(tx,ty,tz,load64(p+YAW),0);
        let side= -1;
        while side<=1 {
            let a=(clock_fx*5300)%360000;
            let u=0;let v=0;let w=0;let j=0;
            while j<=9 {
                let sn=render__sin(a)*size/1000000;let x0=side*render__cos(a)*size/1000000;
                let y0=side*sn/2;let z0=sn*9/10;
                if j {thread(u,v,w,x0,y0,z0,j+2,color);}
                if j==9 {jewel(x0,y0,z0,23,29,0x03fff5ff);}
                u=x0;v=y0;w=z0;j=j+1;a=a+12400;
            }
            side=side+2;
        }
    }
}
fn draw_pull(p) {
    let slot=load64(p+PULL_ITEM);
    if slot<1 || slot>loot_max {return 0;}
    let d=pickup(slot-1);
    if !load64(d) {return 0;}
    let tx=load64(d+48);let ty=load64(d+64)+380;let tz=load64(d+56);
    let g=grips+seat(p)*24;
    let x=load64(g)*2;let y=load64(g+8)*2;let z=load64(g+16)*2;
    if !x && !y && !z {
        x=game_x(p)+load64(p+AIM_X)*360/1000000;
        y=eye(p)-210+load64(p+AIM_Y)*360/1000000;
        z=game_z(p)+load64(p+AIM_Z)*360/1000000;
    }
    basis(0,0,0,0,0);
    draw_cable(x,y,z,tx,ty,tz,22,0x0366f0ff);
}
fn draw_cable(x,y,z,tx,ty,tz,sag,color) {
    let i=1;let a=x;let b=y;let c=z;
    while i<=12 {
        let u=x+(tx-x)*i/12;let v=y+(ty-y)*i/12-sag*i*(12-i)/36;let w=z+(tz-z)*i/12;
        thread(a,b,c,u,v,w,23,color);a=u;b=v;c=w;i=i+1;
    }
    jewel(tx,ty,tz,84,119,color);
}
fn draw_loot(d,i) {
    let k=load64(d);let x=load64(d+48);let z=load64(d+56);
    let dist=dist2(x-game_x(observed),z-game_z(observed));
    if dist>30000*30000 || overview || mode==MENU {return 0;}
    let a=(clock_fx*1200+i*21000)%360000;
    let col=0x03ffd079;
    if k>=TONIC {col=0x0371efc9;}
    if k==POTION || k==TONIC {col=0x035fd6ff;}
    if k==STAFF {col=0x03bd72ff;}
    if k==CROSSBOW {col=0x03ffd079;}
    let gy=0;
    if rules==DUNGEON {gy=ground_y(x,z);}
    if vault_upstairs {gy=load64(d+64);}
    let h=load64(d+64)+408+render__sin(a)/14700;
    basis(x,h,z,a,0);
    if load64(d+64)==gy {
        band(0,gy+21-h,0,23,368,368,col);
        band(0,gy+27-h,0,18,310,310,brass);
    }
    if dist>15400*15400 {jewel(0,0,0,105,182,col);return 0;}
    if k==POTION || k==TONIC {
        loft(0,-153,0,95,95,0,-13,0,145,145,8,col);
        loft(0,-13,0,145,145,0,108,0,64,64,8,0x0cb1deff);
        band(0,108,0,97,68,68,brass);
        jewel(0,198,0,62,47,leather);
    }else if k==CLOAK || k==PLATE {
        loft(0,-232,0,211,95,0,165,0,265,151,8,0x08675da5);
        loft(0,165,0,265,151,0,199,0,123,94,8,brass);
        jewel(0,65,152,45,91,col);
    }else if k==HELM {
        loft(0,-108,0,199,207,0,99,0,182,178,10,0x0998a5c8);
        loft(0,99,0,182,178,0,213,0,0,0,10,0x0998a5c8);
        band(0,-127,0,40,204,213,brass);jewel(0,32,202,43,52,col);
    }else if k==BOMB {jewel(0,-30,0,170,200,0x09a95a2e);band(0,140,0,53,78,78,brass);}
    else if k==BOW {
        rod(0,0,0,133,355,0,33,12,5,brass);rod(0,0,0,133,-355,0,33,12,5,brass);
        thread(133,-355,0,133,355,0,7,col);
    }else if k==CROSSBOW {
        rod(0,0,-240,0,0,220,28,22,6,0x2556341e);
        rod(-280,20,190,280,20,190,16,16,6,0x099ea8b8);
        thread(-280,20,190,0,20,-40,6,0x08d3b88c);
        thread(280,20,190,0,20,-40,6,0x08d3b88c);
        band(-48,8,-35,24,34,34,brass);
    }else if k==STAFF {wand_stick(-55,-73,0,130,180,0,0,0);}
    else if k==KATANA || k==METHUSELAH || k==SPEAR {
        rod(-235,-309,0,265,282,0,31,24,6,brass);
        rod(-92,-142,0,373,428,0,63,5,5,0x09b0e8ff);thread(-195,-60,0,31,-237,0,24,brass);
    }else {
        rod(-282,-47,0,193,32,0,124,91,5,0x09464d6b);
        rod(150,29,0,405,78,0,43,27,6,col);
        rod(-98,-39,0,-163,-227,0,64,49,6,brass);
    }
}
// Fast, tapered sparks leave the exact point of a hit. Their trajectories
// are functions of the impact age, so skipped frames never slow them down.
fn impact_streaks(p,age) {
    let x=load64(p+8);let y=load64(p+16);let z=load64(p+24);
    let col=0x03000000|load64(p+32);
    if age<5 {jewel(x,y,z,128-age*24,182-age*33,0x03fff3c2);}
    let i=0;
    while i<18 {
        let a=(137508*i+x+z)%360000;
        let speed=37+(i*61)%78;
        let u=render__sin(a)*speed/1000000;
        let v=(i*89)%173-65;
        let w=render__cos(a)*speed/1000000;
        let t=as_max(0,age-3+age/8);
        let size=as_max(2,17-age);
        let color=col;
        if i%4==0 {color=0x03fff1c7;}
        rod(x+u*t,y+v*t-4*t*t,z+w*t,x+u*age,y+v*age-4*age*age,z+w*age,1,size,4,color);
        i=i+1;
    }
}
fn flying_arrow(b) {
    let x=load64(b+8);let y=load64(b+16);let z=load64(b+24);
    let u=load64(b+32);let v=load64(b+40);let w=load64(b+48);
    let d=as_max(1,render_root(dist2(u,w)+v*v));
    if load64(b+KIND)==CROSSBOW {
        u=u*680/d;v=v*680/d;w=w*680/d;
        rod(x-u,y-v,z-w,x-u/8,y-v/8,z-w/8,14,12,7,0x2556341e);
        rod(x-u/6,y-v/6,z-w/6,x,y,z,42,0,6,0x09d6e5ec);
        band(x-u/6,y-v/6,z-w/6,24,18,18,brass);
        rod(x-u,y-v,z-w,x-u*4/5,y-v*4/5,z-w*4/5,32,12,4,0x08d44f38);
    }else {
        u=u*957/d;v=v*957/d;w=w*957/d;
        rod(x-u,y-v,z-w,x-u/10,y-v/10,z-w/10,10,9,7,0x0ab97939);
        rod(x-u/7,y-v/7,z-w/7,x,y,z,35,0,6,0x09d6e5ec);
        rod(x-u,y-v,z-w,x-u*5/6,y-v*5/6,z-w*5/6,29,9,4,0x08bc4b39);
    }
}
fn projectiles() {
    basis(0,0,0,0,0);
    let i=0;
    while i<shot_max {
        let b=bolt(i);
        if load64(b) && (load64(b+KIND)==BOW || load64(b+KIND)==CROSSBOW) {flying_arrow(b);}
        else if load64(b) && load64(b+KIND)==FROST {frost_bolt(b);}
        else if load64(b) && load64(b+KIND)==FROST_JET {freezing_spray(b,i);}
        else if load64(b) && (load64(b+KIND)==STAFF || load64(b+KIND)==WAND_BOLT || load64(b+KIND)==LEVITATE) {stun_bolt(b);}
        else if load64(b) {
            let x=load64(b+8);let y=load64(b+16);let z=load64(b+24);
            let k=load64(b+KIND);let c=0x03000000|bolt_color(k);
            let r=79;
            if k==CAST_FLAME {r=fire_size(load64(b+FIRE_POWER));}
            if k==FLAME_JET {r=138;}
            if k==PULSE || k==REPLAY {r=32;}
            let dx=load64(b+32);let dy=load64(b+40);let dz=load64(b+48);
            if k==PULSE || k==ARC || k==REPLAY {
                let d=as_max(1,render_root(dist2(dx,dz)+dy*dy));
                let len=1350;let ro=38;
                if k==ARC {len=1050;ro=48;}
                let tx=x-dx*len/d;let ty=y-dy*len/d;let tz=z-dz*len/d;
                rod(x,y,z,tx,ty,tz,ro,ro*2/3,6,c);
                rod(x,y,z,tx,ty,tz,ro*45/100,ro*3/10,5,0x03ffffff);
                jewel(x,y,z,ro+6,ro+6,0x03fff6d6);
            }else if k==CAST_FLAME || k==FLAME_JET {
                fire_in_flight(i,x,y,z,dx,dy,dz,r);
            }else {
                rod(x,y,z,x-dx*2,y-dy*2,z-dz*2,r,3,7,c);
                jewel(x,y,z,r+6,r+7,0x03fff2a1);
                let j=0;
                while j<7 && r>=74 {
                    let a=(j*128000+clock_fx*6900)%360000;
                    let tx=x-dx*j/3+render__sin(a)*r/840000;
                    let ty=y-dy*j/3+render__cos(a)*r/840000;
                    let tz=z-dz*j/3+render__cos(a)*r/910000;
                    jewel(tx,ty,tz,r/(2+j),r/(2+j),c);j=j+1;
                }
            }
        }
        i=i+1;
    }
    i=0;
    while i<explosion_max {blast_fx(explosion(i));i=i+1;}
    i=0;
    while i<32 {
        let p=spark(i);let life=spark_life(p);let age=17-life;
        if life && load64(p+32)==frost_shatter {frost_shards(p,age);}
        else if life && (load64(p+32)&0x04000000) {
            if load64(p+32)!=frost_steam {frost_splinters(p,age,load64(p+32));}
        }else if life && (load64(p+32)&0x01000000) {
            impact_streaks(p,age);
        }else if life && !contact_glints(p) {
            let j=0;
            while j<15 {
                let x=load64(p+8)+age*render__sin(j*137500)/18000;
                let z=load64(p+24)+age*render__cos(j*137500)/18000;
                let y=load64(p+16)+age*((j*19)%120-30)-age*age*3;
                jewel(x,y,z,47-age*2,101-age*5,0x03000000|load64(p+32));j=j+1;
            }
        }
        i=i+1;
    }
}
// Inverse of point() on the ground. Leave enough room in the two UV
// bytes for diagonally oriented attacks clipped to axis-aligned tiles.
fn mark_uv(v,x,z,r) {
    x=x-base_x;z=z-base_z;
    store8(v+13,128+(x*yaw_cos+z*yaw_sin)*85/(r*1000000));
    store8(v+14,128+(z*yaw_cos-x*yaw_sin)*85/(r*1000000));
}
fn mark_tile(x,z,u,w,a,b,c,d,r,col) {
    if x>=u || z>=w {return 0;}
    let n=game_count(scene);
    game_quad(scene,x/2,(a+24)/2,z/2,x/2,(b+24)/2,w/2,u/2,(c+24)/2,w/2,u/2,(d+24)/2,z/2,col);
    if game_count(scene)==n+6 {
        let v=game_vertices(scene)+n*16;
        mark_uv(v,x,z,r);mark_uv(v+16,x,w,r);mark_uv(v+32,u,w,r);
        mark_uv(v+48,x,z,r);mark_uv(v+64,u,w,r);mark_uv(v+80,u,z,r);
    }
}
// Share the high corner of adjacent patches across each riser. The
// warning bends over the lip and still uses the attack's exact XZ circle.
fn mark_slope(x,z,r,col) {
    let span=250;
    let row=(z-r+50500)/span*span-50500;
    let left=(x-r+50500)/span*span-50500;
    while row<z+r {
        let a=footing(left,row,span);let b=footing(left,row+span,span);
        let ix=left;
        while ix<x+r {
            let c=footing(ix+span,row+span,span);let d=footing(ix+span,row,span);
            mark_tile(as_max(ix,x-r),as_max(row,z-r),as_min(ix+span,x+r),as_min(row+span,z+r),a,b,c,d,r,col);
            a=d;b=c;ix=ix+span;
        }
        row=row+span;
    }
}
fn attack_mark(x,y,z,r,heading,style,age,impact) {
    let elapsed=age-impact;
    if elapsed>14 {return 0;}
    let tag=19+style;let strength=age*255/impact;
    if elapsed>=0 {tag=tag+2;strength=255-elapsed*17;}
    basis(x,y+24,z,heading,0);
    let col=(tag<<24)|(strength<<16);
    if !crater_cells || y>0 {
        mark_tile(x-r,z-r,x+r,z+r,y,y,y,y,r,col);
    }else if paver_count {
        mark_slope(x,z,r,col);
    }else {
        let i=0;
        while i<terrain_tiles {
            let tile=solids+16+i*48;let h=load64(tile+32);
            mark_tile(as_max(game_x(tile),x-r),as_max(game_z(tile),z-r),
                as_min(load64(tile+24),x+r),as_min(load64(tile+40),z+r),h,h,h,h,r,col);
            i=i+1;
        }
    }
}
// In the local square -Z is forward, just as in in_orc_attack.
// The ring closes on the boundary on the exact tick damage is resolved.
fn orc_mark(p) {
    let id=seat(p);let age=actor_windup(id);
    if !age {return 0;}
    let style=actor_heavy(id);let impact=orc_impact_tick(style);
    let elapsed=age-impact;
    if elapsed>14 {return 0;}
    attack_mark(orc_center_x(p,style),game_y(p),orc_center_z(p,style),orc_radius(style),
        load64(p+YAW),style,age,impact);
    if style==1 && elapsed>=0 {
        let j=0;
        while j<10 {
            let a=j*137500;
            let d=280+elapsed*(58+j*3);
            let h=elapsed*(99+j*5)-elapsed*elapsed*9;
            if h>0 {
                let px=render__sin(a)*d/1000000;let pz=render__cos(a)*d/1000000;
                jewel(px,h,pz,72-elapsed*3,97-elapsed*4,0x183f3345);
            }
            j=j+1;
        }
    }
}
// Catmull-Rom interpolation through the sampled tip and midpoint. Each
// strip carries its age and the two local coordinates across the cut.
fn trail_curve(v,age,newest,oldest,t,phase) {
    let c=load64(v);let b=load64(v+blade_stride);
    let a=b+b-c;let d=c+c-b;
    if age<oldest {a=load64(v+blade_stride*2);}
    if age>newest {d=load64(v-blade_stride);}
    if !age {
        // A partial interval keeps its predecessor's tangent. Shortening
        // both sides removes a kink as the tip enters a new segment.
        a=blend_thousand(b,a,phase);c=blend_thousand(b,c,phase);
        d=c+c-b;
    }
    return b+t*(64*(c-a)+t*(8*(2*a-5*b+4*c-d)+t*(3*b-a-3*c+d)))/1024;
}
fn blade_trail(p) {
    let id=seat(p);let f=actor_frame(id);let k=ability(p);
    let state=display_hand(p);
    if k==STAFF {
        if !state || (load64(state+T_SPEED)<24 && !load64(p+WAND_FLICK)) {return 0;}
    }else if !sword(k) || actor_recoil(id)>1 {return 0;}
    if p==observed && hide_body && !first_person && !vr_mode {return 0;}
    let tag=0;
    if k==METHUSELAH {tag=0x55000000;}
    else if k==STAFF && load64(p+WAND_FLICK)>=4 && load64(p+WAND_FLICK_POWER)>=2 {tag=0x55000000;}
    if state {
        let count=load64(state+T_COUNT);
        if count<2 || (k!=STAFF && load64(state+T_SPEED)<30 && !f) {return 0;}
        let history=state+T_HISTORY;let age=count-2;
        let px=0;let py=0;let pz=0;
        while age>=0 {
            let a=history+(age+1)*48;let b=history+age*48;
            let x0=load64(a);let y0=load64(a+8);let z0=load64(a+16);
            let u0=load64(a+24);let h0=load64(a+32);let w0=load64(a+40);
            let x1=load64(b);let y1=load64(b+8);let z1=load64(b+16);
            let u1=load64(b+24);let h1=load64(b+32);let w1=load64(b+40);
            let x=x0;let y=y0;let z=z0;let u=u0;let h=h0;let w=w0;
            let t=1;
            while t<=4 {
                let tx=x0+(x1-x0)*t/4;let ty=y0+(y1-y0)*t/4;let tz=z0+(z1-z0)*t/4;
                let tu=u0+(u1-u0)*t/4;let th=h0+(h1-h0)*t/4;let tw=w0+(w1-w0)*t/4;
                let fade=as_clamp(220-age*52+t*10,32,248);
                let base=game_count(scene);
                game_quad(scene,x/2,y/2,z/2,u/2,h/2,w/2,tu/2,th/2,tw/2,tx/2,ty/2,tz/2,tag|(fade<<16));
                encode_uv(base);
                let nx=(h-y)*(tw-w)-(w-z)*(th-h);
                let ny=(w-z)*(tu-u)-(u-x)*(tw-w);
                let nz=(u-x)*(th-h)-(h-y)*(tu-u);
                let d=as_max(1,render_root(nx*nx+ny*ny+nz*nz));
                let r=13+(fade+8)/6;
                nx=nx*r/d;ny=ny*r/d;nz=nz*r/d;
                if age==count-2 && t==1 {px=nx;py=ny;pz=nz;}
                base=game_count(scene);
                game_quad(scene,(u-px)/2,(h-py)/2,(w-pz)/2,(u+px)/2,(h+py)/2,(w+pz)/2,
                    (tu+nx)/2,(th+ny)/2,(tw+nz)/2,(tu-nx)/2,(th-ny)/2,(tw-nz)/2,tag|0xaa000000|(fade<<16));
                encode_uv(base);
                px=nx;py=ny;pz=nz;
                x=tx;y=ty;z=tz;u=tu;h=th;w=tw;t=t+1;
            }
            age=age-1;
        }
        return 0;
    }
    if !f {return 0;}
    let first=4;let last=9;
    if actor_form(id)>2 {first=17;last=24;}
    if actor_form(id)==6 {first=5;last=13;}
    let newest=as_max(0,f-last);let oldest=as_min(blade_history-2,f-first);
    let phase=strike_phase(id);
    let age=oldest;
    let px=0;let py=0;let pz=0;
    while age>=newest {
        let v=blade_at(id,age)+B_MID;
        let a=v+blade_stride;let b=a+24;
        let x=game_x(a);let y=game_y(a);let z=game_z(a);
        let u=game_x(b);let h=game_y(b);let w=game_z(b);
        let t=1;
        while t<=8 {
            let tx=trail_curve(v,age,newest,oldest,t,phase);
            let ty=trail_curve(v+8,age,newest,oldest,t,phase);
            let tz=trail_curve(v+16,age,newest,oldest,t,phase);
            let tu=trail_curve(v+24,age,newest,oldest,t,phase);
            let th=trail_curve(v+32,age,newest,oldest,t,phase);
            let tw=trail_curve(v+40,age,newest,oldest,t,phase);
            let fade=192-age*64+(t-1)*8;
            let base=game_count(scene);
            game_quad(scene,x/2,y/2,z/2,u/2,h/2,w/2,tu/2,th/2,tw/2,tx/2,ty/2,tz/2,tag|(fade<<16));
            encode_uv(base);
            // A second narrow strip perpendicular to the blade catches
            // edge-on views. Join the strips at the previous sample normal.
            let nx=(h-y)*(tw-w)-(w-z)*(th-h);
            let ny=(w-z)*(tu-u)-(u-x)*(tw-w);
            let nz=(u-x)*(th-h)-(h-y)*(tu-u);
            let d=as_max(1,render_root(nx*nx+ny*ny+nz*nz));
            let r=13+(fade+8)/6;
            nx=nx*r/d;ny=ny*r/d;nz=nz*r/d;
            if age==oldest && t==1 {px=nx;py=ny;pz=nz;}
            base=game_count(scene);
            game_quad(scene,(u-px)/2,(h-py)/2,(w-pz)/2,(u+px)/2,(h+py)/2,(w+pz)/2,
                (tu+nx)/2,(th+ny)/2,(tw+nz)/2,(tu-nx)/2,(th-ny)/2,(tw-nz)/2,tag|0xaa000000|(fade<<16));
            encode_uv(base);
            px=nx;py=ny;pz=nz;
            x=tx;y=ty;z=tz;u=tu;h=th;w=tw;t=t+1;
        }
        age=age-1;
    }
}
fn draw_dungeon_walls() {
    let b=dungeon_bound;
    let wall=0x0246404a;let trim=0x02645a62;
    stone(-b-1000,-2400,-b-1000,-b,11000,b+1000,wall);
    stone(b,-2400,-b-1000,b+1000,11000,b+1000,wall);
    stone(-b,-2400,-b-1000,b,11000,-b,wall);
    stone(-b,-2400,b,b,11000,b+1000,wall);
    stone(-b-1100,3200,-b-1100,b+1100,3600,-b+120,trim);
    stone(-b-1100,3200,b-120,-b+1100,3600,b+1100,trim);
    stone(-b-1100,3200,-b-1100,-b+120,3600,b+1100,trim);
    stone(b-120,3200,-b-1100,b+1100,3600,b+1100,trim);
    let side= -1;
    while side<=1 {
        let edge=side*(b+120);
        let i= -18000;
        while i<=18000 {
            column(i,edge,-2400,13400,620,0x02554e58);
            column(edge,i,-2400,13400,620,0x02554e58);
            column(i,edge,3300,340,720,trim);
            column(edge,i,3300,340,720,trim);
            lantern(i,edge-side*480,3640);
            lantern(edge-side*480,i,3640);
            i=i+9000;
        }
        side=side+2;
    }
}
fn draw_dungeon_gate() {
    let gz=dungeon_gate_z;
    let gy=ground_y(0,gz);
    let tag=0x07000000;
    if dungeon_cleared {tag=0x07ff0000;}
    decal(0,gz,3500,tag);
    basis(0,gy,gz,0,0);
    let s= -1;
    while s<=1 {
        column(s*2600,gz-2100,gy,4200,520,0x02554e58);
        column(s*2600,gz-2100,gy+4200,240,620,0x02766a70);
        s=s+2;
    }
    stone(-3200,gy+4200,gz-2620,3200,gy+4900,gz-1580,0x0246404a);
    stone(-2050,gy,gz-2300,2050,gy+180,gz-1700,0x02645a62);
    if !dungeon_cleared {
        let y=gy+1200;
        while y<=gy+3200 {
            stone(-2080,y,gz-2160,2080,y+150,gz-2040,0x03ff9638);
            y=y+1000;
        }
    }else {
        basis(0,gy,gz,clock_fx*1300%360000,0);
        let h=2490;
        if dist2(game_x(observed),gz-game_z(observed))<4100*4100 {h=4900;}
        jewel(0,h,0,403,955,0x0666ffef);
        thread(0,h-768,0,0,13400,0,51,0x037bffe3);
        band(0,h-1089,0,27,461,461,brass);
    }
}
// Reveal the galleries once a wizard climbs up. Spectators can lock the
// cutaway to either level without changing simulation or replay state.
fn vault_upper_view() {
    if !vault_upstairs {return 0;}
    if overview || replay_cam==REPLAY_CAM_GOD {return 1;}
    if replay_floor {return replay_floor==2;}
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if living(p) && species(p)==WIZARD && game_y(p)>=vault_deck_y-500 {return 1;}
        i=i+1;
    }
    return 0;
}
// Distinct negative keys for the two cutaways avoid invalidating bot paths.
fn scenery_key() {
    if indoor_arena() && camera_y>=vault_height {return -2-2*scenery_revision-vault_upper_view();}
    return scenery_revision;
}
fn build_arena() {
    store64(scene,0);
    let i=0;
    while i<terrain_tiles {
        let floor=solids+16+i*48;
        let col=0x01685e78;
        if load64(floor+32)<0 && rules!=DUNGEON {col=0x183f3345;}
        let x0=game_x(floor);let z0=game_z(floor);
        let x1=load64(floor+24);let z1=load64(floor+40);
        if rules==DUNGEON || indoor_arena() {
            let cap=dungeon_bound+1000;
            if indoor_arena() {cap=vault_bound;}
            x0=as_max(x0,-cap);x1=as_min(x1,cap);
            if indoor_arena() {cap=vault_depth;}
            z0=as_max(z0,-cap);z1=as_min(z1,cap);
        }
        if arena_id==MINISTRY {
            let z_start=as_max(-47,(z0+50500)/1000-50);
            let z_stop=as_min(47,(z1+50499)/1000-50);
            let iz=z_start;
            while iz<=z_stop {
                let hx=ministry_half_x(iz);
                let iz_end=iz;
                while iz_end<z_stop && ministry_half_x(iz_end+1)==hx {iz_end=iz_end+1;}
                if hx>=0 {
                    let lx=as_max(x0,-(hx*1000+500));
                    let rx=as_min(x1,hx*1000+500);
                    let lz=as_max(z0,iz*1000-500);
                    let rz=as_min(z1,iz_end*1000+500);
                    if lx<rx && lz<rz {stone(lx,game_y(floor),lz,rx,load64(floor+32),rz,col);}
                }
                iz=iz_end+1;
            }
        }else if x0<x1 && z0<z1 {
            stone(x0,game_y(floor),z0,x1,load64(floor+32),z1,col);
        }
        i=i+1;
    }
    if paver_count && !cut_mesh {cut_mesh=fracture_mesher();}
    i=0;
    while i<paver_count {
        let id=load64(pavers+i*8);let x=cell_x(id);let z=cell_z(id);
        let y= -ledge*load8(terrain+id);
        let skin=0x01685e78;
        if y< -ledge && rules!=DUNGEON {skin=0x183f3345;}
        fracture_mesh(scene,cut_mesh,paver_mask(id),x-500,y,z-500,x+500,y+ledge,z+500,2,
            skin,0x31524448,0x31997862);
        i=i+1;
    }
    if arena_id==VAULT {vault_floor();}
    if arena_id==MINISTRY {ministry_floor();}
    floor_vertices=game_count(scene);draw_fractures();
    if vault_upstairs {vault_stair_art();}
    i=0;
    let cutaway=scenery_key()<0;
    let limit=2000;
    if cutaway && vault_upper_view() {limit=limit+vault_deck_y;}
    while i<piece_count {
        let c=piece(i);
        if !cutaway || cy(c)<limit {draw_piece(c);}
        i=i+1;
    }
    if rules==DUNGEON {draw_dungeon_walls();}
    else if arena_id==VAULT {vault_walls(cutaway);}
    else if arena_id==MINISTRY {ministry_walls(cutaway);}
    else {ground_cover();}
    game_scene_mark(scene);
    cached_scenery=scenery_key();
    return game_scene_ok(scene);
}
fn effects() {
    game_scene_reset(scene);
    if frost_palms {bytes_fill(frost_palms,0,max_fighters*32);}
    if cached_scenery!=scenery_key() {require(build_arena(),"Arena geometry exceeded its limits");}
    collapse_art();
    draw_debris();
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        if showing(p) {
            let start=game_count(scene);
            if species(p)==WIZARD {frost_wizard(p);}
            let kind=species(p);
            if kind==SPIDER || kind==CREEP {draw_spider(p);}
            if kind==CORE || kind==TOWER {draw_fort(p);}
            if (ice_physics && chill(p)) || fall_coating(p) {frost_vertices(p,start);}
        }
        i=i+1;
    }
    draw_impact_pieces();
    if has_king() {draw_king();}
    if arena_id==MINISTRY {ministry_memos();}
    let casters=game_count(scene);
    // Let overhead and free replay cameras look through the roof.
    if arena_id==VAULT && camera_y<vault_height {vault_roof();}
    if arena_id==MINISTRY && camera_y<vault_height {ministry_roof();}
    if (first_person || vr_mode) && hide_body && observed && living(observed) &&
        !load64(observed+HIDDEN) && species(observed)==WIZARD && !tumbling(observed) {
        let start=game_count(scene);
        wizard_viewmodel(observed);
        if ice_physics && chill(observed) {frost_vertices(observed,start);}
    }
    basis(0,0,0,0,0);i=0;
    while i<piece_count {
        if load8(piece(i)+4) {burning_fx(piece(i));}
        i=i+1;
    }
    i=0;
    while i<max_fighters {
        let p=actor(i);
        if living(p) && !load64(p+HIDDEN) {
            if vault_upstairs && game_grounded(p) {decal_at(game_x(p),game_y(p),game_z(p),854,0x04000000);}
            else if game_y(p)<=500 {decal(game_x(p),game_z(p),854,0x04000000);}
            else if game_y(p)>2200 {decal(game_x(p),game_z(p),1100,0x07000000);}
            draw_guard(p);draw_tether(p);draw_pull(p);magic_fx(p);
            if species(p)==TROLL {orc_mark(p);}
        }
        i=i+1;
    }
    basis(0,0,0,0,0);
    i=0;
    while i<humans {
        let a=cord(actor(i));let b=a+40;
        if load64(a+80) {
            draw_cable(load64(a),load64(a+8),load64(a+16),load64(b),load64(b+8),load64(b+16),115,0x03ffe777);
            jewel(load64(a),load64(a+8),load64(a+16),84,119,0x03ffe777);
        }
        i=i+1;
    }
    i=0;
    while i<loot_max {if load64(pickup(i)) {draw_loot(pickup(i),i);}i=i+1;}
    if rules==ESCAPE {
        let x=rune_x(mission);let z=rune_z(mission);
        if mission==1 {
            let s= -1;
            while s<=1 {
                if load8(site(13+s*2,1,-1))==ICE {
                    basis(x+s*2000,2210,-1000,0,0);jewel(0,0,0,112,219,0x03ffcc65);
                    halo(0,0,0,265,265,24,0,0x03ffcc65);
                }
                s=s+2;
            }
        }
        beacon(x,z,3270);
    }
    if rules==CAMPAIGN && chapter==2 {
        if gate_open() {beacon(0,-14500,3800);}
        else {
            let sign= -1;
            while sign<=1 {
                if gate_locked(sign) {
                    basis(2000*sign,1800,-3440,0,0);
                    halo(0,0,0,462,462,39,0,0x03ffb645);jewel(0,0,0,162,362,0x03fff56a);
                }
                sign=sign+2;
            }
        }
    }
    projectiles();fall_effects();
    if has_king() {king_fx();}
    if rules==DUNGEON {draw_dungeon_gate();}
    if rules==CTF {draw_ctf();}
    draw_gashes();draw_blood();draw_wounds();draw_severed_spiders();
    // Draw the translucent strips last, over the complete opaque depth.
    trail_start=game_count(scene);dust_clouds();blast_clouds();fall_clouds();i=0;
    while i<max_fighters {
        let p=actor(i);
        if living(p) && frozen(p) && !ice_physics {frost_shell(p);}
        if living(p) && species(p)==WIZARD && !load64(p+HIDDEN) && !tumbling(p) {blade_trail(p);}
        i=i+1;
    }
    if ice_physics {frost_clouds();}
    smoke_boxes();fire_boxes();
    return casters;
}
fn magic_fx(p) {
    let time=load64(p+SEA_TIME);
    if time {
        let r=as_min(7700,(96-time)*323);
        let y=load64(p+SEA_Y);let h=as_min(render_root(time*95)*24,230+r/2);
        let strength=as_min(255,time*11);
        fire_volume(load64(p+SEA_X),y+h,load64(p+SEA_Z),r*11/10,h,
            0x06000000|((seat(p)*41&255)<<16)|(strength<<8));
        let i=0;
        while i<36 {
            let a=i*10000;let d=r*(7+(i*19)%9)/15;
            let x=load64(p+SEA_X)+render__cos(a)*d/1000000;
            let z=load64(p+SEA_Z)+render__sin(a)*d/1000000;
            let ember=(clock_fx*36+i*77)%1500;
            column(x,z,y+h/2+ember,28,8,0x03ffbc48);
            i=i+1;
        }
    }
    if load64(p+CHANNEL)==FLIGHT {
        basis(game_x(p),game_y(p),game_z(p),load64(p+YAW),0);
        let i=0;
        while i<12 {
            let a=(clock_fx*7300+i*30000)%360000;
            let x=render__sin(a)/3300;let z=render__cos(a)/3300;
            let back=(i*101+clock_fx*63)%1300;
            rod(x,-back/3,z+back,x*3/2,-232-back/3,z+back+400,24,1,4,0x0395faff);i=i+1;
        }
    }
    if frozen(p) {
        if !ice_physics {return frost_crystals(p);}
        return 0;
    }
    if tumbling(p) {return stun_sparks(p);}
    if load64(p+ARC_HEAT)>5 || (stunned(p) && !load64(p+IMPALE) && !load64(p+SEVERED)) {
        basis(game_x(p),eye(p)+238,game_z(p),0,0);
        let i=0;
        while i<7 {
            let a=(clock_fx*6300+i*51428)%360000;
            let x=render__sin(a)/2200;let z=render__cos(a)/2200;
            if stunned(p) {jewel(x,140,z,41,90,0x03ffe699);}
            else {
                let t=(i+clock_fx/3)%7*195;
                thread(x,-t,z,x/2,-t-247,z/2,15,0x035afcff);
            }
            i=i+1;
        }
    }
    let flick=load64(p+WAND_FLICK);
    if ability(p)==STAFF && flick {
        let cx=game_x(p)+load64(p+AIM_X)*700/1000000;
        let cy=eye(p)-160+load64(p+AIM_Y)*700/1000000;
        let cz=game_z(p)+load64(p+AIM_Z)*700/1000000;
        let yaw=load64(p+YAW);let pitch=load64(p+PITCH);
        if display_hand(p) {
            let b=drawn_blade(p);
            cx=game_x(b+B_TIP);cy=game_y(b+B_TIP);cz=game_z(b+B_TIP);
            let ax=game_x(b+B_AXIS);let ay=game_y(b+B_AXIS);let az=game_z(b+B_AXIS);
            let ah=as_max(1,render_root(dist2(ax,az)));
            yaw=angle_toward(ax,-az);pitch=angle_toward(ay,ah);
        }
        let outer=0x0372d8ff;let inner=0x03bd72ff;
        if flick>=4 && load64(p+WAND_FLICK_POWER)>=2 {outer=0x03ffe36b;inner=0x03bd72ff;}
        let r=135+flick*18;
        basis(cx,cy,cz,yaw,-pitch);
        halo(0,0,0,r,r,16,0,outer);
        let a=0;
        while a<4 {
            let th=(flick*32000+a*90000)%360000;
            let nx=(flick*32000+a*90000+55000)%360000;
            rod(render__cos(th)*(r+22)/1000000,render__sin(th)*(r+22)/1000000,0,
                render__cos(nx)*(r+22)/1000000,render__sin(nx)*(r+22)/1000000,0,10,4,5,inner);
            a=a+1;
        }
    }
    if load64(p+LEV_TARGET) {
        let tid=actor_resolve(load64(p+LEV_TARGET));
        if tid>=0 {
            let tq=actor(tid);
            if living(tq) && load64(tq+LEVITATING)>0 {
                let g=grips+seat(p)*24;
                let gx=load64(g)*2;let gy=load64(g+8)*2;let gz=load64(g+16)*2;
                if !gx && !gy && !gz {
                    gx=game_x(p)+load64(p+AIM_X)*360/1000000;
                    gy=eye(p)-210+load64(p+AIM_Y)*360/1000000;
                    gz=game_z(p)+load64(p+AIM_Z)*360/1000000;
                }
                basis(0,0,0,0,0);
                thread(gx,gy,gz,game_x(tq),game_y(tq)+load64(tq+32)/2,game_z(tq),12,0x0352ffb8);
            }
        }
    }
    if load64(p+LEVITATING)>0 {
        let ang=(clock_fx*5400)%360000;
        let hr=as_max(420,load64(p+24)+190);
        basis(game_x(p),game_y(p)+60,game_z(p),ang,90000);
        halo(0,0,0,hr,hr,22,0,0x0352ffb8);
        basis(game_x(p),game_y(p)+load64(p+32)/2,game_z(p),(360000-ang)%360000,90000);
        halo(0,0,0,hr+90,hr+90,16,0,0x03ffe078);
        basis(game_x(p),game_y(p),game_z(p),0,0);
        let mi=0;
        while mi<6 {
            let ma=(clock_fx*6200+mi*60000)%360000;
            let my=(clock_fx*28+mi*290)%as_max(600,load64(p+32));
            let mc=0x0352ffb8;if mi%2 {mc=0x03ffe078;}
            jewel(render__cos(ma)*(hr+30)/1000000,my,render__sin(ma)*(hr+30)/1000000,26,38,mc);
            mi=mi+1;
        }
    }
}
fn draw_fort(p) {
    let core=species(p)==CORE;let col=0x0366ecff;let pigment=0x0653bff9;
    if team(p)==2 {col=0x03ff6b45;pigment=0x06ff595c;}
    let x=game_x(p);let z=game_z(p);let y=game_y(p);
    let r=990;if core {r=1310;}
    basis(x,y,z,0,0);
    loft(0,0,0,r,r,0,278,0,r-120,r-120,8,0x02584c68);
    band(0,275,0,85,r-106,r-106,brass);
    loft(0,360,0,r-160,r-160,0,510,0,r-228,r-228,8,0x09655f82);
    loft(0,510,0,r-228,r-228,0,541,0,0,0,8,0x09473961);
    let i=0;
    while i<6 {
        let a=i*60000;
        let u=render__sin(a)*(r-295)/1000000;let w=render__cos(a)*(r-295)/1000000;
        loft(u,388,w,181,181,u,1570,w,124,124,6,0x094a415d);
        band(u,1479,w,91,145,145,brass);
        loft(u,1568,w,130,130,u,2087,w,0,0,6,col);
        i=i+1;
    }
    let h=2480+render__sin(clock_fx*1850%360000)/6400;
    basis(x,y+h,z,clock_fx*760%360000,0);
    jewel(0,0,0,r*65/100,r+350,pigment);
    band(0,-201,0,64,r*59/100,r*59/100,brass);
    band(0,141,0,64,r*59/100,r*59/100,brass);
    halo(0,0,0,r+113,r+599,38,0,col);
    if core && living(tower(team(p))) {
        basis(x,y+1870,z,0,0);
        loft(0,-1830,0,1570,1570,0,1940,0,1510,1510,20,0x1098eeff);
        loft(0,1940,0,1510,1510,0,2930,0,0,0,20,0x1098eeff);
    }
}
fn beacon(x,z,radius) {
    decal(x,z,radius,0x07000000);
    basis(x,0,z,clock_fx*1300%360000,0);
    let h=2490;
    if dist2(x-game_x(observed),z-game_z(observed))<4100*4100 {h=4900;}
    jewel(0,h,0,403,955,0x0666ffef);
    thread(0,h-768,0,0,13400,0,51,0x037bffe3);
    band(0,h-1089,0,27,461,461,brass);
}
