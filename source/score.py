"""Mournwick score. Run with track names, or 'all'. Each loop includes its own reverb tail."""
import argparse
from instruments import *

# Root at D. The intervals for each chord are voiced to avoid crossing the melody.
VOICES={
    'i':(0,[0,3,7,12]), 'i9':(0,[0,3,7,14]), 'i6':(3,[0,3,7,12]),
    'iv':(-5,[-5,-2,2,7]), 'IV':(-5,[-5,-1,2,7]), 'iv6':(-2,[-2,2,7,10]),
    'III':(3,[-5,0,3,7]), 'III7':(3,[0,3,7,10]),
    'VI':(-4,[-4,0,3,8]), 'VI9':(-4,[-4,0,3,10]),
    'VII':(-2,[-2,2,5,10]), 'VII4':(-2,[-2,3,5,10]),
    'v':(-5,[-5,-2,2,7]), 'V':(-5,[-5,-1,2,7]),'V7':(-5,[-5,-1,2,5]),
    'Vs':(-5,[-5,0,2,7]), 'ii':(2,[-5,-2,2,8]),'bII':(1,[-4,1,5,8]),
    'sub':(5,[-2,0,5,9]), 'subm':(5,[-2,0,5,8]),
    'dim':(-1,[-1,2,5,8]), 'I':(0,[0,4,7,12]),'I9':(0,[0,4,7,14])
}
# 32-bar sections. Each melody is played in tactus divisions of one eighth note.
# _ extends a note, . is a breath. A different arrangement returns the motif.
ELEGY = [
    "7 _ _ 5 3 _ 2 _","0 _ _ _ . 0 3 7","10 _ _ 8 7 _ 5 _","7 _ _ _ _ _ . .",
    "3 _ 2 0 5 _ 7 8","7 _ _ 3 2 _ 0 _","-1 _ 2 _ 5 _ 3 2","0 _ _ _ _ _ . .",
    "12 _ _ 10 8 _ 7 _","5 _ _ _ 2 3 5 7","8 _ _ 7 5 _ 3 _","2 _ _ _ . . 7 8",
    "10 _ 8 7 5 _ 3 _","8 _ 7 5 3 _ 2 _","5 _ 3 2 -1 _ 2 _","0 _ _ _ _ _ . ."
]
TIDE = [
    "0 _ 7 5 3 _ 2 0","-2 _ 3 _ 5 _ 7 8","7 _ 3 2 0 _ 2 3","2 _ _ _ -1 _ -5 _",
    "0 _ . 7 12 _ 10 7","8 _ . 7 5 _ 3 2","-1 _ 2 5 8 _ 7 5","7 _ _ _ 3 _ 2 _",
    "3 _ 7 8 10 _ 12 10","8 _ 7 5 3 _ _ .","5 _ 8 10 12 _ 14 15","14 _ _ _ 10 _ 7 _",
    "8 _ . 7 5 _ . 3","2 _ 0 2 3 _ 7 _","5 _ 3 2 -1 _ 2 5","0 _ _ _ . -5 -2 -1"
]
ORDER = [
    "0 0 7 _ 0 3 2 0","-1 -1 5 _ -1 2 0 -1","-2 -2 7 _ -2 3 2 0","-4 0 3 7 8 _ 7 _",
    "5 _ . 0 5 7 8 10","7 _ . 0 3 5 7 8","5 3 2 0 -1 _ 2 5","7 _ _ _ . 7 8 11",
    "12 _ _ 7 3 7 10 12","13 _ _ 8 5 8 12 13","14 _ 10 7 2 7 10 14","15 _ _ 14 12 _ 10 _",
    "8 7 8 12 15 _ 14 _","12 10 8 7 5 _ 8 _","7 _ . 5 3 _ 2 _","-1 _ 2 5 8 7 5 2"
]
HYMN = [
    "7 _ _ _ 5 _ 3 _","8 _ _ _ _ _ _ .","7 _ 10 _ 12 _ _ 10","7 _ _ _ _ _ . .",
    "3 _ _ _ 2 3 5 _","7 _ _ _ _ 8 7 5","3 _ 0 _ -2 _ 2 _","0 _ _ _ _ _ . .",
    "0 _ 3 _ 5 _ 7 _","8 _ _ _ 7 _ 5 _","10 _ _ 8 7 _ 5 _","7 _ _ _ _ _ . .",
    "12 _ _ 10 8 _ 7 _","5 _ 3 _ 2 _ 0 _","-1 _ 2 _ 5 _ 2 _","0 _ _ _ _ _ . ."
]
# Pulse, register, type, progression, tune.
TRACKS = {
    "vespers":(68,50,'quiet',"i9 VI III Vs subm i V7 i VI VII subm v VII VI V7 i9",ELEGY),
    "mere":(108,50,'walk',"i VII VI V i subm dim i III VI subm VII VI i V7 i",TIDE),
    "undertow":(132,48,'duel',"i V VII VI subm i V7 Vs i bII VII III VI subm Vs V7",ORDER),
    "orchard":(94,52,'wood',"i VI VII i III VI V i9 VI subm III VII VI i V7 i",ELEGY),
    "archive":(82,48,'water',"i9 VI III i subm i VII i i VI VII i VI subm V7 i9",HYMN),
    "forge":(119,47,'iron',"i V VII VI subm i dim Vs i bII VII III VI subm Vs V7",ORDER),
    "nave":(96,53,'church',"i VI VII III subm i VII i i VI VII i VI subm V7 i9",HYMN),
    "clock":(128,55,'dance',"i VII VI V i subm V7 i III VI subm VII VI i V7 i",TIDE),
    "winter":(88,51,'snow',"i VI III i subm i VII i VI VII subm v VII VI V7 i",ELEGY),
    "eclipse":(113,50,'iron',"i V VII VI subm i dim Vs i bII VII III VI subm Vs V7",ORDER),
    "fire":(142,52,'duel',"i VII VI V i subm dim i III VI subm VII VI i V7 i",TIDE),
    "regent":(126,50,'last',"i V VII VI subm i dim Vs i bII VII III VI subm Vs V7",ORDER),
    "shore":(74,50,'farewell',"i9 VI VII III subm i VII i i VI VII i VI subm V7 I9",HYMN)
}


def render(name):
    tempo,key,style,chords,tune=TRACKS[name]
    chords=chords.split()
    rng=np.random.default_rng(13200+tempo+key)
    beat=60/tempo
    count=32
    loop=round(SR*beat*4*count)
    mix=np.zeros((2,loop+SR*10),np.float32)

    def play(voice,pitch,start,duration,level,pan=0,jitter=.007):
        length=beat*duration
        fix={"boom":1.37,"brush":.57,"tom":.77,"wash":2.48,"box":2.9,"chime":5.16,"lute":1.75,"piano":2.46}
        a=note(voice,key+pitch,round(fix.get(voice,length),3))
        i=max(0,round(SR*(beat*(4*bar+start)+rng.uniform(-jitter,jitter))))
        n=min(len(a),mix.shape[-1]-i)
        gain=level*rng.uniform(.935,1.055)
        mix[:,i:i+n]+=np.array([[gain*math.sqrt(.5-.5*pan)],[gain*math.sqrt(.5+.5*pan)]])*a[:n]
    for bar in range(count):
        k=bar%16
        bass,chord=VOICES[chords[k]]
        full=bar>=16
        high=k>=8
        war=style in ['duel','iron','last']
        soft=style in ['quiet','water','snow','farewell']
        if k in [0,8]:
            play('chime',bass-12,0,4,.25 if soft else .29,.12)
        if (not soft or full) and k in [0,8]:
            play('wash',0,0,3,.125,-.31)
        # String foundation and organ pedals.
        play('organ' if style in ['church','last','iron'] else 'bow',bass-12,0,4.17,.29,-.13)
        if not soft or full:
            play('bow',bass,0,3.89,.17,.32)
        for j,pitch in enumerate(chord[:3]):
            voice='choir' if (full or style in ['water','church','last']) and j else 'bow'
            if style=='quiet' and not full and not high:
                continue
            play(voice,pitch+(12 if j>0 else 0),.029*j,4.18,.119+.025*full,(j-1)*.56)
        # Arpeggios change timbre and direction on the return.
        pattern=([0,2,1,2,0,3,2,1] if bar%2==0 else [0,2,3,1,2,0,1,2])
        if style in ['dance','iron','duel','last']:
            pattern=[0,1,2,3,2,1,2,1]
        for j,idx in enumerate(pattern):
            if soft and j%2 and (not full or j==3):
                continue
            if style=='quiet' and k==15 and j>3:
                continue
            start=j*.5
            vol=(.235 if j%4==0 else .14)*(.85 if soft else 1)
            if not war:
                voice='piano' if soft or style=='church' else 'lute'
                play(voice,chord[idx]+(12 if style=='dance' else 0),start,.54,vol,(-.46 if j%2==0 else .39))
            if war or (not soft and (full or j%2==0)):
                play('pluck',chord[idx]+(-12 if idx==0 else 0),start,.44,vol*1.29,(-.39 if j%2==0 else .43))
            if war and (j%2==0 or full):
                play('piano',bass-12 if j%4==0 else chord[idx],start,.47,vol*.96,-.18)
            if style in ['water','snow','clock','dance'] and j in [1,4,7]:
                play('box',chord[idx]+24,start,.65,.064,.62)
        # Hand-scored principal line, doubled in the last section.
        lead={'quiet':'box','walk':'solo','church':'organ','duel':'organ','iron':'solo','last':'organ','water':'box',
              'snow':'solo','farewell':'piano','wood':'lute','dance':'box'}[style]
        if full and soft:
            lead='solo'
        events=tune[k].split()
        for j, item in enumerate(events):
            if item in ('_','.'):
                continue
            length=1
            while j+length<len(events) and events[j+length]=='_':
                length+=1
            pitch=int(item)+12
            play(lead,pitch+(12 if lead=='box' and style not in ['quiet','water'] else 0),.5*j,.5*length+.046,.28 if soft else .339,-.09)
            if (full and (j%2==0 or length>1)) or style=='last':
                play('bow' if length>1 else 'pluck',pitch-12,.5*j,.5*length+.043,.171,.36)
            if full and j==0 and high:
                play('box',pitch+12,0,1,.095,-.42)
        if style=='quiet' and bar<24 or style in ['water','snow','farewell'] and not full:
            continue
        # Percussion in a large room. The pulse stays out of the singer's way.
        for j in ([0,1.5,2.5] if war else [0,2.5]):
            play('boom',0,j,1,.44 if war else (.16 if soft else .291),.0,0)
        if not soft:
            for j in [1,3]:
                play('brush',0,j,1,.153 if war else .092,.22)
            if full or war:
                for j in ([.5,1.75,2,3.5] if k%4==3 else [1.5,3.5]):
                    play('tom',0,j,1,.176,(-.28 if j<2 else .35))
                if k%8==7:
                    for j in range(5):
                        play('brush',0,2.75+.25*j,.25,.05+j*.024,-.22)
    wet=.58 if soft else (.32 if war else .4)
    out=room(mix,4.73 if soft else 3.42,wet)
    write_audio(Path("music")/(name+".ogg"),out,loop,.83)


if __name__=="__main__":
    a=argparse.ArgumentParser()
    a.add_argument('tracks',nargs='+')
    tracks=a.parse_args().tracks
    for name in TRACKS if 'all' in tracks else tracks:
        render(name)
        note.cache_clear()

