// Visual pose controls in local millimetres and millidegrees. Everything
// is sampled from the fixed-tick strike, never from time since the last
// render. A dropped frame, replay or second camera cannot change a hit.
global hip_drive=0;
global hip_shift=0;
global knee_bend=0;
global chest_lean=0;
global chest_roll=0;
global lead_step=0;
global stance_width=0;
global boot_lift=0;
global cape_turn=0;
global follow=0;
global body_turn=0;
// Fraction through a confirmed tick. Captures and tests default to the
// endpoint. The interactive display samples between ticks at refresh rate.
global pose_phase=1000;
fn strike_phase(id) {
    // Show immediate contact on the same frame as the flash and damage.
    if actor_recoil(id) || actor_hits_a(id) || actor_hits_b(id) {return 1000;}
    return pose_phase;
}
fn strike_time(id) {
    return actor_frame(id)*1000-actor_rollback(id)-(1000-strike_phase(id));
}

// Include the sample immediately before each damaging sweep. When stopped
// by cover, retain the exact fractional contact and rebound in the sim.
fn striking(id) {
    let f=actor_frame(id);
    if actor_recoil(id) {return 1;}
    if actor_form(id)==6 {return f>=4 && f<=13;}
    if actor_form(id)<=2 {return f>=3 && f<=9;}
    return f>=16 && f<=24;
}
fn drawn_blade(p) {
    let id=seat(p);
    let state=display_hand(p);
    if state {return state+T_BLADE;}
    if striking(id) && strike_phase(id)==1000 {return blade_at(id,0);}
    return idle_blades+id*blade_stride;
}
fn low_guard(t) {grip_key(t,-233,998,-469,-76,-13,82,-27);}
fn set_weapon_pose(p) {
    let id=seat(p);let k=ability(p);let form=actor_form(id);let f=actor_frame(id);
    let b=drawn_blade(p);
    if b!=idle_blades+id*blade_stride {return b;}
    let time=strike_time(id);
    if striking(id) && ((form<=2 && f>=4) || (form==6 && f>=5) || (form>=3 && f>=17)) {
        // The collision sweep linearly interpolates the same endpoints.
        // Apply its fraction to the whole affine transform, including the
        // grip, so both hands, the edge and its tip agree at any refresh rate.
        let current=blade_at(id,0);let previous=blade_at(id,1);
        let i=0;
        while i<blade_stride {
            store64(b+i,blend_thousand(load64(previous+i),load64(current+i),pose_phase));
            i=i+8;
        }
        return b;
    }
    swing_at(p,k,form,time);
    if !form {
        if parrying(p) {
            grip_key(ease_ticks(parrying(p),10),347,1145,-661,-67,26,32,-23);
        }else if actor_combo(id) && !guarding(p) {
            low_guard(ease_ticks(actor_combo(id)-9,15));
        }else if stunned(p) {
            grip_key(ease_ticks(stunned(p),12),527,914,-163,66,-12,52,22);
        }
    }else if form==1 && time>=10000 {
        // Keep the edge on the left through the combo interval. The next
        // rising cut can pick up from here without crossing the torso twice.
        swing_key(p,k,1,10);
        low_guard(pose_weight(time,10,8));
    }else if form==2 {
        if time<3000 {
            ready_key(1000,k);
            low_guard(load64(combo_entry+id*8));
            grip_key(pose_weight(time,0,3),-372,855,-315,-103,-18,-116,-37);
        }else if time>=10000 {
            swing_key(p,k,2,10);
            grip_key(pose_weight(time,10,4),498,1310,-225,74,63,18,24);
            ready_key(pose_weight(time,13,5),k);
        }
    }else if form>=3 && time>=25000 {
        // Pull the hilt in before lifting to guard. The overhead chop, wide
        // two-handed sweep and spear withdrawal have distinct return arcs.
        swing_key(p,k,form,25);
        let t=pose_weight(time,25,7);
        if form==3 {grip_key(t,196,879,-447,28,-15,33,-8);}
        if form==4 {grip_key(t,-193,948,-501,-68,12,108,-32);}
        if form==5 {grip_key(t,421,1007,-60,13,7,0,25);}
        ready_key(pose_weight(time,30,7),k);
    }
    return orient_blade(p,k,b);
}
fn weight_key(t,drive,shift,drop,lean,roll,step,width,lift,turn) {
    hip_drive=blend_thousand(hip_drive,drive,t);
    hip_shift=blend_thousand(hip_shift,shift,t);
    knee_bend=blend_thousand(knee_bend,drop,t);
    chest_lean=blend_thousand(chest_lean,lean*1000,t);
    chest_roll=blend_thousand(chest_roll,roll*1000,t);
    lead_step=blend_thousand(lead_step,step,t);
    stance_width=blend_thousand(stance_width,width,t);
    boot_lift=blend_thousand(boot_lift,lift,t);
    cape_turn=blend_thousand(cape_turn,turn*1000,t);
}
fn bow_raise(p) {
    if load64(p+CHARGE) {return ease_ticks(load64(p+CHARGE),12);}
    return ease_ticks(load64(p+CAST),12);
}
fn bow_pull(p) {return 199+ease_ticks(load64(p+CHARGE),60)*388/1000;}
// The ward gives first, then the shoulders and knees take the load. Use
// the original impulse even after the controller has stopped at a wall.
fn shield_time(p) {return (shield_ticks-load64(p+SHIELD_FLASH))*1000+pose_phase;}
fn shield_speed(p) {
    let v=p+SHIELD_PUSH;
    return render_root(dist2(game_x(v),game_z(v))+game_y(v)*game_y(v));
}
fn ward_flex(p) {
    if !load64(p+SHIELD_FLASH) {return 0;}
    let t=shield_time(p);
    return (pose_weight(t,-1,3)-pose_weight(t,2,9))*as_min(1000,shield_speed(p)*8)/1000;
}
fn brace(p) {
    let t=shield_time(p);let v=p+SHIELD_PUSH;
    let speed=shield_speed(p);
    if !speed {return 0;}
    let sn=render__sin(load64(p+YAW));let cs=render__cos(load64(p+YAW));
    let side=(game_x(v)*cs+game_z(v)*sn)/1000000;
    let front=(game_x(v)*sn-game_z(v)*cs)/1000000;
    let weight=(pose_weight(t,0,4)-pose_weight(t,4,shield_ticks-4))*as_min(1000,speed*8)/1000;
    weight_key(weight,front*123/speed,side*103/speed,183,front*14/speed,-side*17/speed,
        288,112,0,side*19/speed);
}
// A fast hit on the shoulders, a slower bend at the knees and a short
// recovery. Sum recent blows in world space before rotating into the pose.
// Opposite hits can cancel and a jet cannot bend a wizard beyond the limit.
fn flinch(p) {
    let c=reaction(p);let i=0;let x=0;let z=0;let sag=0;
    while i<hit_samples {
        let e=c+HIT_HISTORY+i*hit_stride;
        let dt=(impact_stamp()-load64(e))*1000+pose_phase;
        if load64(e) && dt>=0 && dt<19000 {
            let a=pose_weight(dt,0,3)-pose_weight(dt,3,8);
            let b=pose_weight(dt,6,6)-pose_weight(dt,12,7);
            let force=as_clamp(90+load64(e+24)*35,185,1000);
            let weight=(a-b*18/100)*force/1000;
            x=x+weight*load64(e+8)/1000;z=z+weight*load64(e+16)/1000;
            sag=sag+force*(pose_weight(dt,1,6)-pose_weight(dt,7,10))/1000;
        }
        i=i+1;
    }
    if !(x || z || sag) {return 0;}
    let yaw=load64(p+YAW);let cs=render__cos(yaw);let sn=render__sin(yaw);
    let side=(x*cs+z*sn)/1000000;let front=(x*sn-z*cs)/1000000;
    let norm=as_max(1000,render_root(dist2(front,side)));
    if actor_form(seat(p)) {norm=norm*3;}
    side=side*1000/norm;front=front*1000/norm;
    chest_lean=chest_lean+front*23;chest_roll=chest_roll-side*25;
    body_turn=body_turn+side*13+front*8;
    hip_shift=hip_shift+side*83/1000;hip_drive=hip_drive+front*92/1000;
    knee_bend=knee_bend+as_min(sag,1040)*145/1000;
    cape_turn=cape_turn-side*17;
}
fn transfer(p) {
    let id=seat(p);let form=actor_form(id);
    let time=strike_time(id);
    weight_key(1000,0,0,0,0,0,0,0,0,0);
    follow=0;body_turn=0;
    if load64(p+STANCE)==2 {return 0;}
    if form==1 || form==2 {
        // Coil on the back foot, land the lead foot just ahead of contact,
        // then let the shoulders and finally the cloth catch up.
        let s=1;
        if form==2 {
            s= -1;
            weight_key(load64(combo_entry+id*8),64,-53,91,5,6,171,47,0,7);
        }
        let wind=pose_weight(time,0,3);
        weight_key(wind,-74,76*s,94-19*s,-6,-10*s,87,73,91,-19*s);
        weight_key(pose_weight(time,3,3),191,37,177,17,5*s,348,84,0,32*s);
        weight_key(pose_weight(time,6,4),148,-72*s,125+53*s,12+7*s,13*s,348,84,0,51*s);
        weight_key(pose_weight(time,10,4),103,-68*s,117,6,9*s,247,57,51,24*s);
        let recover=pose_weight(time,13,5);
        if form==1 {weight_key(recover,64,-53,91,5,6,171,47,0,7);}
        else {weight_key(recover,0,0,0,0,0,0,0,0,0);}
        follow=wind;
        if form==2 {follow=blend_thousand(load64(combo_entry+id*8),1000,wind)-recover;}
    }else if form>=3 {
        let wind=pose_weight(time,0,14);
        if form==3 {
            weight_key(pose_weight(time,0,6),-53,-51,124,3,-7,63,54,0,-8);
            // Rise onto the planted foot under the hilt. Both hands
            // stay within reach, including the pause at full extension.
            weight_key(pose_weight(time,5,8),24,27,-37,-4,4,95,98,134,-13);
            weight_key(pose_weight(time,15,4),206,34,185,18,4,426,93,0,11);
            weight_key(pose_weight(time,18,5),255,64,281,29,8,426,93,0,22);
        }else if form==4 {
            weight_key(wind,-153,103,143,-8,-14,98,120,67,-40);
            weight_key(pose_weight(time,15,5),189,47,191,19,3,359,143,0,49);
            weight_key(pose_weight(time,20,5),146,-108,201,23,17,359,143,0,69);
        }else {
            weight_key(wind,-176,63,118,4,-9,74,88,48,-21);
            weight_key(pose_weight(time,15,6),274,29,202,25,4,488,83,0,32);
        }
        weight_key(pose_weight(time,25,6),91,0,138,9,-3,241,63,61,-5);
        let recover=pose_weight(time,30,7);
        weight_key(recover,0,0,0,0,0,0,0,0,0);
        follow=wind*(1000-recover)/1000;
    }else if guarding(p) || parrying(p) {
        weight_key(1000,-27,-34,86,7,5,158,66,0,-10);
        weight_key(ease_ticks(parrying(p),10),89,46,161,13,-8,234,103,0,-21);
        follow=1000;
    }else if actor_combo(id) {
        follow=ease_ticks(actor_combo(id)-9,15);
        weight_key(follow,64,-53,91,5,6,171,47,0,7);
    }else if ability(p)==BOW {
        let draw=bow_raise(p);
        weight_key(draw,-16,-15,49,-2,0,142,88,0,-12);
        body_turn= -41*draw;
    }else if actor_fire_ticks(id) {
        let gather=ease_ticks(actor_fire_ticks(id),fire_limit());
        weight_key(gather,-73,48,94,-6,-5,144,61,0,-17);
        body_turn=11*gather;
    }else if load64(p+CAST) && (ability(p)==CAST_FLAME || ability(p)==STAFF) {
        let cast=ease_ticks(load64(p+CAST),12);
        weight_key(cast,114,12,126,13,6,232,64,0,24);
        body_turn= -17*cast;
    }
    if load64(p+DASH_CD)>57 && !form {
        // Move into the dash vector in the character's local frame.
        let sn=render__sin(load64(p+YAW));let cs=render__cos(load64(p+YAW));
        let side=(load64(p+VX)*cs+load64(p+VZ)*sn)/1000000;
        let front=(load64(p+VX)*sn-load64(p+VZ)*cs)/1000000;
        let glide=ease_ticks(load64(p+DASH_CD)-57,13);
        weight_key(glide,front/3,side/3,157,front/16,-side/21,front/2,126,65,side/11);
    }
    let kick=actor_recoil(id);
    if kick {
        let fall=ease_ticks(kick-1,8);
        weight_key(ease_ticks(kick-1,3),-78,-57,155,-13,-10,lead_step,stance_width,0,-31);
        weight_key(fall,0,0,0,0,0,0,0,0,0);
        follow=follow*(1000-fall)/1000;
    }
    if load64(p+SHIELD_FLASH) && !form {brace(p);}
    if stunned(p) || (!impacts && load64(p+HURT)) {
        let hurt=as_max(stunned(p),load64(p+HURT));
        let reaction=ease_ticks(hurt,14);
        if form {reaction=reaction/3;}
        weight_key(reaction,-93,-41,101,-17,-12,116,77,0,-24);
    }else if impacts {flinch(p);}
    if load64(p+STANCE)==1 || !game_grounded(p) {
        knee_bend=knee_bend/3;lead_step=lead_step/2;boot_lift=0;
        hip_drive=hip_drive/2;chest_lean=chest_lean/2;chest_roll=chest_roll/2;
    }
}
