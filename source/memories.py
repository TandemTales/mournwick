"""The eight keepsakes, the Regent's reversed bell, and Sen's whistle."""
from instruments import *


# Each chapter hands a different voice a fragment of Sen's refrain. The last
# two notes of the previous cue are picked up by the next instrument.
KEEPSAKES = [
    ('lute', 50, (0,7,14), [7,3,2,0,7], .348),
    ('box', 43, (0,7,15), [0,7,12,15,14], .272),
    ('piano', 46, (0,7,16), [14,12,7,4,2], .410),
    ('chime', 45, (0,7,14), [4,2,7,12,7], .401),
    ('choir', 50, (0,7,15), [12,7,3,0,2], .455),
    ('lute', 46, (0,7,16), [0,2,4,7,9], .297),
    ('solo', 43, (0,7,15), [7,9,10,15,14], .481),
    ('organ', 45, (0,7,14), [15,14,12,7,5], .415),
]


def whistle(t, pitch):
    rng = np.random.default_rng(pitch+5)
    attack = 1-np.exp(-t*25.)
    hz_curve = hz(pitch)*(1-.021*np.exp(-t*45)+.0047*np.sin(30*t)*attack)
    tone = oscillator(hz_curve)+.052*oscillator(2*hz_curve,.1)
    breath = noise(rng,t,955,5230)*(.29*np.exp(-t*39)+.024)
    return (tone*.89+breath)*fade(t,.049,.075)*1.8


def cue(verse):
    voice,key,colors,motif,unit=KEEPSAKES[verse]
    y=np.zeros((2,SR*5))
    def mix(x,start,gain,pan):
        off=round(start*SR)
        n=min(len(x),y.shape[1]-off)
        y[:,off:off+n]+=x[:n]*gain*np.sqrt(np.array([[.5-.50*pan],[.5+.50*pan]]))
    for i,interval in enumerate(colors):
        layer='choir' if verse in (2,3,5) else 'bow'
        mix(note(layer,key+interval-12,2.53+i*.19),i*.074,.12-i*.015,-.63+i*.65)
    for i,offset in enumerate(motif):
        dur=unit if i!=4 else 1.26
        if voice in ('chime','lute','box','piano'):
            dur=2.16
        when=.11+unit*i+(unit*.5 if i>=3 else 0.)
        mix(note(voice,key+offset+12,dur),when,[.32,.21,.24,.25,.36][i],.24-i*.09)
        if i==4:
            mix(note('piano',key+offset,1.96),when,.21,-.26)
        if verse==4 and i>1:
            mix(whistle(timebase(.31 if i<4 else .62),key+offset+24),when+.13,.105,.45)
        if verse==5:
            mix(note('box',key+offset+24,1.37),when+.025,.12,.42)
    if verse==0:
        mix(note('chime',86,2.14),.14,.21,.26)
        mix(note('box',93,1.53),.225,.14,.19)
    if verse==3:
        mix(note('boom',42,.81),.214,.27,-.12)
    if verse==7:
        mix(note('chime',45,3.32)[::-1]*fade(timebase(3.32),.4,.1),0,.395,.11)
    write_audio(Path('audio')/('memory'+str(verse)+'.wav'), room(y,2.41,.43,813+verse)[:,:int(4.87*SR)]*fade(timebase(4.87),.015,.92),gain=.68)
    note.cache_clear()


def recall():
    t=timebase(3.34)
    ringing=bell(t,146.832,.77)*.6 + bell(t,73.416,.61)
    y=ringing[::-1]*fade(t,.84,.054)
    y+=.265*bell(t,293.664,.65)*fade(t,.121,.39)
    y+=.24*bell(t,55,.79)*fade(t,.062,.31)
    write_audio(Path('audio/ebb.wav'),room(y,3.47,.54),gain=.77)
    a=np.zeros(SR*3)
    for pitch,start,dur in [(81,.07,.36),(77,.48,.33),(76,.863,.23),(74,1.13,.64)]:
        melody=whistle(timebase(dur),pitch)
        n=round(start*SR)
        a[n:n+len(melody)]+=melody
    write_audio(Path('audio/sen.wav'),room(a,2.4,.53)[:,:SR*4],gain=.44)


if __name__=='__main__':
    for n in range(8):
        cue(n)
    recall()

