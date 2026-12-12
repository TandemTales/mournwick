"""Eight calls that announce the warden interludes."""
from foley import *


def call(t, low, high, end, rough, rate):
    line=env(t,[(0,low),(.14,low*1.03),(.38,high),(.65,high*.91),(.96,end),(1.6,end*.73)])
    drift=ndimage.gaussian_filter1d(rng.standard_normal(len(t)),36.)
    freq=line*(1+.023*np.sin(TAU*t*rate)+.31*rough*drift)
    y=oscillator(freq)+.75*oscillator(freq*1.5)+.48*oscillator(freq*.5)
    y+=noise(rng,t,190,1800)*.23*rough
    y=filt(np.tanh(y*1.46),[end*.42,min(6100.,max(high,low)*11.)],'bandpass')
    y*=.87+rough*.22*np.sin(TAU*t*(rate+3))
    return y*env(t,[(0,0),(.14,.48),(.26,.33),(.38,1),(.7,.78),(1.19,.23),(1.48,0)])


def calls():
    t = timebase(1.81)
    sea=call(t,84,111,68,.53,7)
    sea+=.34*bell(t,hz(36))+.17*air(t,1510,459,1.23)
    save('voice0',sea*fade(t,.019,.27),2.49,.58,.71)
    stag=call(t,137,411,189,1.32,17)
    stag+=.69*call(t,69,218,87,1.16,11)+.16*noise(rng,t,123,883)*np.exp(-np.abs(t-.41)*4)
    save('voice1',stag*fade(t,.087,.47),2.98,.67,.75)
    tone=call(t,317,563,453,.24,5)+.74*call(t,255,423,328,.15,5.3)
    for i in range(24):
        u=np.maximum(0,t-rng.uniform(0,.76))
        tone+=oscillator((325+u*647)*rng.uniform(1.3,3.1))*np.exp(-u*23)*np.minimum(1,u*120)*.095
    save('voice2',tone*fade(t,.041,.66),3.56,.73,.72)
    kiln=call(t,43,66,38,1.91,18)
    kiln+=partials(t,hz(40),[1,1.417,2.091,3.432,5.331],[1,.78,.56,.65,.4],[2.,2.4,2.8,3.4,5])
    kiln+=.18*noise(rng,t,73,1100)*np.exp(-t*1.93)+.25*scatter(t,29,.68,751)
    save('voice3',kiln*fade(t,.017,.42),2.81,.49,.83)
    glass=np.zeros_like(t)
    for i,n in enumerate([55,62,67,70,74,79,82,86]):
        u=t-i*.079
        glass+=bell(np.maximum(0,u),hz(n),1.3)*(.91**i)*(u>0)
    glass+=call(t,234,391,466,.13,4.86)+scatter(t,63,.58,2687)*.29
    save('voice4',glass*fade(t,.021,.63),3.72,.72,.74)
    clock=call(t,76,136,86,.74,29)*.53
    for j in range(8):
        u=t-.77*(1.-(.731**j))
        pos=np.maximum(0,u)
        clock+=partials(pos,hz(40+j*5),[1,2.78,4.41,6.43],[1,.42,.78,.63],[6.,15.,23.,16.])*(u>=0)
        clock+=thump(pos,119+4.*j)*(u>=0)*.61
    save('voice5',clock*fade(t),2.41,.53,.81)
    flock=call(t,367,793,281,1.7,33)+.55*call(t,157,387,121,1.08,14)
    for i in range(5):
        u=np.maximum(0,t-i*.14)
        flock+=call(u,rng.uniform(550,720),675,280+18*i,1.74,21+i*3)*.37
    save('voice6',flock*fade(t,.09,.44),3.23,.69,.68)
    dark=call(t,84,57,42,1.19,21)+call(t,279,161,110,.33,8)
    dark+=bell(t,hz(38))*.56+bell(t,hz(57))[::-1]*fade(t,.01,.11)*.57
    dark+=noise(rng,t,52,278)*.25*np.exp(-np.abs(t-.52)*4)
    save('voice7',dark*fade(t,.017,.38),3.51,.78,.84)

if __name__=='__main__':
    calls()

