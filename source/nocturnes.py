"""Five original battle variations in mixed meters for Mournwick."""
from score import VOICES, SR, note, room, write_audio, Path, np, math
import sys

# Eighths per bar, eighths per minute, key, leads, then bass changes and motifs.
# The hart has a double gallop, the drowned choir drags the second beat,
# glass rings in triple time, the machine inserts a fifth beat, the queen uses 7/8.
CHARTS = {
    'antler': (6, 294, 50, 'solo', 'lute',
        'i VI VII i subm VII dim V i III subm VII VI subm Vs V7',
        [
            "0 7 3 0 7 3", "-4 3 0 -4 7 8", "10 _ 7 5 2 -2", "0 _ _ 7 5 3",
            "5 8 5 0 8 5", "2 5 2 -2 5 2", "-1 2 5 8 7 5", "7 _ _ . -1 2",
            "3 _ 7 12 _ 10", "7 _ 3 10 _ 7", "8 _ 5 12 _ 8", "10 8 7 5 3 2",
            "0 3 7 8 7 3", "5 7 8 12 10 8", "7 _ 5 2 _ 0", "-1 _ . -5 -1 2"
        ]),
    'sounding': (8, 218, 49, 'choir', 'solo',
        'i9 VI9 subm V i III VII Vs VI VII i bII VI subm dim V',
        [
            "7 _ _ 8 7 _ 5 3", "0 _ _ _ . 3 5 7", "8 _ _ 10 8 _ 7 5", "2 _ _ _ . -1 2 5",
            "3 _ _ _ 0 _ 3 7", "10 _ _ _ 7 _ 5 3", "5 _ _ _ 2 _ 0 -2", "0 _ _ _ . . 3 5",
            "8 _ 7 5 3 _ 5 8", "10 _ 8 7 5 _ 7 10", "12 _ _ 10 7 _ 3 0", "1 _ _ _ _ 5 8 13",
            "12 _ _ 10 8 _ 7 3", "5 _ _ _ 8 _ 7 5", "2 _ 0 -1 2 _ 5 8", "7 _ _ _ _ _ . ."
        ]),
    'rosette': (6, 255, 55, 'box', 'organ',
        'i VII VI V subm i bII dim III VII subm i VI bII Vs V7',
        [
            "12 _ 7 3 0 3", "10 _ 5 2 -2 2", "8 _ 3 0 -4 0", "7 _ _ 5 2 -1",
            "5 _ 8 12 8 5", "3 _ 7 12 7 3", "1 _ 5 8 5 1", "-1 _ 2 5 8 11",
            "15 _ 14 12 10 7", "14 _ 12 10 7 5", "12 _ 10 8 5 3", "7 _ _ . 3 5",
            "8 _ 7 3 0 3", "8 _ 5 1 -4 1", "7 _ 5 2 0 2", "-1 _ _ . 7 11"
        ]),
    'escapement': (10, 324, 52, 'lute', 'piano',
        'i dim i VI subm VII i V i VII VI subm bII VI dim V7',
        [
            "0 7 0 7 3 2 0 . 7 3", "-1 8 -1 8 5 2 -1 . 2 5", "0 7 0 7 3 2 0 . 2 3", "8 _ 3 0 8 _ 3 0 3 7",
            "5 8 5 8 12 10 8 . 5 8", "2 5 2 5 10 8 7 . 5 2", "3 7 3 7 12 10 7 . 3 0", "-1 _ 2 5 7 _ 5 2 5 7",
            "12 _ . 7 12 _ . 7 10 12", "14 _ . 10 14 _ . 10 12 14", "15 _ . 12 15 _ . 12 15 14", "12 10 8 7 5 8 7 5 3 0",
            "1 5 8 13 8 5 1 . 8 5", "0 3 8 12 8 3 0 . 8 3", "-1 2 5 8 5 2 -1 . 5 2", "-5 _ 2 7 5 _ 2 -1 2 5"
        ]),
    'pinion': (7, 291, 48, 'organ', 'solo',
        'i bII i V VI subm VII V III VII subm i bII subm dim V',
        [
            "7 3 0 . 7 3 0", "8 5 1 . 8 5 1", "7 3 0 . 3 5 7", "5 _ 2 _ -1 2 5",
            "3 0 -4 . 3 0 -4", "5 0 -5 . 5 0 -5", "5 2 -2 . 2 5 8", "7 _ _ . 7 8 11",
            "12 _ 10 _ 7 10 12", "14 _ 10 _ 5 10 14", "15 _ 12 _ 8 12 15", "14 12 10 7 3 7 12",
            "13 _ 8 _ 5 8 13", "12 _ 8 _ 5 7 8", "8 5 2 -1 2 5 8", "7 _ _ . 5 2 -1"
        ])
}

def render(name):
    meter, bpm, key, front, other, harmony, melody = CHARTS[name]
    changes = harmony.split()
    rng = np.random.default_rng(bpm * 173)
    unit = 60 / bpm
    bars = 48
    n = round(SR * bars * meter * unit)
    stereo = np.zeros((2, n + 8 * SR), dtype=np.float32)
    lengths = dict(chime=4.63, box=2.41, piano=2.9, lute=1.76, boom=1.37, brush=.5, tom=.74, wash=2.7)

    def sound(instrument, pitch, start, dur, volume, pan=0):
        idx = max(0, round(SR * ((bar * meter + start) * unit + rng.uniform(-.005, .005))))
        rec = note(instrument, key + pitch, round(lengths.get(instrument, dur * unit), 3))
        gains = np.sqrt(np.array([[.5 - pan / 2], [.5 + pan / 2]])) * rng.uniform(.94, 1.04) * volume
        stereo[:, idx:idx + len(rec)] += rec * gains

    for bar in range(bars):
        i = bar % 16
        verse = bar // 16
        bass, chord = VOICES[changes[i]]
        lead = other if verse == 1 else front
        accents = {6: [0,3] if name=='antler' else [0,2,4], 7: [0,2,4], 8: [0,3,6], 10: [0,3,6,8]}[meter]
        if i % 8 == 0:
            sound('chime',bass-12,0,4,.33,.21)
            sound('wash',0,0,4,.16,-.34)
        sound('organ' if name in ['rosette','escapement'] else 'bow',bass-12,0,meter+.34,.32,-.12)
        for j,p in enumerate(chord[:3]):
            pad = 'choir' if (verse==2 or name in ['rosette','pinion']) and j else 'bow'
            sound(pad,p+(12 if j else 0),.05*j,meter+.18,.119+j*.013,-.51+j*.53)
        for j in range(meter):
            strong = j in accents
            arp = [0,2,1,3,2,1,0,2,3,1][j]
            if not (verse==1 and not strong):
                sound('pluck',bass-12 if strong else chord[arp],j,.85,.25 if strong else .136,.32 if j%2 else -.32)
            if name in ['sounding','rosette','escapement'] or verse:
                sound('box' if name=='escapement' else 'piano',chord[arp]+(12 if verse or name=='escapement' else 0),j,.9,.13 if strong else .084,-.41 if j%2 else .42)
            if strong:
                sound('boom' if j==0 or name=='antler' and j==3 else 'tom',0,j,1,.445 if j==0 else .238,.025)
            elif (j==meter-1 or verse==2 or name=='escapement'):
                sound('brush',0,j,1,.136 if j==meter-1 else .058,.19)
        if i%4==3:
            for frac in [1.5,1,.5]:
                sound('tom',0,meter-frac,.5,.14+(1.5-frac)*.074,.35-.6*frac)
        pitches = melody[i].split()
        assert len(pitches) == meter
        for j,p in enumerate(pitches):
            if p in ['.','_']:
                continue
            length = 1
            while j + length < meter and pitches[j+length]=='_':
                length+=1
            pitch = int(p)+12
            sound(lead,pitch,j,length+.14,.35 if lead!='choir' else .47,-.052)
            if (verse==2 or name=='sounding' or j==0):
                sound('solo' if length>=2 else 'pluck',pitch-12,j,length+.08,.22,.21)
            if verse==2 and j==0:
                sound('box',pitch+12,j,length,.119,-.26)
    write_audio(Path("music") / (name+".ogg"), room(stereo,3.84,.39),n,.83)
    note.cache_clear()

if __name__=='__main__':
    for name in sys.argv[1:] or CHARTS:
        render(name)

