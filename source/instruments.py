"""Offline sound stage for Mournwick. Original synthesis, no recorded samples."""
from functools import lru_cache
from pathlib import Path
import math
import subprocess
import wave
import numpy as np
from scipy import signal, ndimage

SR = 44100
ROOT = Path(__file__).resolve().parent.parent / "game"
TAU = math.tau


def timebase(length):
    return np.arange(max(1, round(length*SR)), dtype=np.float64)/SR


def hz(n):
    return 440*2**((n-69)/12)


def fade(t, a=.005, r=.06):
    return np.minimum(1, t/a)*np.minimum(1, np.maximum(0,t[-1]-t)/r)


def env(t, points):
    return np.interp(t, *zip(*points))


def filt(x, cut, mode='lowpass', n=2):
    return signal.sosfilt(signal.butter(n,cut,btype=mode,fs=SR,output='sos'),x)


def noise(rng, t, lo=80, hi=15000):
    a = filt(rng.standard_normal(len(t)), [lo,hi], 'bandpass')
    return a / max(np.std(a), 0.0001)


def oscillator(freq, phase=0):
    return np.sin(phase + np.cumsum(freq)*(TAU/SR))


def sweep(t, start, end, curve):
    return oscillator(end+(start-end)*np.exp(-t*curve))


def normalize(x, amount=.97):
    return x * (amount / max(.00001,np.max(np.abs(x))))


def room(x, length, wet, seed=788):
    """Two-channel, frequency-dependent decay with early stone reflections."""
    if x.ndim == 1:
        x=np.stack([x,x],axis=0)
    out=np.zeros((2,x.shape[1]+int(length*SR)))
    rng=np.random.default_rng(seed)
    n=int(length*SR)
    t=np.arange(n)/SR
    mid=x.mean(axis=0)
    for i in range(2):
        a=noise(rng,t,135,2640)*np.exp(-7*t/length)
        a+=noise(rng,t,1820,9000)*0.42*np.exp(-12*t/length)
        a+=noise(rng,t,72,420)*0.36*np.exp(-5.8*t/length)
        a*=np.clip((t-.027)/.062,0,1)
        a=a / np.sqrt(np.sum(a*a))
        for tap,amp in [(0.031,.36),(.053,-.25),(.078,.23),(.115,-.18),(.17,.14)]:
            a[int((tap+rng.uniform(-.005,.005))*SR)]+=amp
        b=signal.oaconvolve(mid*.69+x[i]*.31,a)
        out[i,:len(b)]=wet*b
        out[i,:x.shape[1]]+=x[i]
    return out


def write_audio(path, x, loop=0, gain=.94):
    if x.ndim==1:
        x=x[None,:]
    if loop:
        y=np.zeros((x.shape[0],loop))
        for off in range(0,x.shape[1],loop):
            end=min(off+loop,x.shape[1])
            y[:,:end-off]+=x[:,off:end]
        x=y
    x=filt(x,31,'highpass')
    x=np.tanh(x/max(.01,np.percentile(np.abs(x[:,::3]),99.95)*1.27))
    x=normalize(x,gain)
    path=ROOT/path
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm=np.asarray(np.rint(x.T*32766),dtype='<i2')
    if path.suffix==".ogg":
        subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(SR),'-ac',str(x.shape[0]),'-i','pipe:0','-c:a','libvorbis','-q:a','5',str(path)],input=pcm.tobytes(),check=True)
    else:
        with wave.open(str(path),'wb') as f:
            f.setparams((x.shape[0],2,SR,0,'NONE','NONE'))
            f.writeframes(pcm.tobytes())
    print(path.name,'%.1f s, RMS %.1f dB'%(x.shape[1]/SR,20*np.log10(np.std(x)+1e-9)),flush=True)


def partials(t,f,ratios,gains,rates,offset=0):
    out=np.zeros_like(t)
    for ratio,gain,rate in zip(ratios,gains,rates):
        if ratio*f<17600:
            out+=gain*np.sin(TAU*(ratio*f+offset)*t)*np.exp(-rate*t)
    return out


def bell(t,f,rate=1.0):
    """Hum, prime, tierce, quint, nominal and uneven upper partials."""
    ratios=(.501,1,1.191,1.506,2.008,2.52,2.721,3.011,3.311,3.98,4.225,5.44,6.04,6.27,8.87,10.13)
    gains=(.53,1,.53,.2,.64,.46,.21,.28,.36,.16,.24,.13,.16,.08,.07,.05)
    rates=np.array((.88,.95,1.14,2.2,1.34,2.5,2.4,2.65,2.7,3,3.1,5.2,6,6.1,9,12))*rate
    s=partials(t,f,ratios,gains,rates)
    s+=partials(t,f*1.0016,ratios,gains,rates*1.35,.26)*.57
    return s*fade(t,.002,.4)


def musicbox(t,f):
    a=partials(t,f,[1,2.008,3.05,4.116,5.71,8.2],[1,.43,.24,.15,.16,.065],[1.3,2.4,4,5,7.5,9.5])
    a+=partials(t,f*1.0021,[1,2,3.08],[.49,.22,.09],[2,2.8,3.9])
    return a*fade(t,.004,.26)


def piano(t,f):
    sig=np.zeros_like(t)
    for i in range(1,13):
        r=i*math.sqrt(1+.00028*(i*i-1))
        if f*r>14500:
            break
        s=np.sin(t*TAU*f*r)+.52*np.sin(t*TAU*(f*r*1.0011+0.26))
        sig+=s*np.exp(-t*(1.33+i*.37+f/1510))/i**1.16
    return sig*fade(t,.002,.15)


def lute(t,f,rng):
    length=round(SR/f)
    # A short plucked waveguide with a frequency-dependent loss filter.
    a=np.zeros_like(t)
    a[:length]=rng.standard_normal(length)
    a[1:length]-=a[:length-1]*0.43
    b=1.0-2.35/f
    y=signal.lfilter([1],np.r_[1,np.zeros(length-2),-b*.21,-b*.58,-b*.21],a)
    return filt(y,min(7100,2200+f*4))*fade(t,.0018,.13)


def ensemble(t,f,rng,voice):
    is_string=voice in ('bow','solo','pluck')
    bowed=voice=='bow'
    choir=voice=='choir'
    count=5 if choir or bowed else 2 if voice=='organ' else 1
    mix=np.zeros_like(t)
    # Independent drift, bow onset and vibrato for each desk.
    for i in range(count):
        drift=np.interp(t,np.arange(0,t[-1]+.13,.13),rng.normal(0,.0016 if is_string else .0010,len(np.arange(0,t[-1]+.13,.13))))
        vib=(.0048 if is_string else .0031)*np.minimum(t/.28,1)*np.sin(TAU*rng.uniform(4.87,5.98)*t+i*1.5)
        pitch=f*(1+drift+(i-(count-1)/2)*.0025+vib-.013*np.exp(-t*38))
        if voice=='organ':
            pitch=f*(1+.0014*(i-.5)+drift*.18)
        phase=np.cumsum(pitch/SR)+rng.random()
        if is_string or choir:
            wavelet=2*(phase-np.floor(phase)) - 1
            if choir:
                wavelet+=0.17*np.sin(phase*TAU*2)
            mix+=wavelet
        else:
            for ratio,amp in [(1,1),(2,.51),(3,.21),(4,.19),(6,.12),(8,.044)]:
                mix+=np.sin(phase*TAU*ratio)*amp
    if is_string or choir:
        if choir:
            formants=[(460,1.0,4),(880,.52,7),(2310,.08,4),(2820,.07,4)]
            s=filt(mix,700)*.29
        else:
            formants=[(325,.32,2),(520,.47,2),(1140,.56,3),(1830,.5,2),(2760,.43,2),(4240,.25,4)]
            s=filt(mix,2200)*.48
        for freq,amp,q in formants:
            b,a=signal.iirpeak(freq,q,SR)
            s+=signal.lfilter(b,a,mix)*amp
        mix=filt(s,3200 if choir else 6100)
        if is_string:
            mix+=noise(rng,t,1200,6000)*(.021+.074*np.exp(-t*13))
        else:
            mix+=noise(rng,t,600,2300)*.009
    attack={'bow':.156,'pluck':.016,'solo':.066,'organ':.048,'choir':.34}[voice]
    release={'bow':.24,'pluck':.112,'solo':.138,'organ':.096,'choir':.46}[voice]
    a=fade(t,min(t[-1]*.31,attack),min(t[-1]*.57,release))
    if voice=='pluck':
        a*=np.exp(-t*6.8)
    else:
        a*=.87+.091*np.sin(t*4.56+.6)+.07*np.sin(t*7.41)
    return mix*a


def drum(voice,t,rng):
    if voice=='boom':
        s=sweep(t,138,52,28)*np.exp(-t*4.7)+sweep(t,173,84,12)*np.exp(-t*6.5)*.41
        s+=.26*noise(rng,t,90,418)*np.exp(-t*10)+.17*noise(rng,t,200,3800)*np.exp(-t*46)
    elif voice=='tom':
        s=sweep(t,257,108,51)*np.exp(-t*8.2)+.53*sweep(t,207,142,48)*np.exp(-t*12)
        s+=.41*noise(rng,t,180,1820)*np.exp(-t*23)
    elif voice=='brush':
        s=noise(rng,t,1400,10200)*np.exp(-t*11)+noise(rng,t,320,900)*np.exp(-t*19)*.68
        s+=sweep(t,284,182,46)*np.exp(-t*19)*1.23
    else:
        s=noise(rng,t,4270,16500)*np.exp(-t*3.9)
        s+=noise(rng,t,990,9500)*np.exp(-t*2.7)*.43
    return s*fade(t,.0016,.074)


@lru_cache(maxsize=340)
def note(voice,pitch,length):
    rng=np.random.default_rng(pitch+sum(map(ord,voice))*73)
    f=hz(pitch)
    t=timebase(length)
    if voice=='chime':
        x=bell(t,f)
    elif voice=='box':
        x=musicbox(t,f)
    elif voice=='lute':
        x=lute(t,f,rng)
    elif voice=='piano':
        x=piano(t,f)
    elif voice in ('boom','tom','brush','wash'):
        x=drum(voice,t,rng)
    else:
        x=ensemble(t,f,rng,voice)
    # Calibrate at onset, retaining musical dynamics.
    window=x[:min(len(x),int(SR*.41))]
    return np.asarray(x/max(np.std(window),.00001),dtype=np.float32)

