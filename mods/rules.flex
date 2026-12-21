// Trusted, compiled mod hooks. Everyone in the room must use the same rules.
// Slots 1-5 are spells, 6-10 are items. Zero reserves an empty slot.
fn starting_ability(class,n) {
    if n==1 {return CAST_FLAME;}
    if n==2 {return WARD;}
    if n==3 {return BLINK;}
    if n==4 && class==1 {return FLIGHT;}
    if n==4 && class==2 {return LASSO;}
    if n==4 {return FROST;}
    if n==5 && class==1 {return VEIL;}
    if n==5 {return GRAVITY;}
    if n==6 {return STAFF;}
    if n==7 && class==1 {return ARC;}
    if n==7 && class==2 {return REPLAY;}
    if n==7 {return PULSE;}
    if n==8 && class==2 {return METHUSELAH;}
    if n==8 {return KATANA;}
    return 0;
}
fn material_mass(k) {
    if k==ROCK {return 7;}
    if k==BRICK || k==DECK || k==BRIDGE || k==PIER {return 2;}
    if k==ICE {return 3;}
    if k==WATER {return 2;}
    return 1;
}
fn wave_size(n) {return 10+(n-1)*5;}
fn duel_score() {return 3;}
fn mana_regen() {return 12;}
fn mod_arena() {
    // Example extension points: put_cell(x,level,z,WOOD) and place_loot(x_mm,z_mm,HELM).
    return 0;
}
