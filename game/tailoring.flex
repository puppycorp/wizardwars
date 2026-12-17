// A small, reusable grid for continuous cloth normals. Each row has 30
// intervals. The last point on a closed ring shares the seam's tangent,
// but keeps its own UV. This scratch is shared by all garment pieces.
global pattern_points=0;
global leg_paths=0;
fn pattern(i,j) {return pattern_points+(j*31+i)*40;}
fn pin(i,j,x,y,z) {
    if !pattern_points {pattern_points=alloc(31*16*40);}
    let pt=point(0,x,y,z);
    let dst=pattern(i,j);
    store64(dst,game_x(pt));store64(dst+8,game_y(pt));store64(dst+16,game_z(pt));
}
fn sew_corner(v,k) {
    store64(v,load64(k+24));store64(v+8,load64(k+32));return v+16;
}
fn sew(rows,closed,style,color) {
    let count=game_count(scene);
    if count+rows*180>load64(scene+8) {store64(scene+16,1);return 0;}
    let v=game_vertices(scene)+count*16;
    let j=0;
    while j<=rows {
        let i=0;
        while i<=30 {
            let pt=pattern(i,j);
            let x=game_x(pt);let y=game_y(pt);let z=game_z(pt);
            if !game_coord(x) || !game_coord(y) || !game_coord(z) {store64(scene+16,1);return 0;}
            let a=pattern(as_max(0,i-1),j);let b=pattern(as_min(30,i+1),j);
            if closed && (i==0 || i==30) {a=pattern(29,j);b=pattern(1,j);}
            let c=pattern(i,as_max(0,j-1));let d=pattern(i,as_min(rows,j+1));
            let dx=game_x(d)-game_x(c);let dy=game_y(d)-game_y(c);let dz=game_z(d)-game_z(c);
            let ex=game_x(b)-game_x(a);let ey=game_y(b)-game_y(a);let ez=game_z(b)-game_z(a);
            let nx=dy*ez-dz*ey;let ny=dz*ex-dx*ez;let nz=dx*ey-dy*ex;
            let scale=as_max(1,as_max(game_abs(nx),as_max(game_abs(ny),game_abs(nz))));
            // Two low bits in each colour channel give 64 vertical UVs.
            // The tag holds the pattern (two bits) and column (five).
            let col=color;
            if ghost {col=0x0e000000|(color&0xffffff);}
            else if style>=0 {
                let t=(j*63+rows/2)/rows;
                col=((128+style*32+i)<<24)|(color&0xfcfcfc)|((t&3)<<16)|((t&12)<<6)|(t>>4);
            }
            game_vertex(pt+24,x,y,z,nx*32767/scale,ny*32767/scale,nz*32767/scale,col);
            if i && j {
                let left=pattern(i-1,j);let corner=pattern(i-1,j-1);let top=pattern(i,j-1);
                v=sew_corner(sew_corner(sew_corner(v,corner),left),pt);
                v=sew_corner(sew_corner(sew_corner(v,corner),pt),top);
            }
            i=i+1;
        }
        j=j+1;
    }
    store64(scene,count+rows*180);return 1;
}

// The mantle is caught at both shoulders. Its bottom edge lags behind the
// torso, with deeper folds as the cloth leaves the back and catches wind.
fn cloak() {
    let j=0;
    while j<=8 {
        let i=0;let t=j*125;
        let lag=cape_turn*t*t/1000000;
        let a=render__cos(lag);let b=render__sin(lag);
        while i<=30 {
            let k=i-15;let edge=game_abs(k);
            let phase=(i*56700+clock_fx*1370+t*39)%360000;
            let ripple=render__sin(phase)*(17+t/35)/1000000+render__cos((i*89100+t*96)%360000)/97000;
            let x=k*(241+t*134/1000)/15+hem_sway*t/1000;
            let z=209-k*k*(132+t/12)/225+(223+hem_lift)*t/1000+ripple;
            let y=shoulder_y+51-(1228-hem_lift-edge*6)*t/1000;
            y=y+render__cos(phase)*t/56000000-edge*edge/9;
            // The neck stays pinned while angular inertia pulls the
            // lower corners out behind the swinging shoulders.
            let trail=game_abs(lag)/323;
            pin(i,j,(x*a-z*b)/1000000-chest_roll*t/120000,y+trail,
                (x*b+z*a)/1000000+trail);
            i=i+1;
        }
        j=j+1;
    }
    sew(8,0,0,cloth);
}
// Trace the two posed legs at the height of each row. Stretch the
// fabric around the pair of cross sections even with a planted lunge,
// a lifted boot, or a crouch. No simulation or collision positions move.
fn leg_at(leg,y,axis) {
    let a=leg_paths+leg*72;
    if y<game_y(a+24) {a=a+24;}
    let t=as_clamp((game_y(a)-y)*1000/as_max(1,game_y(a)-game_y(a+24)),0,1000);
    return blend_thousand(load64(a+axis),load64(a+24+axis),t);
}
fn skirt(waist,bend,walk) {
    let j=0;
    while j<=6 {
        let t=(6-j)*1000/6;
        let i=0;
        while i<=30 {
            let a=i*12000-90000;
            let sn=render__sin(a);let cs=render__cos(a);
            let wave=render__sin((a*7+t*52+hem_sway*310)%360000);
            let ripple=(wave*(12+t/62)+render__cos((a*4-17000)%360000)*13)/1000000;
            let rise=as_max(0, -sn-620000)/3900+game_abs(walk)/5;
            let y=waist-(676-bend/2-rise+wave/58000)*t/1000;
            let side=as_clamp(500+cs/915,0,1000);
            let cx=blend_thousand(leg_at(0,y,0),leg_at(1,y,0),side)-hip_shift;
            let cz=blend_thousand(leg_at(0,y,16),leg_at(1,y,16),side)+hip_drive;
            let rx=103+t*43/1000+ripple;
            let rz=151+t*67/1000+ripple;
            let x=cx+cs*rx/1000000+hem_sway*t/4500;
            let z=cz+sn*rz/1000000+t*39/1000;
            pin(i,j,x,y,z);
            i=i+1;
        }
        j=j+1;
    }
    sew(6,1,1,cloth);
}
fn hat_ring(j,x,y,z,rx,rz,bend,fold) {
    let i=0;
    while i<=30 {
        let a=i*12000;
        let sn=render__sin(a);let cs=render__cos(a);
        let pinch=render__cos(a*3+31000)/3+render__sin(a*5+5000)/3+render__sin(a*2)/3;
        let turn=(sn/4-cs/2+render__cos(a*2+61000)/2+render__sin(a*3)/3)*bend/1000000;
        let r=pinch*fold/1000000;
        pin(i,j,x+cs*(rx+r)/1000000,y+turn,z+sn*(rz+r)/1000000);
        i=i+1;
    }
}
fn felt_hat(h) {
    // Roll the outer lip under. Its windward side turns up to the quill.
    hat_ring(0,0,h+26,-4,150,147,8,2);
    hat_ring(1,0,h-4,-2,270,258,23,10);
    hat_ring(2,0,h-19,4,386,349,46,16);
    hat_ring(3,0,h-17,4,431,378,71,22);
    hat_ring(4,0,h-8,4,433,380,72,22);
    hat_ring(5,0,h-4,4,421,369,68,22);
    hat_ring(6,0,h-3,4,383,345,46,16);
    hat_ring(7,0,h+15,2,276,258,23,10);
    hat_ring(8,0,h+50,0,156,156,8,2);
    sew(8,1,2,lining);
    // Offset successive sections to create a crumpled, softly bent crown.
    hat_ring(0,0,h+18,0,183,181,4,10);
    hat_ring(1,-2,h+106,4,164,162,20,10);
    hat_ring(2,-4,h+127,6,171,161,18,14);
    hat_ring(3,-9,h+148,11,143,142,24,17);
    hat_ring(4,-17,h+162,13,157,150,23,22);
    hat_ring(5,-16,h+196,18,143,133,18,17);
    hat_ring(6,-14,h+241,29,111,118,22,12);
    hat_ring(7,-2,h+265,32,115,113,9,15);
    hat_ring(8,14,h+314,46,87,92,-18,19);
    hat_ring(9,43,h+356,54,74,65,-20,16);
    hat_ring(10,87,h+392,65,58,51,-11,11);
    hat_ring(11,137,h+414,68,44,41,12,8);
    hat_ring(12,178,h+404,70,26,29,33,6);
    hat_ring(13,216,h+378,74,6,6,7,0);
    sew(13,1,3,cloth);
    // Worn leather hatband, stitched welt and brass keeper.
    hat_ring(0,0,h+39,0,202,202,10,4);
    hat_ring(1,-2,h+50,2,206,205,10,4);
    hat_ring(2,-4,h+109,4,188,192,15,4);
    hat_ring(3,-5,h+118,5,192,196,15,4);
    sew(3,1,-1,leather);
    let s= -1;
    while s<=1 {
        let z=207*s;
        thread(-45,h+36,z,42,h+36,z,7,brass);
        thread(-45,h+96,z-10*s,42,h+96,z-10*s,7,brass);
        thread(-45,h+36,z,-45,h+96,z-10*s,7,brass);
        thread(42,h+36,z,42,h+96,z-10*s,7,brass);
        thread(-2,h+36,z,-2,h+96,z-10*s,4,brass);
        s=s+2;
    }
}
