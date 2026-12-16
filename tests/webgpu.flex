import "../game/app.flex";

// Feed the WebGPU test the actual inputs to a frame with one equipped blade.
// This also produces a reference image with the same seed and camera on GL.
fn emit_data(data,size) {
    while size {
        let n=syscall(1,1,data,size,0,0,0);
        require(n>0,"Writing WebGPU fixture");
        data=data+n;size=size-n;
    }
}
fn run_game() {
    start_slot=8;mode=PLAY;
    survival_init();restart(235);
    device=require(render_open_headless(width,height,4),"Opening OpenGL 4.5");
    graphics_init();hud_init();
    capture="target/blade-gl.png";screenshot();
    let casters=effects();
    let header=alloc(24);
    store64(header,game_count(scene));store64(header+8,casters);store64(header+16,hud_count);
    emit_data(header,24);emit_data(view,64);emit_data(light,64);
    emit_data(frame,224);emit_data(pose,48);emit_data(hud_size,16);
    emit_data(game_vertices(scene),game_count(scene)*16);
    emit_data(hud_buffer,hud_count*36);
    hud_close();graphics_close();render_close(device);gui_quit();
    return 0;
}
