"""Location-specific footfalls, puzzle notes and acoustic warning cues."""
from foley import *


def surface():
    for step in range(2):
        t=timebase(.33)
        low=thump(t,127+14*step)*.60
        click=scatter(t,8,.031,2343)*.19
        # Slight differences between a heel and a toe hitting the surface.
        skid=noise(rng,t,910,6440)*np.exp(-abs(t-.064-step*.025)*33)*.21
        stone=low+click+skid+noise(rng,t,108,1090)*.19*np.exp(-t*22)
        save("stone"+str(step),stone*fade(t,.002,.135),.73,.23,.60)
        wood=low*.52+partials(t,209-16*step,[1,1.19,2.78,4.73,5.43],
                         [1,.41,.65,.31,.29],[28,39,48,61,102])
        wood+=noise(rng,t,250,2014)*.19*np.exp(-t*28)+skid*.56
        save("board"+str(step),wood*fade(t,.002,.18),.48,.13,.61)
        frost=filt(skid+.15*noise(rng,t,210,1705)*np.exp(-t*14),4150)
        frost+=scatter(t,14,.12,1245)*.087+low*.36
        save("snow"+str(step),frost*fade(t,.009,.13),.49,.13,.58)
        grid=low*.52+click*.91+skid*.7
        grid+=partials(t,293+31*step,[1,2.79,3.76,5.31,6.78],
                       [.43,.34,.26,.19,.13],[20,26,17,27,31])
        save("iron"+str(step),grid*fade(t,.002,.15),.96,.32,.61)


def votives():
    t=timebase(2.4)
    for n,pitch in enumerate([62,65,69]):
        # A minor chord. The upper resonances stay in tune when the three
        # bells are struck together by one peal.
        f=hz(pitch)
        y=bell(t,f,1.34)+.18*bell(t,f/2,1.46)
        y+=noise(rng,t,700,3840)*np.exp(-t*146)*.31
        save("votive"+str(n),y*fade(t,.001,.32),2.52,.48,.69)


def warnings():
    t=timebase(.43)
    a=air(t,57,5020,.28)*.38+thump(t,96,.37)
    save("draft",a*fade(t,.046,.18),1.05,.23,.63)
    t=timebase(1.37)
    a=noise(rng,t,530,4502)*.17+noise(rng,t,94,384)*.67
    a*=env(t,[(0,0),(.038,1),(.18,.57),(.49,.85),(.99,.47),(1.32,0)])
    save("blaze",(a+thump(t,62,.88))*fade(t),1.61,.25,.81)
    b=noise(rng,t,250,6294)*np.exp(-t*6)*.51+thump(t,82,.61)
    for k in range(37):
        z=np.maximum(0,t-rng.uniform(.015,.71))
        b+=sine(z,rng.uniform(278,1760)+310*z)*np.exp(-z*39)*rng.uniform(.04,.31)
    save("splash",b*fade(t,.004,.27),1.53,.44,.8)
    a=partials(t,233.1,[1,2,2.71,4,5.33,6.2],[1,.43,.24,.15,.13,.05],[2.2,3.3,2.8,5,7,14])
    save("prism",(a+air(t,2767,253,.42)*.36)*fade(t,.01,.56),2.61,.49,.67)
    t=timebase(4.8)
    clouds=env(t,[(0,0),(.051,.83),(.18,.54),(.37,1),(.68,.42),(1.21,.49),(1.46,.31),
                  (2.12,.37),(2.29,.31),(2.92,.078),(3.33,.18),(4.8,0)])
    rumble=noise(rng,t,31,97)*.94+noise(rng,t,73,248)*.23
    rumble+=np.exp(-t*3.9)*noise(rng,t,164,2787)*.58
    save("thunder",rumble*clouds*fade(t,.014,.47),2.13,.44,.8)
    t=timebase(1.3)
    x=thump(t,81,.74)+scatter(t,27,.16,1145)*.49
    x+=noise(rng,t,246,1903)*np.exp(-t*6.9)*.21+bell(t,146.8,2.27)*.33
    save("unseal",x*fade(t,.002,.29),1.97,.37,.74)


if __name__ == "__main__":
    surface()
    votives()
    warnings()

def bestiary():
    t=timebase(.71)
    paper=air(t,1310,4921,.29)*.08
    for i in range(8):
        r=rng.uniform(.02,.44)
        paper+=noise(rng,t,980,8120)*np.exp(-np.abs(t-r)*44)*rng.uniform(.22,.54)
    paper+=noise(rng,t,113,751)*np.exp(-np.abs(t-.19)*21)*.48
    save("paper",paper*fade(t,.01,.18),1.18,.21,.74)
    t=timebase(1.14)
    snap=thump(t,83,.69)+noise(rng,t,164,819)*.16*np.exp(-t*1.81)
    for k in range(15):
        u=t-(.025+.86*(k/15)**.83)
        tap=partials(np.maximum(u,0),214+k*8,[1,3.11,5.13,6.31],[.75,.29,.32,.18],[70,91,74,119])
        snap+=tap*(u>0)*(.93-.041*k)
    save("ratchet",snap*fade(t,.002,.23),1.57,.38,.74)

if __name__ == "__main__":
    bestiary()

