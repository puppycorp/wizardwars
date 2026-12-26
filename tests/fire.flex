// Exercise apertures through the same cuts, contacts, collapse and spell
// paths as a match. Keep concentrations in solver units throughout.
fn fire_openings() {
    setup(SURVIVAL,0);
    let c=put_cell(0,0,-6,BRICK);rebuild();room_begin();
    let a=room_piece(c);
    check(a==room_site(0,0,-6) && !(load64(a)&0xffffff00),"brick blocks all axes");
    fracture_stroke(chisel,0,500,-5500,0,500,-5850,200,170,15,144);
    check(cut_piece(c,0,144,0)>0,"blind cut");rebuild();
    check(fracture_shape(shapes,c) && !(load64(a)&0xffffff00),"shallow chip still sealed");
    fracture_stroke(chisel,0,500,-5500,0,500,-6500,264,228,15,199);
    check(cut_piece(c,0,199,0)>0,"through cut");rebuild();
    check(load8(c)==BRICK && !load8(a+1) && !load8(a+2) && load8(a+3)>0 && load8(a+3)<255,
        "bore admits flow only along its axis");
    let i=0;
    while i<10 {
        room_jet(0,500,-5000,0,0,-525);air_step(room_air);
        i=i+1;
    }
    check(gas_smoke(air_gas(a))>300 && gas_energy(air_gas(room_site(0,0,-7)))>300,
        "jet carries heat through damaged brick");
    let old=checksum();air_push(room_air,a,0,0,143);
    check(checksum()!=old,"checksums include airflow");
    restart(235);check(!air_live && fire_physics,"restarts discard air");
}
fn fire_partition() {
    setup(SURVIVAL,0);
    let c=put_cell(0,0,-6,ROCK);
    let wood=put_cell(0,0,-7,WOOD);rebuild();
    blast_pieces(0,500,-5100,2400,1,0,0,-100,0);rebuild();
    check(load8(c)==ROCK && !load8(wood+4),"blast cannot light wood behind rock");
    ignite(wood);room_frost(0,500,-5100,c);
    check(load8(wood+4),"Frost cannot extinguish wood through rock");
    fracture_stroke(chisel,0,500,-5500,0,500,-6500,264,228,15,199);
    check(cut_piece(c,0,199,0)>0,"opening in the partition");rebuild();
    let a=room_piece(c);
    check(load8(a+3) && !load8(a+1),"the cut opens just one axis");
    timber_vent(a,1,180,590,115);
    check(!air_gas(a),"smoke cannot enter the side of a duct");
    room_frost(0,500,-5100,c);
    check(!load8(wood+4),"Frost reaches wood through the new opening");
}
fn fire_collapse() {
    arena_id=MINISTRY;versus(0);room_begin();
    let c=site(4,3,21);let a=room_piece(c);
    check(load8(c)==BRIDGE && !load8(a+2),"bridge seals the upper storey");
    check(!load8(room_site(49,4,0)+1) && !load8(room_site(0,-1,0)+2),"Ministry outer envelope");
    let i=0;
    while i<14 {
        air_feed(room_air,room_site(4,1,21),1280,2700,340);air_step(room_air);i=i+1;
    }
    let before=gas_smoke(air_gas(room_site(4,4,21)));
    check(gas_smoke(air_gas(room_site(4,2,21)))>600 && !before,"smoke gathers under the bridge");
    ministry_break_pillar(0);
    check(!load8(c) && slab_count && load8(a+2)==255 && !load8(room_site(-5,3,21)+2),
        "only fallen spans admit smoke");
    i=0;
    while i<9 {air_step(room_air);i=i+1;}
    let after=gas_smoke(air_gas(room_site(4,4,21)));
    check(after>before+120,"smoke climbs through fallen deck");
    arena_id=COURTYARD;
}
fn fire_weather() {
    setup(SURVIVAL,0);
    let a=put_cell(2,0,-6,WOOD);let b=put_cell(-2,0,-6,WOOD);rebuild();
    let i=0;
    while i<28 && !load8(a+4) {
        room_jet(0,500,-6000,540,0,0);room_step(0);i=i+1;
    }
    check(load8(a+4) && !load8(b+4),"only downwind wood ignites across the air gap");
    check(gas_energy(air_gas(room_site(1,0,-6)))>gas_energy(air_gas(room_site(-1,0,-6)))*2,
        "jet transports heat along its direction");
    restart(235);
    spawn_explosion(0,1500,-6000,3600,0);
    check(gas_u(air_flow(room_site(1,1,-6)))>800 && gas_u(air_flow(room_site(-2,1,-6)))< -800,
        "blast pushes air outwards on both sides");
    restart(235);
    let c=put_cell(0,0,-6,WOOD);rebuild();ignite(c);steps(24);
    let plume=room_site(0,1,-6);
    let hot=gas_energy(air_gas(plume));check(hot>800 && load8(c+4),"timber heats surrounding air");
    set_angles(self(),0,-10500);tap(FIRE,4);steps(12);
    check(!load8(c+4) && gas_energy(air_gas(plume))<hot,"Frost impact puts fire out");
    ignite(c);check(!load8(c+4),"a chilled surface resists immediate reignition");
    steps(132);ignite(c);check(load8(c+4),"thawed wood can burn again");
}
fn fire_checks() {fire_openings();fire_partition();fire_collapse();fire_weather();}
