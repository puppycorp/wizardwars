import "state.flex";

// A step is three metres wide, half a metre deep and up to four metres
// tall. Keep the original single box until a hit exposes its masonry.
global stair_grid=0;
global stair_shapes=0;
global stair_damage=0;
global stair_ranges=0;
global torn_steps=0;
global stair_start=0;
global stair_end=0;
fn stair_init() {
    stair_grid=fracture_grid(3,4,8*vault_steps);
    stair_shapes=fracture_shapes(stair_grid,3*4*8*vault_steps);
    stair_damage=alloc(8*vault_steps);stair_ranges=alloc(8*vault_steps*16);
}
fn stair_reset() {
    torn_steps=0;stair_start=0;stair_end=0;
    fracture_reset(stair_shapes);bytes_fill(stair_damage,0,8*vault_steps);
    bytes_fill(stair_grid+32,0,3*4*8*vault_steps*8);
}
fn stair_id_at(group,i,x,side) {return i+vault_steps*(group*4+(x>0)*2+(side<0));}
fn stair_id(i,x,side) {return stair_id_at(0,i,x,side);}
fn stair_x(id) {
    if id>=vault_steps*4 {
        if id-vault_steps*4>=vault_steps*2 {return vault_stair_x2;}
        return -vault_stair_x2;
    }
    if id>=vault_steps*2 {return vault_stair_x;}
    return -vault_stair_x;
}
fn stair_z(id) {
    if id>=vault_steps*4 {
        let local=id-vault_steps*4;
        if (local/vault_steps)&1 {return -vault_step_edge2(local%vault_steps);}
        return vault_step_edge2(local%vault_steps+1);
    }
    if (id/vault_steps)&1 {return -vault_step_edge(id%vault_steps);}
    return vault_step_edge(id%vault_steps+1);
}
fn stair_height(id) {return vault_step_y(id%vault_steps);}
fn stair_site(id,i) {return fracture_at(stair_grid,i%3,i/3,id);}
fn stair_blast(x,y,z,r,power,salt) {
    let radius=r*47/100;
    if power>=0 {radius=545+power*21;}
    let extent=radius*14/10;
    let near1=game_abs(game_abs(x)-vault_stair_x)<=1500+extent &&
        game_abs(z)>=vault_stair_top-extent && game_abs(z)<=vault_stair_bottom()+extent;
    let near2=stair_flights>4 && game_abs(game_abs(x)-vault_stair_x2)<=1500+extent &&
        game_abs(z)>=vault_stair_top2-extent && game_abs(z)<=vault_stair_bottom2()+extent;
    if (!near1 && !near2) || y>vault_deck_y+extent {return 0;}
    fracture_stroke(chisel,x,y,z,x,y,z,radius,radius,40,salt);
    let id=0;
    while id<stair_flights*vault_steps {
        let l=stair_x(id)-1500;let a=stair_z(id);let h=stair_height(id);
        if x>=l-extent && x<=l+3000+extent && z>=a-extent && z<=a+vault_stair_run+extent && y<h+extent {
            let i=0;
            while i<12 && i/3*1000<h {
                let c=stair_site(id,i);
                if !load8(stair_damage+id) {fracture_set(c,ROCK,100);}
                i=i+1;
            }
            i=0;
            while i<12 && i/3*1000<h {
                let c=stair_site(id,i);let u=l+i%3*1000;let base=i/3*1000;
                if load8(c+1) {
                    let before=detail_cost(fracture_shape(stair_shapes,c));
                    let n=fracture_cut(stair_shapes,c,chisel,u,base,a,u+1000,as_min(h,base+1000),a+vault_stair_run);
                    if n>0 {
                        if !load8(stair_damage+id) {store8(stair_damage+id,1);torn_steps=torn_steps+1;}
                        dirty=1;
                        n=n+fracture_prune(stair_shapes,c,solid_work);
                        if !fit_cut(stair_shapes,c,before) || fracture_remaining(fracture_shape(stair_shapes,c))<40 {
                            fracture_damage(c,100);
                        }
                        if n>=25 {
                            let p=fracture_origin(chisel);let jitter=fracture_hash(salt+i*299+id*759);
                            spawn_fragment(game_x(p),game_y(p),game_z(p),ROCK,43+jitter%85,
                                jitter%153-76,42+jitter%97,(jitter/279)%153-76);
                        }
                    }
                }
                i=i+1;
            }
        }
        id=id+1;
    }
}
fn stair_contacts_id(id,x) {
    let z=stair_z(id);let h=stair_height(id);
    if !load8(stair_damage+id) {
        return game_solid(solids,x-1500,0,z,x+1500,h,z+vault_stair_run);
    }
    let range=stair_ranges+id*16;store64(range,load64(solids));
    let j=0;
    while j<12 && j/3*1000<h {
        let c=stair_site(id,j);let u=x-1500+j%3*1000;let base=j/3*1000;
        if !load8(c+3) {
            retire_shape(stair_shapes,c);store64(c,0);
        }else {
            require(fracture_solids(solids,fracture_shape(stair_shapes,c),solid_work,
                u,base,z,u+1000,as_min(base+1000,h),z+vault_stair_run),"Stair capacity");
        }
        j=j+1;
    }
    store64(range+8,load64(solids));
    return 1;
}
fn stair_contacts(i,x,side) {return stair_contacts_id(stair_id(i,x,side),x);}
fn stair_surface(x,z,r) {
    let high=0;let i=stair_start;
    while i<stair_end {
        let b=solids+16+i*48;
        if game_overlap(x-r,x+r,b,0) && game_overlap(z-r,z+r,b,16) {
            high=as_max(high,load64(b+32));
        }
        i=i+1;
    }
    return high;
}
fn mix_stairs(h) {
    let id=0;
    while id<stair_flights*vault_steps {
        if load8(stair_damage+id) {
            h=mix_word(h,id);let i=0;
            while i<12 {
                let c=stair_site(id,i);h=mix_word(h,load64(c));
                let mask=fracture_shape(stair_shapes,c);
                if mask {h=mix_record(h,mask,64);}
                i=i+1;
            }
        }
        id=id+1;
    }
    return h;
}
