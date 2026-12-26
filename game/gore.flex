import "motion.flex";
import "loose.flex";

// Deterministic severed limbs, collapsing corpses and world cut gashes.
global severed_max=24;
// Slots below severed_max belong to monsters. The rest can hold all
// seventeen pieces from each of the ten player seats, plus spare slots.
// The first 120 bytes use the standard prop motion and ownership offsets.
global loose_max=200;
global severed_bytes=336;
global S_YAW=288;
global S_PITCH=296;
global S_ROLL=304;
global S_SPIN=312;
global S_SEAT=320;
global S_BORN=328;
global S_PROFILE=128;
global S_OWNER=136;
global S_AXIS=144;
global S_PREV=168;
global S_MARK=216;
global severed=0;
global severed_next=0;

// Airborne drops leave marks at the first floor they hit. Hot metal
// shares the same trajectories but extinguishes on contact.
// The fixed pool and local hashes never advance the gameplay random stream.
global drops=0;
global drop_max=240;
global drop_bytes=72;
global drop_next=0;
global D_LIFE=48;
global D_SIZE=56;
global D_COLOR=64;

global corpse_max=12;
global corpse_bytes=152;
global CORPSE_MARK=80;
global corpses=0;
global corpse_next=0;

// Latest surface wound, in the skinned mesh's pose at entry. The owner
// includes the generation. Pieces retain a copy when the seat is reused.
global skin_marks=0;
global mark_bytes=72;

global gash_max=32;
global gash_bytes=96;
global gashes=0;
global gash_next=0;

fn skin_mark(p) {return skin_marks+seat(p)*mark_bytes;}
fn active_mark(p) {
    let m=skin_mark(p);
    if load64(m)==actor_address(seat(p)) {return m;}
    return 0;
}
fn copy_mark(dst,p) {
    let m=active_mark(p);
    if m {bytes_copy(dst,m,mark_bytes);}
}

fn drop_slot(i) {return drops+i*drop_bytes;}
fn severed_piece(i) {return severed+i*severed_bytes;}
fn corpse_slot(i) {return corpses+i*corpse_bytes;}
fn gash_slot(i) {return gashes+i*gash_bytes;}
fn gore_reset() {
    if skin_marks {bytes_fill(skin_marks,0,max_fighters*mark_bytes);}
    if severed {bytes_fill(severed,0,loose_max*severed_bytes);}
    if corpses {bytes_fill(corpses,0,corpse_max*corpse_bytes);}
    if gashes {bytes_fill(gashes,0,gash_max*gash_bytes);}
    if drops {bytes_fill(drops,0,drop_max*drop_bytes);}
    severed_next=0;ice_next=severed_max;corpse_next=0;gash_next=0;drop_next=0;
}
fn gore_init() {
    skin_marks=alloc(max_fighters*mark_bytes);
    drops=alloc(drop_max*drop_bytes);
    severed=alloc(loose_max*severed_bytes);
    corpses=alloc(corpse_max*corpse_bytes);
    gashes=alloc(gash_max*gash_bytes);
    gore_reset();
}
fn blood_color(kind,bright) {
    if kind==ZOMBIE {if bright {return 0x09579119;}return 0x0933510e;}
    if kind==SPIDER || kind==CREEP {if bright {return 0x09a532bb;}return 0x0945106b;}
    if bright {return 0x09c51613;}
    return 0x0973060b;
}
fn blood_spray(x,y,z,kind,vx,vy,vz,count) {
    if !drops {return 0;}
    let speed=as_max(1,render_root(dist2(vx,vz)+vy*vy));
    let salt=fracture_hash(x*17+y*23+z*109+tick*713+kind);
    let i=0;
    while i<count {
        let d=drop_slot(drop_next);drop_next=(drop_next+1)%drop_max;
        let h=fracture_hash(salt+i*137);let k=fracture_hash(h);
        let push=as_min(125,speed)*((h&63)+22)/100;
        let spread=29;let up=21;
        if count<=4 {push=push/2;spread=12;up=5;}
        // Fine mist travels with the edge. A few heavier drops fall
        // close to the wound and one in six kicks back at the entry.
        if i%6==5 {push= -push/3;}
        let size=4+k%8;
        if i%5==0 {size=size+4;push=push*2/3;}
        game_vector(d,x+(k>>8)%25-12,y+(k>>14)%25-12,z+(k>>20)%25-12);
        game_vector(d+24,vx*push/speed+((h>>6)%201-100)*spread/100,
            vy*push/speed+up+((h>>14)%201-100)*spread/70,
            vz*push/speed+((h>>22)%201-100)*spread/100);
        store64(d+D_LIFE,220+h%80);store64(d+D_SIZE,size);
        store64(d+D_COLOR,blood_color(kind,i%3==0));
        i=i+1;
    }
}
// A small fan of sparks kicks back off the entry side. A glancing scrape
// must not obscure the nick, or look like a parry or a through-cut.
fn metal_flecks(x,y,z,v) {
    let speed=as_max(1,render_root(dist2(game_x(v),game_z(v))+game_y(v)*game_y(v)));
    let i=0;
    while i<6 {
        let d=drop_slot(drop_next);drop_next=(drop_next+1)%drop_max;
        let h=fracture_hash(x*17+y*23+z*109+tick*713+i*137);
        let kick=24+h%44;
        game_vector(d,x,y,z);
        game_vector(d+24,-game_x(v)*kick/speed+(h>>7)%49-24,
            -game_y(v)*kick/speed+(h>>13)%84-22,-game_z(v)*kick/speed+(h>>20)%77-38);
        store64(d+D_LIFE,6+h%5);store64(d+D_SIZE,4+h%3);
        let color=0x03ff973c;if i<2 {color=0x03ffe5ab;}
        store64(d+D_COLOR,color);
        i=i+1;
    }
}
// Return the top of paving or a block directly underneath the drop.
// A block that disappears takes its stain with it.
fn blood_floor(x,y,z) {
    let floor=ground_y(x,z);
    if y<0 || y>=7200 {return floor;}
    let h=as_min(6,y/1000);let idx=world_cell(x,z);
    let c=grid+32+(h*10201+idx)*8;
    if load8(c) && load8(c)!=WATER {return (h+1)*1000;}
    return floor;
}
fn blood_tick() {
    let i=0;
    while i<drop_max {
        let d=drop_slot(i);let life=load64(d+D_LIFE);
        if life>0 {
            let r=load64(d+D_SIZE);let v=d+24;
            if r>0 {
                let x=game_x(d)+game_x(v);let y=game_y(d)+game_y(v);let z=game_z(d)+game_z(v);
                if game_abs(x)>49499 || game_abs(z)>49499 {life=1;}
                else {
                    let floor=blood_floor(x,y,z);
                    if y<=floor {
                        // A vertical face absorbs the droplet.
                        if floor>game_y(d)+18 || load64(d+D_COLOR)>>24==3 {life=1;}
                        y=floor+5;store64(d+D_SIZE,-r);
                    }else {
                        game_vector(v,game_x(v)*98/100,game_y(v)-3,game_z(v)*98/100);
                    }
                    game_vector(d,x,y,z);
                }
            }else if blood_floor(game_x(d),game_y(d)-6,game_z(d))+5!=game_y(d) {life=1;}
            store64(d+D_LIFE,life-1);
        }
        i=i+1;
    }
}
// A loose arm rotates around the midpoint of the cut and the fist. The
// height of that capsule changes as it rotates. Sweep its lower end, then
// settle the long axis horizontally on a resting contact.
fn piece_height(s,pitch,roll) {
    let v=s+S_AXIS;
    let y=(game_y(v)*render__cos(pitch)+game_z(v)*render__sin(pitch))/1000000;
    return load64(s+24)+game_abs((game_x(v)*render__sin(roll)+y*render__cos(roll))/1000000);
}
fn piece_previous(s) {
    game_vector(s+S_PREV,game_x(s),game_y(s)+load64(s+32)/2,game_z(s));
    bytes_copy(s+S_PREV+24,s+S_YAW,24);
}
fn spawn_severed(q,part,dance,profile,pivot,v) {
    if !severed {return 0;}
    let kind=species(q);let yaw=load64(q+YAW);
    let s=allocate_loose(q,0);
    copy_mark(s+S_MARK,q);
    store64(s+S_PROFILE,profile);store64(s+S_OWNER,actor_address(seat(q)));
    let x=game_x(pivot);let y=game_y(pivot);let z=game_z(pivot);
    let r=182;
    if part==2 || part==3 {
        let fist=hit_point(8+(part-2)*4);
        let dx=game_x(fist)-x;let dz=game_z(fist)-z;
        let cs=render__cos(yaw);let sn=render__sin(yaw);
        game_vector(s+S_AXIS,(dx*cs+dz*sn)/1000000,game_y(fist)-y,(dz*cs-dx*sn)/1000000);
        r=148;if (profile&2047)<520 {r=183;}
    }else if part>3 {
        let foot=leg_nodes+48;let mid=leg_nodes+96;
        game_vector(s+S_AXIS,game_x(foot)-game_x(mid),game_y(foot)-game_y(mid),game_z(foot)-game_z(mid));
        r=30;
    }
    if kind==ZOMBIE {r=r*79/100;}
    store64(s+24,r);
    let lift=piece_height(s,0,0);
    // Transfer momentum at the contact station. Limit the impulse from
    // a very fast scripted swing without changing its direction.
    let speed=as_max(1,render_root(dist2(game_x(v),game_z(v))+game_y(v)*game_y(v)));
    let impulse=as_min(84,speed/3);
    let vx=game_x(v)*impulse/speed;let vy=29+game_y(v)*impulse/speed;let vz=game_z(v)*impulse/speed;
    let spin=as_clamp(impulse*130,3200,11000);
    if vx*render__cos(yaw)+vz*render__sin(yaw)<0 {spin= -spin;}
    game_place(s,x,as_max(ground_y(x,z),y-lift),z);
    store64(s+32,2*lift);store64(s+40,vy);
    store64(s+56,kind);store64(s+64,part|(dance<<8));
    store64(s+72,vx);store64(s+80,vz);
    store64(s+S_YAW,(yaw%360000+360000)%360000);
    store64(s+S_SPIN,spin);store64(s+120,360);piece_previous(s);
    return s;
}
fn settle_angle(angle,want) {
    let d=angle_delta(want,angle);
    if d>90000 {d=d-180000;}else if d< -90000 {d=d+180000;}
    if game_abs(d)>1500 {d=as_clamp(d/3,-12000,12000);}
    return (angle+d+360000)%360000;
}
// A forearm knocked inward meets the torso. Test the centre and both
// ends of the spinning piece against the animated hip-to-chest capsule.
// Only the loose piece receives the impulse. It can glance off the side
// of the body without passing straight through or pushing the live actor.
fn piece_deflect(s,pitch,roll,vx,vy,vz) {
    let owner=source_actor(load64(s+S_OWNER));
    if !owner || !living(owner) || tumbling(owner) {return 0;}
    if species(owner)==WIZARD {
        wizard_hit_point(owner,0,0,874,0);wizard_hit_point(owner,1,0,1338,0);
    }else {orc_joints(owner,orc_dance_frame(owner));}
    let hip=hit_point(0);let chest=hit_point(1);
    let ex=game_x(chest)-game_x(hip);let ey=game_y(chest)-game_y(hip);let ez=game_z(chest)-game_z(hip);
    let ee=as_max(1,ex*ex+ey*ey+ez*ez);
    let v=s+S_AXIS;let yaw=load64(s+S_YAW);
    let cp=render__cos(pitch);let sp=render__sin(pitch);
    let cr=render__cos(roll);let sr=render__sin(roll);
    let cs=render__cos(yaw);let sn=render__sin(yaw);
    let up=(game_y(v)*cp+game_z(v)*sp)/1000000;
    let back=(game_z(v)*cp-game_y(v)*sp)/1000000;
    let side=(game_x(v)*cr-up*sr)/1000000;
    let dx=(side*cs-back*sn)/1000000;
    let dy=(game_x(v)*sr+up*cr)/1000000;
    let dz=(side*sn+back*cs)/1000000;
    let radius=304;if species(owner)==ZOMBIE {radius=231;}
    if species(owner)==WIZARD {radius=193;}
    radius=radius+load64(s+24);
    let depth=0;let nx=0;let nz=0;let i= -1;
    while i<=1 {
        let x=game_x(s)+vx+dx*i-game_x(hip);
        let y=game_y(s)+load64(s+32)/2+vy+dy*i-game_y(hip);
        let z=game_z(s)+vz+dz*i-game_z(hip);
        let t=as_clamp((x*ex+y*ey+z*ez)*1000/ee,0,1000);
        x=x-ex*t/1000;y=y-ey*t/1000;z=z-ez*t/1000;
        let d=render_root(x*x+y*y+z*z);
        if d<radius-depth && game_abs(y)<radius*3/4 {
            let r=as_max(1,render_root(x*x+z*z));
            depth=radius-d;nx=x*1000/r;nz=z*1000/r;
        }
        i=i+1;
    }
    if !depth {return 0;}
    let inward=as_max(0,-(vx*nx+vz*nz)/1000);
    let impulse=inward*6/5+as_min(20,depth/3);
    store64(s+72,vx+nx*impulse/1000);store64(s+80,vz+nz*impulse/1000);
    if inward>12 {store64(s+S_SPIN,-load64(s+S_SPIN)*2/3);}
    return 1;
}
fn tumble_piece(s) {
    let spin=load64(s+S_SPIN);let pitch=load64(s+S_PITCH);let roll=load64(s+S_ROLL);
    let leg=(load64(s+64)&255)>3;
    let wizard=load64(s+56)==WIZARD;
    let ice=wizard && leg;
    let resting=game_grounded(s) && !load64(s+40);
    let vx=load64(s+72);let vz=load64(s+80);let vy=as_max(-180,load64(s+40)-3);
    if wizard {vy=as_max(-230,load64(s+40)-10);}
    if loose_enabled && load64(s+88)<0 {vy=as_min(185,load64(s+40)-load64(s+88));}
    let x=game_x(s);let z=game_z(s);
    piece_previous(s);
    if resting && load64(s+32)>2*load64(s+24) {
        let v=s+S_AXIS;
        if leg {pitch=settle_angle(pitch,angle_toward(-game_y(v),game_z(v)));}
        else {
            let y=(game_y(v)*render__cos(pitch)+game_z(v)*render__sin(pitch))/1000000;
            roll=settle_angle(roll,angle_toward(-y,game_x(v)));
        }
    }else if spin {
        pitch=(pitch+spin+360000)%360000;
        if !leg {roll=(roll+spin*7/10+360000)%360000;}
        store64(s+S_YAW,(load64(s+S_YAW)+spin/3+360000)%360000);
    }
    store64(s+S_PITCH,pitch);store64(s+S_ROLL,roll);
    let lift=piece_height(s,pitch,roll);
    let part=load64(s+64)&255;
    let fresh=load64(s+120)>318;if wizard {fresh=load64(s+120)>132;}
    if loose_enabled {fresh=impact_stamp()-load64(s+S_BORN)<42 && !load64(s+IMPACT_TIME);}
    if (part==2 || part==3) && fresh && !resting &&
       piece_deflect(s,pitch,roll,vx,vy,vz) {
        vx=load64(s+72);vz=load64(s+80);spin=load64(s+S_SPIN);
    }
    let dy=vy;
    if !resting {dy=dy+load64(s+32)/2-lift;}
    let nearby=solids;
    if ice {nearby=travel_region(s,vx,vz);}
    if game_sweep(s,nearby,0,vx)!=vx {vx= -vx/2;}
    if game_sweep(s,nearby,16,vz)!=vz {vz= -vz/2;}
    store64(s+32,2*lift);
    if game_sweep(s,nearby,8,dy)!=dy {
        if dy<0 && vy< -36 {
            vy= -vy*3/10;spin=spin*2/3;
            if ice {
                if part%5==0 && vy>25 {sfx_emit(SFX_ICE,game_x(s),game_y(s),game_z(s),338,1350,2,-1);}
            }else {
                blood_spray(game_x(s),game_y(s)+38,game_z(s),load64(s+56),vx,vy,vz,5);
                if wizard {sfx_emit(SFX_LAND,game_x(s),game_y(s),game_z(s),505,1200,3,-1);}
                else if range2(s,self())<144000000 {sounds=sounds|65536;}
            }
        }else {
            vy=0;
            if dy<0 {spin=0;}
        }
    }
    if loose_enabled && load64(s+IMPACT_TIME) && !result && !round_wait {
        // Use the movement left after the map sweep, including the change
        // in height as an arm rolls about its centre.
        let rx= -vx/3;let ry=as_max(38,vy/4);let rz= -vz/3;
        if impact(s,x,load64(s+S_PREV+8)-lift,z,rx,ry,rz) {
            vx=rx;vy=ry;vz=rz;spin= -spin/2;
            if ice {sfx_emit(SFX_ICE,game_x(s),game_y(s)+lift,game_z(s),900,1130,3,-1);}
        }
        countdown(s+IMPACT_TIME);
    }
    if game_y(s)>11000 {store64(s+8,11000);vy=0;}
    let drag=99;if game_grounded(s) {drag=78;}
    store64(s+40,vy);store64(s+72,vx*drag/100);store64(s+80,vz*drag/100);
    store64(s+S_SPIN,spin);
}
// Copy the actual moving skeleton into a separate solver slot. The pelvis
// follows a private swept controller, so a body can fall on steps and cover
// without locking its old fighter seat or applying gameplay impulses.
fn death_frame(q) {
    if tumbling(q) {return -1;}
    return orc_dance_frame(q);
}
fn corpse_rig(i) {return ragdoll(max_fighters+i);}
fn spawn_corpse(p,sever,dance,vx,vz) {
    if !corpses {return 0;}
    let c=corpse_slot(corpse_next);let r=corpse_rig(corpse_next);
    corpse_next=(corpse_next+1)%corpse_max;
    bytes_fill(c,0,corpse_bytes);
    copy_mark(c+CORPSE_MARK,p);
    let yaw=load64(p+YAW);let scale=rag_scale(p);
    if dance<0 {yaw=game_ragdoll_yaw(ragdoll(seat(p)));}
    require(game_ragdoll_spawn(r,game_x(p),game_y(p),game_z(p),yaw,scale),"Spawning a fallen orc");
    game_ragdoll_limbs(r,215,305,578,145,310,540);
    if dance<0 {
        // The dying actor releases its handle but keeps the last pose.
        bytes_copy(r,ragdoll(seat(p)),game_ragdoll_pose_bytes());
    }else {
        orc_joints(p,dance);
        bytes_copy(r,hit_point(0),24);
        bytes_copy(game_ragdoll_chest(r),hit_point(1),24);
        bytes_copy(game_ragdoll_head(r),hit_point(4),24);
        let side=1;let a=5;let l=13;
        while side>= -1 {
            bytes_copy(game_ragdoll_elbow(r,side),hit_point(a+1),24);
            bytes_copy(game_ragdoll_hand(r,side),hit_point(a+3),24);
            bytes_copy(game_ragdoll_knee(r,side),hit_point(l+1),48);
            side=side-2;a=a+4;l=l+3;
        }
    }
    let body=game_ragdoll_character(r);
    store64(body+32,scale*3/4);
    require(game_ragdoll_launch_spin(r,as_clamp(vx,-82,82),as_min(0,load64(p+40)),
        as_clamp(vz,-82,82),1450),"Launching a fallen orc");
    bytes_copy(c,p,24);
    store64(c+24,yaw);store64(c+32,species(p));store64(c+40,sever);
    store64(c+48,dance);store64(c+64,240);
    return c;
}
fn corpse_tick(c,i) {
    let age=load64(c+56)+1;
    store64(c+56,age);store64(c+64,load64(c+64)-1);
    let r=corpse_rig(i);let body=game_ragdoll_character(r);
    // Let the joints settle, then retain the final pose. Wake a resting
    // body if its support is destroyed.
    if age<=90 || !game_grounded(body) || load64(c+72)!=revision {
        store64(c+72,revision);
        let vy=load64(body+40);
        game_ragdoll_step(ragdolls,max_fighters+i,0);
        if (age==15 && game_grounded(body)) || (vy< -55 && game_grounded(body)) {
            if range2(body,self())<144000000 {sounds=sounds|65536;}
        }
    }else {
        // A sleeping skeleton must not replay its final motion every
        // time the headset interpolates another frame between ticks.
        bytes_copy(game_ragdoll_previous(r),r,game_ragdoll_pose_bytes());
    }
}
fn spawn_gash(x,y,z,axis,mat,hot,is_stab) {
    if !gashes {return 0;}
    let g=gash_slot(gash_next);
    gash_next=(gash_next+1)%gash_max;
    bytes_fill(g,0,gash_bytes);
    game_place(g,x,y,z);
    store64(g+24,load64(axis));store64(g+32,load64(axis+8));store64(g+40,load64(axis+16));
    store64(g+48,mat);store64(g+56,hot!=0);store64(g+64,is_stab!=0);store64(g+72,420);
    return g;
}
fn gore_tick() {
    blood_tick();
    let i=0;
    while i<max_fighters {
        let p=actor(i);
        let imp=load64(p+IMPALE);
        if living(p) {
            let t=imp&65535;
            if t>0 {
                if tick%4==0 {
                    let off_y=(imp>>24)&65535;
                    blood_spray(game_x(p)+render__sin(load64(p+YAW))/4000,game_y(p)+off_y,
                        game_z(p)-render__cos(load64(p+YAW))/4000,species(p),0,-28,0,2);
                }
                if t==1 {store64(p+IMPALE,0);}
                else {store64(p+IMPALE,imp-1);}
            }
        }else if imp {store64(p+IMPALE,0);}
        i=i+1;
    }
    if severed {
        i=0;
        while i<severed_max {
            let s=severed_piece(i);
            let life=load64(s+120);
            if life>0 && !load64(s+96) {
                store64(s+120,life-1);
                if life==1 && loose_enabled {forget_loose(s);}
                if life>1 {
                    tumble_piece(s);
                    if life>346 && tick%3==0 {
                        blood_spray(game_x(s),game_y(s)+load64(s+32)/2,game_z(s),load64(s+56),load64(s+72),-24,load64(s+80),2);
                    }
                    if life>330 && tick%4==0 {
                        let owner=source_actor(load64(s+S_OWNER));let part=load64(s+64)&255;
                        if owner && living(owner) && rag_brute(owner) && part>=2 && part<=3 &&
                            cut_profile(load64(owner+SEVERED),part)==(load64(s+S_PROFILE)&8388607) {
                            let anchor=wound_anchor(owner,orc_dance_frame(owner),part,load64(s+S_PROFILE));
                            blood_spray(game_x(anchor),game_y(anchor),game_z(anchor),species(owner),0,-46,0,2);
                        }
                    }
                }
            }
            i=i+1;
        }
    }
    if loose_enabled {step_wizard_pieces();loose_contacts();}
    if corpses {
        i=0;
        while i<corpse_max {
            let c=corpse_slot(i);
            let life=load64(c+64);
            if life>0 {corpse_tick(c,i);}
            i=i+1;
        }
    }
    if gashes {
        i=0;
        while i<gash_max {
            let g=gash_slot(i);
            let life=load64(g+72);
            if life>0 {store64(g+72,life-1);}
            i=i+1;
        }
    }
}
