// USB HID codes and game actions are shared by SDL and the browser.
fn key_bit(code) {
    if code==225 || code==229 {return SPRINT;}
    if code==224 || code==228 {return CROUCH;}
    if code==44 {return JUMP;}
    if code==29 {return PRONE;}
    if code==20 {return BLOCK;}
    if code==21 {return RELOAD;}
    if code==8 {return PICK;}
    if code==10 {return DROP;}
    if code==15 {return LOCK;}
    if code==9 {return DASH;}
    if code==27 {return ELIXIR;}
    if code==80 {return TURN_LEFT;}
    if code==79 {return TURN_RIGHT;}
    return game_move_key(code);
}
fn play_button(bit,down) {
    if !bit {return 0;}
    let held=game_input_held(input);
    if down {game_input_sample(input,held|bit);}
    else {game_input_sample(input,held&(bit^ -1));}
    return 1;
}
fn play_key(code,down) {
    if !vr_mode && code==25 {
        if down && !market_open && living(self()) && (sword(ability(self())) || ability(self())==STAFF) {guide_begin();}
        else {guide_active=0;}
        return 1;
    }
    if code==43 {holding_help=down;return 1;}
    if down && code==6 && !vr_mode && !market_open {first_person=!first_person;fp_toast=90;return 1;}
    if down && !market_open && (code==47 || code==48 || code==49) {
        let hz=HOLSTER_BACK;
        if code==47 {hz=HOLSTER_LEFT;}else if code==48 {hz=HOLSTER_RIGHT;}
        if game_input_held(input)&SPRINT {holster_stow(self(),hz);}
        else {holster_draw(self(),hz);}
        return 1;
    }
    if down && code==5 && (rules==MOBA || rules==DUNGEON) {market_open=!market_open;return 1;}
    if down && !market_open && code==23 && ability(self())==STAFF {choice=13;return 1;}
    if down && code>=30 && code<=39 {
        choice=code-29;
        if market_open {choice=choice+20;}
        return 1;
    }
    return play_button(key_bit(code),down);
}
fn play_mouse(button,down) {
    if button==1 {
        if guide_active && sword(ability(self())) {guide_button(down);return 1;}
        return play_button(FIRE,down);
    }
    if button==2 {return play_button(THIRD,down);}
    if button==3 {return play_button(ALT,down);}
    return 0;
}
fn play_look(dx,dy) {
    if guide_active {guide_motion(dx,dy);return 1;}
    mouse_x=mouse_x+dx*105;mouse_y=mouse_y-dy*105;
    return 1;
}
fn play_wheel(dy) {
    if dy {choice=11;if dy<0 {choice=12;}}
}
