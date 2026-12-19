// One optional 24-byte input per confirmed turn. The first word contains
// three signed millimetre offsets from the eye, playspace yaw, tracking
// mode and a discontinuity flag. The other words are unit vectors in
// millionths. The server supplies character position and weapon dimensions.
global HAND_MOUSE=3;
fn pack_axis(v) {
    return (game_x(v)+1048576)|((game_y(v)+1048576)<<21)|((game_z(v)+1048576)<<42);
}
fn unpack_axis(out,bits) {
    if bits<0 {return 0;}
    let x=(bits&2097151)-1048576;let y=((bits>>21)&2097151)-1048576;let z=(bits>>42)-1048576;
    game_vector(out,x,y,z);return 1;
}
// A runtime can still report an active hand when only a few fingertips
// have a valid pose. Apply the same reach and basis checks before local
// interpolation and after unpacking a remote sample.
fn valid_hand_pose(wrist,basis) {
    let x=game_x(wrist);let y=game_y(wrist);let z=game_z(wrist);
    if game_abs(x)>2000 || game_abs(y)>2000 || game_abs(z)>2000 || x*x+y*y+z*z>2000*2000 {return 0;}
    let a=basis;let b=basis+48;
    if game_abs(dist2(game_x(a),game_z(a))+game_y(a)*game_y(a)-1000000000000)>1000000000 ||
       game_abs(dist2(game_x(b),game_z(b))+game_y(b)*game_y(b)-1000000000000)>1000000000 {return 0;}
    return game_abs(game_x(a)*game_x(b)+game_y(a)*game_y(b)+game_z(a)*game_z(b))<=1000000000;
}
fn decode_hand(data,out) {
    let v=load64(data);let mode=(v>>55)&3;
    if (v>>58) || !mode || ((v>>36)&524287)>=360000 {return 0;}
    let x=(v&4095)-2048;let y=((v>>12)&4095)-2048;let z=((v>>24)&4095)-2048;
    let a=out+24;let b=out+72;
    if !unpack_axis(a,load64(data+8)) || !unpack_axis(b,load64(data+16)) {return 0;}
    game_vector(out,x,y,z);return valid_hand_pose(out,a);
}
fn encode_hand(data,wrist,basis,mode,yaw,reset) {
    let x=game_x(wrist);let y=game_y(wrist);let z=game_z(wrist);
    store64(data,0);
    if game_abs(x)>2000 || game_abs(y)>2000 || game_abs(z)>2000 {return 0;}
    store64(data,(x+2048)|((y+2048)<<12)|((z+2048)<<24)|(yaw<<36)|(mode<<55)|(reset<<57));
    store64(data+8,pack_axis(basis));store64(data+16,pack_axis(basis+48));
    if decode_hand(data,hand_pose) {return 1;}
    store64(data,0);return 0;
}
fn next_hand_input(out) {
    store64(out,0);
    if hand_sent>=hand_ready {return 0;}
    let data=hand_outbox+hand_sent*hand_bytes;hand_sent=hand_sent+1;
    if !load64(data) {return 0;}
    bytes_copy(out,data,hand_bytes);return 1;
}
fn hand_keys(id) {
    let data=hand_command(id);let v=load64(data);let p=actor(id);
    if !v {stop_tracking(p);return 0;}
    require(decode_hand(data,hand_pose),"Invalid accepted hand pose");
    if (v>>57)&1 {stop_tracking(p);}
    return track_sword(p,hand_pose,hand_pose+24,(v>>55)&3,(v>>36)&524287);
}
