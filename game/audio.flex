// Procedural cues and the positional mix shared by SDL and Web Audio.
import "mixer.flex";
global pcm=0;
global voices=0;
global voice_count=36;
global voice_size=32;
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
        let crack=as_noise()*as_decay(t,640)/1450;
        let thump=as_bell(p,1,34+as_decay(t,4200)/9,t,17500);
        let roar=as_lp(p,2,as_noise(),195+as_decay(t,9200)*3);
        let debris=as_lp(p,3,as_noise(),1150+as_decay(t,3800)*2);
        return crack+thump*2/5+roar*as_decay(t,21500)/1050+debris*as_decay(t,12500)/2400;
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
    if i==17 {
        // A short crack leads the falling pitch of the two-handed impact.
        let hit=as_bell(p,1,39+as_decay(t,5200)/8,t,31400);
        let tail=as_lp(p,2,as_noise(),164+as_decay(t,7300)*2);
        return hit/3+tail*as_decay(t,31800)/1150+as_noise()*as_decay(t,730)/2300;
    }
    if i==18 {
        let rise=as_min(1000,t/5);
        let pitch=54+rise/24-as_max(0,t-7600)/573;
        let throat=as_bell(p,1,pitch,t,31300)+as_bell(p,2,pitch*2+4,t,24800)/2;
        let breath=as_lp(p,3,as_noise(),320+rise/2);
        return (throat+breath*as_decay(t,29800)/465)*rise/4200;
    }
    if i==19 {
        let rise=as_min(1000,130+t/14);
        let rush=as_lp(p,1,as_noise(),245+rise*rise/369);
        let fall=as_max(0,t-14800);
        return rush*rise*as_decay(fall,3700)/2760000;
    }
    if i==20 {
        // Splitting rock followed by a scatter of smaller fractures.
        let splinter=as_lp(p,1,as_noise(),1320+t/6);
        let clatter=as_decay(t%1607,430)+as_decay(t%973,170);
        return (splinter+as_noise()/3)*clatter*as_decay(t,9700)/3200000;
    }
    if i==21 {
        return as_lp(p,1,as_noise(),780)*as_decay(t,2600)/3200+
            as_bell(p,2,179+as_decay(t,1200)/5,t,2700)/12;
    }
    if i==22 {
        return as_bell(p,1,196,t,39600)/7+as_bell(p,2,294,t,37900)/9+as_bell(p,3,493,t,35400)/12;
    }
    if i==23 {
        // A short edge hiss, a delayed crack and the weight of the cut.
        let edge=as_lp(p,1,as_noise(),1400+as_decay(t,2700)*6);
        let split=as_max(0,t-310);
        let snap=as_noise()*as_decay(split,470)*as_min(split,40)/86000;
        let hit=as_bell(p,2,58+as_decay(split,1400)/5,split,5200);
        return edge*as_decay(t,2900)/2100+snap+hit*as_min(split,80)/235;
    }
    if i==24 {
        // A short, rough scrape followed by the two ringing partials of
        // the plated bracer. Keep it shorter and lighter than a parry.
        let rasp=as_lp(p,1,as_noise(),1800+as_decay(t,1600)*4);
        return rasp*as_decay(t,1750)/3100+as_bell(p,2,1835,t,4300)/7+as_bell(p,3,3083,t,2500)/10;
    }
    if i==25 {
        // A low impact followed by a rising, glassy ring as the ice grows.
        let snap=as_lp(p,1,as_noise(),1300+as_decay(t,2200)*5);
        return snap*as_decay(t,3300)/2400+as_bell(p,2,103+as_decay(t,1000)/5,t,4200)/5+
            as_bell(p,3,950+as_min(t,3800)/5,t,9700)/9;
    }
    if i==26 {
        let chips=as_decay(t%1097,300)+as_decay(t%743,187);
        return as_noise()*chips*as_decay(t,6200)/2700000+
            as_bell(p,1,2313,t,3600)/9+as_bell(p,2,1516,t,6600)/8;
    }
    if i>=27 && i<=30 {
        // A short sole scuff on the stairs, or the hollow, lower note
        // transmitted through the beams to a listener on the floor below.
        if i==27 {
            return as_lp(p,1,as_noise(),1800)*as_decay(t,1300)/5700+
                as_bell(p,2,102+as_decay(t,650)/12,t,1880)/12;
        }
        let knock=as_lp(p,1,as_noise(),460)*as_decay(t,2540)/2900;
        return knock+as_bell(p,2,75+as_decay(t,750)/14,t,4160)/7+as_bell(p,3,155,t,2540)/10;
    }
    if i==31 {
        let grain=as_lp(p,1,as_noise(),1920+as_decay(t,7200)*3);
        let cracks=as_decay(t%1875,365)+as_decay(t%3020,430);
        return grain*cracks*as_decay(t,13000)/1600000+
            as_bell(p,2,83+as_decay(t,3100)/9,t,10300)/4+as_bell(p,3,142,t,6200)/7;
    }
    if i==32 {
        // A tightening creak and failing metal straps before the drop.
        let stress=as_decay(t,14800);let tooth=as_decay(t%1987,650);
        let strain=as_bell(p,1,187-t/135,t,14600)+as_bell(p,2,383-t/77,t,11800)/2;
        let crack=as_lp(p,3,as_noise(),1300+tooth*3);
        return strain/5+crack*stress*tooth/1700000;
    }
    if i==33 {
        let stone=as_lp(p,1,as_noise(),257+as_decay(t,4000)*2);
        let thud=as_bell(p,2,42+as_decay(t,2600)/11,t,18800);
        let chips=as_lp(p,3,as_noise(),2500)*as_decay(t%3371,850)/1800;
        return (stone+chips)*as_decay(t,23200)/1500+thud/3;
    }
    if i==34 {
        // Pressurized spray. A continuing jet refreshes the sustain
        // without retriggering the onset of a bolt every four ticks.
        let n=as_noise();let hiss=as_lp(p,1,n,5100)-as_lp(p,2,n,1790);
        let current=as_lp(p,3,n,470);
        let gain=as_min(1000,t*3)*as_decay(as_max(0,t-2600),3900)/1000;
        return (hiss+current)*gain/5200;
    }
    if i==35 {
        let chips=as_lp(p,1,as_noise(),3800)*as_decay(t%648,238);
        return chips*as_decay(t,2280)/2400000+
            as_bell(p,2,288+as_decay(t,1100)/4,t,1900)/9+as_bell(p,3,2261,t,3990)/17;
    }
    return as_bell(p,1,690+t/12,t,5900)/9+as_bell(p,2,1035,t,4100)/11;
}
fn mix_samples(buffer,frames,events) {
    if sfx_enabled && sound_epoch!=sfx_epoch {sound_reset();}
    let i=0;let active=0;
    while i<voice_count {
        let p=voices+i*voice_size;
        if events&(1<<i) {
            if i==34 && load64(p) && load64(p)<4500 {store64(p,as_min(load64(p),420));}
            else {store64(p,1);}
        }
        if load64(p) {active=1;}
        i=i+1;
    }
    if !active && sfx_enabled {sound_mix(buffer,frames,0);return 1;}
    let j=0;
    while j<frames {
        let value=0;let left=0;let right=0;i=0;
        while i<voice_count {
            let p=voices+i*voice_size;
            let t=load64(p);
            if t && (t<=12000 || (i==13 && t<=24000) || (i>=17 && i<=26 && t<=39600) ||
                (i==31 && t<=13000) || (i==32 && t<=14800) || (i==33 && t<=23200)) {
                let sample=cue(i,p,t);
                if i==28 {left=sample;right=sample/3;}
                else if i==30 {left=left+sample/3;right=right+sample;}
                else {value=value+sample;}
                store64(p,t+1);
            }else if t {store64(p,0);}
            i=i+1;
        }
        as_stereo_s16(buffer+j*4,as_limit(value+left),as_limit(value+right));
        j=j+1;
    }
    if sfx_enabled {sound_mix(buffer,frames,1);}
    return 1;
}
