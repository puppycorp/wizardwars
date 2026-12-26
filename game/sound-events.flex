// Presentation-only events from committed simulation ticks. The dedicated
// server and silent clients allocate nothing. Never use the match RNG here.
import "../target/sounds.flex";

global sfx_events=0;
global sfx_enabled=0;
global sfx_pending=0;
global sfx_epoch=0;
global sfx_limit=96;
global sfx_stride=72;

fn sfx_clear() {
    sounds=0;sfx_pending=0;sfx_epoch=sfx_epoch+1;
}
// Old cue bits remain available to device-free callers and recordings
// which render the procedural layer alone.
fn sfx_fallback(mask) {if !sfx_enabled {sounds=sounds|mask;}}
fn sfx_emit(kind,x,y,z,gain,speed,priority,seat_id) {
    if !sfx_enabled {return 0;}
    let e=sfx_events+sfx_pending*sfx_stride;
    if sfx_pending<sfx_limit {sfx_pending=sfx_pending+1;}
    else {
        // A collapsing floor can produce hundreds of fragments in one
        // tick. Don't let those evict a new cast, hit or parry.
        let i=0;let lowest=priority;e=0;
        while i<sfx_pending && lowest>0 {
            let at=sfx_events+i*sfx_stride;
            if load64(at+48)<lowest {lowest=load64(at+48);e=at;}
            i=i+1;
        }
        if !e {return 0;}
    }
    game_vector(e,x,y,z);store64(e+24,kind);store64(e+32,gain);
    store64(e+40,speed);store64(e+48,priority);
    store64(e+56,seat_id);store64(e+64,tick);
    return 1;
}
fn sfx_actor(p,kind,gain,speed,priority) {
    if !sfx_enabled {return 0;}
    return sfx_emit(kind,game_x(p),eye(p)-160,game_z(p),gain,speed,priority,seat(p));
}
fn sfx_material(k,x,y,z,gain,speed,priority) {
    if !sfx_enabled {return 0;}
    let kind=SFX_ROCK;
    if k==WOOD || k==PIER || k==BRIDGE {kind=SFX_WOOD;}
    if k==ICE {kind=SFX_SHARD;}
    if k==WATER {kind=SFX_THAW;}
    return sfx_emit(kind,x,y,z,gain,speed,priority,-1);
}
