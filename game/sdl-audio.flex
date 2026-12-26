import "audio.flex";

global audio_device=0;
fn open_audio() {
    if !gui__sdl || gui__int("SDL_InitSubSystem",16,0,0,0,0,0)<0 {return 0;}
    let spec=alloc(32);
    bytes_store32(spec,24000);
    game_short(spec+4,0x8010);store8(spec+6,2);game_short(spec+8,512);
    audio_device=gui__int("SDL_OpenAudioDevice",0,0,spec,0,0,0);
    if audio_device<=0 {
        gui__call("SDL_QuitSubSystem",16,0,0,0,0,0);
        audio_device=0;return 0;
    }
    sound_init();
    gui__call("SDL_PauseAudioDevice",audio_device,0,0,0,0,0);
    return 1;
}
fn close_audio() {
    if audio_device {
        gui__call("SDL_CloseAudioDevice",audio_device,0,0,0,0,0);
        gui__call("SDL_QuitSubSystem",16,0,0,0,0,0);
        audio_device=0;sfx_enabled=0;sfx_clear();
    }
}
fn pump_audio() {
    if !audio_device {sounds=0;return 0;}
    if sound_epoch!=sfx_epoch {gui__call("SDL_ClearQueuedAudio",audio_device,0,0,0,0,0);}
    let bytes=gui__int("SDL_GetQueuedAudioSize",audio_device,0,0,0,0,0);
    while bytes<4096 {
        mix_samples(pcm,512,sounds);
        sounds=0;
        if gui__int("SDL_QueueAudio",audio_device,pcm,2048,0,0,0)<0 {close_audio();return 0;}
        bytes=bytes+2048;
    }
    return 1;
}
