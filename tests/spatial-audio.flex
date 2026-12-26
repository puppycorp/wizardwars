import "../game/app.flex";
import "fixtures.flex";

fn audio_block() {
    mix_samples(pcm,400,sounds);sounds=0;
}
fn channel_level(channel) {
    let level=0;let i=0;
    while i<400 {level=level+as_abs(sa_s16(pcm+i*4+channel*2));i=i+1;}
    return level;
}
fn test_audio_voices() {
    arena_id=COURTYARD;versus(0);
    let p=self();let q=actor(1);
    move_to(p,0,0,0,0,0);move_to(q,2100,0,0,0,0);
    sound_init();
    let digest=checksum();let previous=last_cell;
    sfx_actor(q,SFX_PULSE,700,1000,3);audio_block();
    check(sa_active(sound_stage)==1 && channel_level(1)>2*channel_level(0),"right-hand caster");
    check(checksum()==digest && last_cell==previous,"mixer never mutates simulation or contact result");
    sfx_actor(q,SFX_PULSE,740,1000,3);audio_block();
    check(sa_active(sound_stage)==2,"overlapping casts keep both cursors");
    set_angles(p,180000,0);audio_block();audio_block();
    check(channel_level(0)>2*channel_level(1),"turning moves a live source to the other ear");
    restart(235);audio_block();
    check(!sa_active(sound_stage) && !channel_level(0) && !channel_level(1),"restart clears playing voices and room tails");
    let i=0;
    while i<sfx_limit+30 {sfx_emit(SFX_ROCK,0,500,0,175,1050,0,-1);i=i+1;}
    sfx_actor(p,SFX_KO,900,930,6);
    check(sfx_pending==sfx_limit && load64(sfx_events+24)==SFX_KO,"rubble cannot crowd out a knockout");
    sfx_clear();audio_block();
    check(!sa_active(sound_stage) && !sfx_pending,"clearing unplayed events");
}
fn test_opening() {
    arena_id=VAULT;versus(0);
    let p=self();let y=eye(p);
    audio_block();
    // Two rays cross the same brick. A tapped firebolt leaves a small
    // opening through only one of them.
    sa_listener(sound_stage,0,y,6600,0);
    let id=sa_play(sound_stage,sound_clip(SFX_TORCH),0,y,3600,450,1000,3);
    check(sound_obstruction(id,sa_voice(sound_stage,id))>700,"Vault wall occludes a looping source");
    tap(FIRE,1);steps(29);
    let saved=last_cell;let digest=checksum();
    check(!sound_obstruction(id,sa_voice(sound_stage,id)),"opening the port clears the sound path");
    sa_listener(sound_stage,435,1120,6600,0);
    sa_update(sound_stage,id,435,1120,3600,450,1000);
    check(sound_obstruction(id,sa_voice(sound_stage,id))>700,"uncut edge still muffles");
    check(checksum()==digest && last_cell==saved,"sound rays do not overwrite gameplay rays");
}
fn test_streams() {
    arena_id=COURTYARD;versus(0);
    let p=self();let q=actor(1);move_to(p,0,0,0,0,0);move_to(q,2200,0,0,0,0);
    sound_reset();
    cast(p,FLAME_JET,540,8,1,14);cast(q,FROST_JET,750,0,1,16);audio_block();
    let torch=load64(sound_loops);let spray=load64(sound_loops+48);
    check(torch && spray && torch!=spray,"independent jet loops per caster");
    let pos=load64(sa_voice(sound_stage,torch)+SA_POS);
    tick=tick+3;cast(p,FLAME_JET,540,8,1,14);audio_block();
    check(load64(sound_loops)==torch && load64(sa_voice(sound_stage,torch)+SA_POS)>pos,
        "refresh a sustained cast without retriggering");
    tick=tick+4;audio_block();
    check(!load64(sound_loops+48) && load64(sound_loops)==torch,"only the released stream fades");
    tick=tick+4;let n=0;while n<12 {audio_block();n=n+1;}
    check(!sa_voice(sound_stage,torch) && !sa_voice(sound_stage,spray),"stream release ends both loops");
    sfx_clear();audio_block();
    store64(q+WALK,178000);move_player(q,8|CROUCH,0);
    check(!sfx_pending,"silent crouch");
    store64(q+WALK,178000);move_player(q,8,0);
    check(sfx_pending==1 && load64(sfx_events+24)==SFX_FOOT,"footstep on the courtyard floor");
}
fn test_audio_world() {
    let trail=alloc(210*8);
    let pass=0;
    while pass<2 {
        sfx_enabled=pass;arena_id=VAULT;setup(DUEL,0);
        let i=0;
        while i<210 {
            let keys=0;if i%45<14 {keys=FIRE;}
            if i>=95 {keys=keys|1;}
            run_action(keys,1,1);
            if pass {audio_block();check(load64(trail+i*8)==checksum(),"per-tick simulation with audio");}
            else {store64(trail+i*8,checksum());}
            i=i+1;
        }
        pass=pass+1;
    }
}
fn run_game() {
    survival_init();
    test_audio_voices();test_opening();test_streams();test_audio_world();
    check(gui_init() && open_audio(),"open the SDL test device");
    sfx_actor(self(),SFX_PULSE,650,1000,3);
    check(pump_audio() && !sfx_pending && sa_active(sound_stage)>0,"queue spatial PCM on SDL");
    close_audio();gui_quit();
    say("Spatial audio passed, ");write_number(checks);say(" checks.\n");
    return 0;
}
