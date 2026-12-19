// A realistic 270 mm tapered rowan wand (-50 mm pommel to +220 mm tip).
// All collars and the crystal follow the same line from grip to tip.
fn wand_piece(x,y,z,dx,dy,dz,a,b,r,t,col) {
    rod(x+dx*a/1000,y+dy*a/1000,z+dz*a/1000,
        x+dx*b/1000,y+dy*b/1000,z+dz*b/1000,r,t,9,col);
}
fn wand_stick(x,y,z,dx,dy,dz,flash,deflect) {
    wand_piece(x,y,z,dx,dy,dz,-195,805,10,6,0x2548281c);
    wand_piece(x,y,z,dx,dy,dz,-227,-170,6,13,brass);
    wand_piece(x,y,z,dx,dy,dz,-175,150,12,11,leather);
    wand_piece(x,y,z,dx,dy,dz,135,195,13,11,brass);
    wand_piece(x,y,z,dx,dy,dz,225,265,10,10,0x09ffd892);
    wand_piece(x,y,z,dx,dy,dz,560,615,8,7,brass);
    wand_piece(x,y,z,dx,dy,dz,765,825,7,12,brass);
    let base_col=0x038a45ff;let tip_col=0x03e3c2ff;
    if deflect>0 {base_col=0x034ed7ff;tip_col=0x03fff29d;}
    wand_piece(x,y,z,dx,dy,dz,815,920,7,15,base_col);
    wand_piece(x,y,z,dx,dy,dz,920,1000,15,2,tip_col);
    let glow=as_max(flash,deflect);
    if glow>0 {
        let u=x+dx;let v=y+dy;let w=z+dz;
        let size=11+glow/65;
        let core=0x03f9deff;let spoke=0x03bd72ff;
        if deflect>0 {core=0x03fff29d;spoke=0x0372d8ff;}
        jewel(u,v,w,size,size+3,core);
        let i=0;
        while i<6 {
            let a=i*60000+clock_fx*7340%360000;
            rod(u,v,w,u+render__cos(a)*glow/14000000,v+render__sin(a)*glow/14000000,
                w+render__cos(a*3)*glow/24000000,5,1,4,spoke);
            i=i+1;
        }
    }else {
        jewel(x+dx,y+dy,z+dz,16,18,0x03a45eff);
    }
}
fn wand_flick(p) {
    let cast=load64(p+CAST);
    if !cast {return 0;}
    return ease_ticks(cast*1000+1000-pose_phase,10500);
}
// Undo the robe's twist and casting lean at both ends of the wand. At
// full extension its crystal sits directly on the simulated shot ray.
fn wand_ray(p,range,side,drop) {
    let yaw=load64(p+YAW);
    game_vector(local_points,game_x(p)+(load64(p+AIM_X)*range+render__cos(yaw)*side)/1000000,
        eye(p)+load64(p+AIM_Y)*range/1000000-drop,
        game_z(p)+(load64(p+AIM_Z)*range+render__sin(yaw)*side)/1000000);
    return grip_local(local_points,local_points);
}
fn cast_wand(p,x,y,z) {
    let flash=as_clamp((load64(p+CAST)-7)*200,0,1000);
    let flick=load64(p+WAND_FLICK);
    let deflect=0;
    if flick>0 {
        deflect=as_clamp(flick*110,0,1000);
        if flick>=4 && load64(p+WAND_FLICK_POWER)>=2 {deflect=1000;}
    }
    if display_hand(p) {
        let b=drawn_blade(p);
        let tip=grip_local(local_points,b+B_TIP);
        wand_stick(x,y,z,game_x(tip)-x,game_y(tip)-y,game_z(tip)-z,flash,deflect);
        return 1;
    }
    let t=wand_flick(p);let aim=wand_ray(p,820,0,0);
    let ax=game_x(aim)-x;let ay=game_y(aim)-y;let az=game_z(aim)-z;
    let alen=as_max(1,render_root(dist2(ax,az)+ay*ay));
    let dx=blend_thousand(45,ax*220/alen,t);
    let dy=blend_thousand(185,ay*220/alen,t);
    let dz=blend_thousand(-110,az*220/alen,t);
    if flick>0 {
        let sweep=render__sin(flick*40000);
        dx=dx+sweep*110/1000000;dy=dy+sweep*65/1000000;
    }
    let len=as_max(1,render_root(dist2(dx,dz)+dy*dy));
    wand_stick(x,y,z,dx*220/len,dy*220/len,dz*220/len,flash,deflect);
}
// Two flickering filaments wind around the projectile's velocity, including
// after a parry. Clip the tail while the bolt is leaving the casting hand.
// Fast cyan-white WAND_BOLT shots render a tight helical streak that turns
// gold-white once reflected.
fn stun_bolt(b) {
    let x=load64(b+8);let y=load64(b+16);let z=load64(b+24);
    let dx=load64(b+32);let dy=load64(b+40);let dz=load64(b+48);
    let h=as_max(1,render_root(dist2(dx,dz)));let d=as_max(1,render_root(h*h+dy*dy));
    let t=1000-pose_phase;
    if load64(b+KIND)==WAND_BOLT {
        let flight=wand_bolt_life-load64(b);
        let end=flight*6-2;
        if load64(b+BOUNCES)>0 {
            let owner=bolt_owner(b);
            if owner {
                end=((x-game_x(owner))*dx+(y-eye(owner))*dy+(z-game_z(owner))*dz)*6/(d*d);
            }
        }
        if end>1 {
            x=x-dx*t/1000;y=y-dy*t/1000;z=z-dz*t/1000;
            end=end-t/166;
        }
        end=as_clamp(end,0,11);
        let streak=0x0372d8ff;let core=0x03e6fbff;let helix=0x03bd72ff;
        if load64(b+BOUNCES)>0 {streak=0x03ffc850;core=0x03ffe680;helix=0x03fff29d;}
        if end>0 {
            rod(x,y,z,x-dx*end/6,y-dy*end/6,z-dz*end/6,34,2,7,streak);
            let ax=x;let ay=y;let az=z;let j=1;
            while j<=end {
                let turn=(clock_fx*48000-t*48+j*82000)%360000;
                let r=as_min(70,j*24)*(15-j)/12;
                let u=render__sin(turn)*r/1000000;let v=render__cos(turn)*r/1000000;
                let xx=x-dx*j/6+(dz*u-dx*dy*v/d)/h;
                let yy=y-dy*j/6+h*v/d;
                let zz=z-dz*j/6-(dx*u+dz*dy*v/d)/h;
                rod(ax,ay,az,xx,yy,zz,as_max(3,14-j),as_max(2,10-j),5,helix);
                ax=xx;ay=yy;az=zz;j=j+1;
            }
        }
        jewel(x,y,z,52,52,core);
        return 0;
    }
    if load64(b+KIND)==LEVITATE {
        let flight=levitate_life-load64(b);
        let end=flight*5-4;
        if load64(b+BOUNCES)>0 {
            let owner=bolt_owner(b);
            if owner {
                end=((x-game_x(owner))*dx+(y-eye(owner))*dy+(z-game_z(owner))*dz)*5/(d*d);
            }
        }
        if end>1 {
            x=x-dx*t/1000;y=y-dy*t/1000;z=z-dz*t/1000;
            end=end-t/200;
        }
        end=as_clamp(end,0,12);
        let streak=0x0340f2a8;let core=0x03b8ffe0;
        if load64(b+BOUNCES)>0 {streak=0x03ffc850;core=0x03ffe680;}
        if end>0 {
            rod(x,y,z,x-dx*end/5,y-dy*end/5,z-dz*end/5,42,2,7,streak);
            let s= -1;
            while s<=1 {
                let fcol=0x03ffe078;if s>0 {fcol=0x0352ffb8;}
                let ax=x;let ay=y;let az=z;let j=1;
                while j<=end {
                    let turn=(clock_fx*36000-t*36+j*72000)%360000;
                    let r=as_min(110,j*42)*(17-j)/14;
                    let u=render__sin(turn)*r*s/1000000;let v=render__cos(turn)*r*s/1000000;
                    let xx=x-dx*j/5+(dz*u-dx*dy*v/d)/h;
                    let yy=y-dy*j/5+h*v/d;
                    let zz=z-dz*j/5-(dx*u+dz*dy*v/d)/h;
                    rod(ax,ay,az,xx,yy,zz,as_max(4,19-j),as_max(2,12-j),5,fcol);
                    ax=xx;ay=yy;az=zz;j=j+1;
                }
                s=s+2;
            }
        }
        jewel(x,y,z,72,78,core);
        return 0;
    }
    let flight=wand_life-load64(b);
    // The tip flash covers the first metre. A newly redirected bolt
    // starts at the parry, with no tail sticking through the defender.
    let end=flight*5-9;
    if load64(b+BOUNCES) {
        let owner=bolt_owner(b);
        if owner {
            end=((x-game_x(owner))*dx+(y-eye(owner))*dy+(z-game_z(owner))*dz)*5/(d*d);
        }
    }else if flight<2 {return 0;}
    if end>1 {
        x=x-dx*t/1000;y=y-dy*t/1000;z=z-dz*t/1000;
        end=end-t/200;
    }
    end=as_clamp(end,0,13);
    let s= -1;
    while s<=1 {
        let a=x;let f=y;let g=z;let j=1;
        while j<=end {
            let turn=(clock_fx*33600-t*33+j*65000+j*j*9200)%360000;
            let r=as_min(125,j*53)*(19-j)/15;
            let u=render__sin(turn)*r*s/1000000;let v=render__cos(turn)*r*s/1000000;
            let xx=x-dx*j/5+(dz*u-dx*dy*v/d)/h;
            let yy=y-dy*j/5+h*v/d;
            let zz=z-dz*j/5-(dx*u+dz*dy*v/d)/h;
            rod(a,f,g,xx,yy,zz,23-j,15-j,5,0x03bd72ff);
            a=xx;f=yy;g=zz;j=j+1;
        }
        s=s+2;
    }
    rod(x,y,z,x-dx*end/5,y-dy*end/5,z-dz*end/5,51,2,7,0x03985bff);
    jewel(x,y,z,89,116,0x03f9eaff);
}
// Short arcs between the actual limbs, then a thinning ring of motes
// above the head until control returns.
fn stun_sparks(p) {
    let r=sampled_rag(p);let left=tumbling(p);let elapsed=wand_duration()-left;
    basis(0,0,0,0,0);
    let head=game_ragdoll_head(r);
    let size=as_min(1000,left*110);
    let i=0;
    while i<5 {
        let a=(clock_fx*11500+i*72000)%360000;
        let x=game_x(head)+render__cos(a)*size/3000000;
        let z=game_z(head)+render__sin(a)*size/3000000;
        let y=game_y(head)+462+render__sin(a*2)/17000;
        let c=0x03ce88ff;if i%2 {c=0x03ffe6ff;}
        jewel(x,y,z,size/33,size/16,c);
        i=i+1;
    }
    if elapsed>27 {return 0;}
    let s= -1;
    while s<=1 {
        let a=game_ragdoll_chest(r);let b=game_ragdoll_hand(r,s);
        if (clock_fx/4+s+1)%3==0 {a=r;b=game_ragdoll_foot(r,s);}
        let x=game_x(a);let y=game_y(a);let z=game_z(a);
        let j=1;
        while j<=5 {
            let turn=(clock_fx*71550+j*132600)%360000;
            let scatter=as_min(5-j,1)*(31-elapsed)*5;
            let u=blend_thousand(game_x(a),game_x(b),j*200)+render__sin(turn)*scatter/1000000;
            let v=blend_thousand(game_y(a),game_y(b),j*200)+render__cos(turn)*scatter/1000000;
            let w=blend_thousand(game_z(a),game_z(b),j*200)+render__sin(turn*2)*scatter/1000000;
            thread(x,y,z,u,v,w,14-elapsed/3,0x03c287ff);
            x=u;y=v;z=w;j=j+1;
        }
        s=s+2;
    }
}
