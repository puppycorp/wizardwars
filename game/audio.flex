// Short synthesized cues. SDL consumes queued PCM without a callback into
// the game. With no sound device the simulation runs unchanged.
global audio_device=0;
global pcm=0;
global voices=0;
global voice_count=17;
global voice_size=32;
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
    as_audio_init(24000);
    pcm=alloc(2048);voices=alloc(voice_count*voice_size);
    gui__call("SDL_PauseAudioDevice",audio_device,0,0,0,0,0);
    return 1;
}
fn close_audio() {
    if audio_device {
        gui__call("SDL_CloseAudioDevice",audio_device,0,0,0,0,0);
        gui__call("SDL_QuitSubSystem",16,0,0,0,0,0);
        audio_device=0;
    }
}
fn cue(i,p,t) {
    if i==0 {return (as_noise()/3+as_bell(p,1,80+as_decay(t,900)/4,t,2100)/4)*as_decay(t,2300)/1000;}
    if i==1 {return as_lp(p,1,as_noise(),750+t/2)*as_decay(t,4900)/1000;}
    if i==2 {return as_bell(p,1,1175,t,3400)/6;}
    if i==3 {return as_bell(p,1,65+as_decay(t,2600)/10,t,7100)/3;}
    if i==4 {return as_bell(p,1,523+(t/2800)*131,t,12000)/6;}
    if i==5 {
        // Contrasting high, rising overtones on a timed reflection.
        return as_bell(p,1,768+t/8,t,8800)/6+as_bell(p,2,1536+t/6,t,9100)/8;
    }
    if i==6 {
        let rumble=as_lp(p,1,as_noise(),380+as_decay(t,8300)/2);
        return (rumble/2+as_bell(p,2,48+t%701/19,t,9300)/5)*as_decay(t,12000)/1000;
    }
    if i==7 {return as_bell(p,1,294,t,5500)/5+as_bell(p,2,441,t,6800)/7;}
    if i==8 {
        return as_bell(p,1,156+as_decay(t,5100)/2,t,8300)/8+
            as_lp(p,2,as_noise(),940+t/4)*as_decay(t,5500)/4000;
    }
    if i==10 {
        return as_bell(p,1,1405,t,8800)/5+as_bell(p,2,2238,t,5100)/7+as_noise()*as_decay(t,460)/3600;
    }
    if i==11 {
        return as_bell(p,1,94+as_decay(t,1100)/5,t,3900)/4+as_lp(p,2,as_noise(),1700)*as_decay(t,1800)/2100;
    }
    if i==12 {
        let rise=as_min(1000,t/3);
        let pitch=74+rise/17-as_max(0,t-5500)/140;
        let growl=as_lp(p,1,as_noise(),530+rise/3)+as_bell(p,2,pitch,t,11800);
        return growl*rise*as_decay(t,11800)/3200000;
    }
    if i==13 {
        let thump=as_bell(p,1,48+as_decay(t,3400)/7,t,9200);
        let flames=as_lp(p,2,as_noise(),380+as_decay(t,6700)*2);
        return thump/4+flames*as_decay(t,10800)/1600;
    }
    if i==14 {
        let snap=as_noise()*as_decay(t,590)/3400;
        return snap+as_bell(p,1,733+t/4,t,4100)/6+as_bell(p,2,1466+t/2,t,3100)/9;
    }
    if i==15 {
        let spark=as_lp(p,1,as_noise(),1300+as_decay(t,3200)*4);
        return spark*as_decay(t,2800)/2300+as_bell(p,2,117+as_decay(t,4000)/2,t,6500)/4;
    }
    if i==16 {
        return as_bell(p,1,53+as_decay(t,2600)/9,t,5400)/4+as_lp(p,2,as_noise(),540)*as_decay(t,3800)/1600;
    }
    return as_bell(p,1,690+t/12,t,5900)/9+as_bell(p,2,1035,t,4100)/11;
}
fn mix_samples(buffer,frames,events) {
    let i=0;
    while i<voice_count {
        if events&(1<<i) {store64(voices+i*voice_size,1);}
        i=i+1;
    }
    let j=0;
    while j<frames {
        let value=0;i=0;
        while i<voice_count {
            let p=voices+i*voice_size;
            let t=load64(p);
            if t && t<=12000 {
                value=value+cue(i,p,t);
                store64(p,t+1);
            }
            i=i+1;
        }
        value=as_limit(value);
        as_stereo_s16(buffer+j*4,value,value);
        j=j+1;
    }
}
fn pump_audio() {
    if !audio_device {sounds=0;return 0;}
    let bytes=gui__int("SDL_GetQueuedAudioSize",audio_device,0,0,0,0,0);
    while bytes<4096 {
        mix_samples(pcm,512,sounds);
        sounds=0;
        if gui__int("SDL_QueueAudio",audio_device,pcm,2048,0,0,0)<0 {close_audio();return 0;}
        bytes=bytes+2048;
    }
    return 1;
}
