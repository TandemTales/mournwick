"""Synthetic foley and ambiences. Deterministic original sources at 44.1 kHz."""
from instruments import *
rng=np.random.default_rng(11734)


def save(name,x,tail=1,wet=.23,peak=.83):
    if tail:
        x=room(x,tail,wet)
        if x.ndim>1:
            x=x.mean(axis=0)
    write_audio(Path("audio")/(name+".wav"),x,gain=peak)


def sine(t,freq):
    return np.sin(TAU*freq*t)


def thump(t,f,amp=1.0):
    return amp*(sweep(t,3.6*f,f,44)*np.exp(-t*9.3)+noise(rng,t,240,1600)*.27*np.exp(-t*38))


def scatter(t,number,duration,freq):
    x=t*0.0
    for j in range(number):
        u=t-rng.uniform(0,duration)
        f=rng.uniform(.73,1.72)*freq
        x+=sine(u,f)*np.exp(-np.maximum(u,0)*rng.uniform(15,55))*(u>0)*rng.uniform(.053,.49)
    return x


def air(t,f1,f2,tm):
    # Downward-moving band of air with a soft pressure component.
    x=np.zeros_like(t)
    for n in range(8):
        a=n/7
        f=math.exp(math.log(f1)*(1-a)+math.log(f2)*a)
        x+=noise(rng,t,f*.67,min(17800,f*1.43))*np.exp(-((t-tm*a)/(.16*tm))**2)
    return x


def foley():
    t=timebase(.34)
    save('step',(thump(t,124)*.91+noise(rng,t,548,4300)*.4*np.exp(-t*37)+scatter(t,8,.07,880)*.12)*fade(t,.003,.12),.72,.17,.58)
    save('land',(thump(t,71)+.25*noise(rng,t,370,1610)*np.exp(-t*12)+scatter(t,7,.13,1603)*.07)*fade(t),1.1,.16)
    save('jump',(air(t,250,1680,.19)*.22+sweep(t,89,291,12)*.21)*fade(t,.045,.22),.72,.16)
    t=timebase(.5)
    save('rush',(air(t,1840,170,.35)*.56+thump(t,62)*.35+noise(rng,t,4200,10000)*.126)*fade(t,.026,.34),1.24,.27)
    save('lash',(air(t,403,3711,.124)*.37+air(t,1140,137,.31)*.21+
            noise(rng,t,95,11500)*np.exp(-np.abs(t-.113)*105)*.78+
            sine(t,104)*np.exp(-np.abs(t-.124)*58)*1.12+
            .22*sine(t,1640)*np.exp(-np.abs(t-.117)*26))*fade(t,.023,.233),.87,.18)
    save('cut',(noise(rng,t,138,4180)*.43*np.exp(-t*32)+thump(t,67)+scatter(t,11,.056,2440)*.17)*fade(t,.001,.18),.95,.21)
    save('break',(noise(rng,t,170,3300)*.53*np.exp(-t*14)+thump(t,54)+scatter(t,8,.09,488)*.28+sweep(t,1020,84,17)*.29*np.exp(-t*10))*fade(t,.001,.17),1.46,.33)
    save('glass',(scatter(t,62,.23,2940)+scatter(t,16,.33,6500)*.58+thump(t,389,.5))*fade(t,.002,.16),1.31,.24)
    save('crack',(scatter(t,18,.16,725)+thump(t,105,1.26)+noise(rng,t,750,5109)*.37*np.exp(-t*16))*fade(t),1.03,.24)
    save('empty',(sine(t,168)+.5*sine(t,214))*np.exp(-t*21)*fade(t,.01,.19),.3,.18,.42)
    t=timebase(1.1)
    save('link',(.24*scatter(t,14,.122,3187)+.72*bell(t,hz(78),2.9)+thump(t,150,.68))*fade(t,.003,.25),1.48,.32)
    save('pick',musicbox(t,hz(86)),1.16,.34,.54)
    save('hover',musicbox(t,hz(74))*np.exp(-t*9.5),.78,.26,.48)
    save('select',musicbox(t,hz(69))+.7*musicbox(np.maximum(0,t-.062),hz(76)),1.53,.31,.6)
    save('cast',(air(t,2180,274,.53)*.37+sweep(t,843,124,5)*.21+thump(t,73,.85))*fade(t,.023,.66),1.32,.32)
    save('draw',(air(t,103,2718,.67)*.23+noise(rng,t,215,422)*.31+oscillator(72+t*91)*.34)*fade(t,.53,.58),1.61,.4)
    save('hurt',(sweep(t,375,57,8)+sweep(t,232,46,11)+noise(rng,t,149,1542)*.51)*np.exp(-t*5.2)*fade(t,.006,.44),1.21,.25)
    save('slam',(thump(t,53,1.2)+noise(rng,t,40,398)*np.exp(-t*4)*.45+scatter(t,27,.31,474)*.21)*fade(t),1.98,.42)
    save('sink',(air(t,3200,50,.41)*.31+noise(rng,t,250,4420)*np.exp(-t*3.5)*.38+thump(t,48,.67))*fade(t,.03,.44),1.64,.57)
    # Resonant breaths, rough subharmonics and air form the creature voices.
    for name,dur,f1,f2,rate in [('caw',.48,765,362,35),('snarl',.53,137,65,21),('roar',1.59,112,42,17)]:
        t=timebase(dur)
        drift=ndimage.gaussian_filter1d(rng.standard_normal(len(t)),14)
        freq=(f2+(f1-f2)*np.exp(-t*2.2/dur))*(1+.061*np.sin(TAU*t*rate)+.39*drift)
        a=oscillator(freq)+oscillator(freq*1.48)*.58+noise(rng,t,98,2801)*.29
        x=filt(np.tanh(2.6*a),[f2*.9,2800],'bandpass')
        x*=.7+.28*np.sin(TAU*t*rate)
        save(name,x*fade(t,.19*dur,.41*dur),dur+1,.47)
    for name,pitches,wait in [('letter',[69,74,76,81,89],.126),('heal',[69,77,81],.09),('rest',[50,57,65,74],.15),
                              ('win',[50,57,65,69,74,81],.197),('lost',[50,49,45],.38)]:
        t=timebase(2.5)
        s=t*0.0
        for j,p in enumerate(pitches):
            u=np.maximum(0,t-j*wait)
            s+=(musicbox(u,hz(p)) if p>65 else bell(u,hz(p),1.5))*.81**j
        save(name,s,2.14,.49)
    t=timebase(3.05)
    save('peal',bell(t,hz(50))+thump(t,54,1.98)+air(t,3200,148,.57)*fade(t,.064,.94)*.34,2.31,.52)
    save('vanish',(bell(t,hz(38))*.77+bell(t,hz(57))*0.53+noise(rng,t,70,715)*np.exp(-t*1.98)+thump(t,61,1.49))*fade(t),3.08,.68)
    save('tower',bell(t,hz(43))+.43*bell(t,hz(50)),3.49,.65)


def ambience(name):
    t=timebase(23.0)
    stereo=[]
    for i in range(2):
        breeze=env(t,[(0,.38),(3,.77),(7,.52),(9,.73),(13,.13),(16,.75),(20,.91),(23,.38)])
        s=noise(rng,t,56,214)*.45*breeze+noise(rng,t,194,617)*.12
        if name=='rain':
            s+=noise(rng,t,830,7900)*(.087+breeze*.116)
            for _ in range(493):
                n=rng.integers(0,len(t)-3000)
                f=rng.uniform(610,5600)
                s[n:n+3000]+=noise(rng,t[:3000],f,f*1.5)*np.exp(-t[:3000]*116)*rng.uniform(.07,.39)
        elif name=='air':
            s+=noise(rng,t,283,366)*.21*breeze+noise(rng,t,1200,3416)*breeze*.08
            s+=oscillator(212+6*breeze)*.087*breeze
        elif name=='furnace':
            s+=noise(rng,t,45,116)*.66+noise(rng,t,250,2000)*.16
            for _ in range(140):
                n=rng.integers(0,len(t)-2500)
                s[n:n+2500]+=rng.uniform(.3,.9)*noise(rng,t[:2500],616,6710)*np.exp(-t[:2500]*178)
        else:
            s+=noise(rng,t,137,147)*.19+noise(rng,t,295,302)*.08
            s+=noise(rng,t,70,124)*.56
            for _ in range(19):
                n=rng.integers(0,len(t)-SR)
                s[n:n+SR]+=sweep(t[:SR],rng.uniform(380,665),1270,37)*fade(t[:SR])*np.exp(-t[:SR]*19)*rng.uniform(.31,.91)
        stereo.append(s*fade(t,.22,.22))
    write_audio(Path('music')/(name+'.ogg'),np.stack(stereo),len(t),.66)


if __name__=='__main__':
    foley()
    for name in ['rain','air','furnace','vault']:
        ambience(name)

