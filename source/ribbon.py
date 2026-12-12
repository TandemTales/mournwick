"""Quieter variations of the bell cord in continuous movement."""
from foley import *

def draw_loop():
    for n in range(4):
        t=timebase(.39)
        t0=[.079,.098,.087,.11][n]
        # A quick silk catch and the broad rush of air are independent.
        flick=noise(rng,t,1230,9740)*np.exp(-np.abs(t-t0)*149)*.77
        rush=noise(rng,t,[302,410,346,462][n],[1880,2240,2800,3260][n])*.21
        rush*=np.exp(-((t-(t0-.018))/.055)**2)
        cloth=noise(rng,t,63,526)*np.exp(-((t-(t0+.014))/.062)**2)*.29
        pop=thump(np.maximum(t-t0,0),[120,77,93,143][n],.75)*(t>t0)*np.exp(-np.abs(t-t0)*39)
        tail=noise(rng,t,2100,4420)*np.exp(-np.abs(t-t0-.038)*49)*.079
        gold=partials(t, [1224,1398,1451,1071][n],[1.,1.49,2.05],[.091,.056,.028],[13,20,33])
        gold*=env(t,[(0,0),(t0-.012,0),(t0,.9),(.31,.0)])
        save("ribbon"+str(n), (flick+rush+cloth+pop+tail+gold)*fade(t,.031,.192),
             .53,.138,[.68,.62,.64,.72][n])

if __name__=='__main__':
    draw_loop()

