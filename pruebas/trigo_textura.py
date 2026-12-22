import sys, numpy as np, math, cairocffi as cairo
sys.path.insert(0,'/home/claude/cardakar/pruebas/ciudad'); from texturas import guarda, ruido
N=512; r=np.random.default_rng(2); s=cairo.ImageSurface(cairo.FORMAT_ARGB32,N,N); c=cairo.Context(s); c.set_source_rgb(.36,.22,.05); c.paint()
for capa in range(3):
    for k in range(1500 if capa<2 else 1100):
        x,y,a=r.uniform(0,N),r.uniform(0,N),r.uniform(0,math.pi); L,w=r.uniform(12,17),r.uniform(5.2,7.0); t=[.62,.82,1.0][capa]*r.uniform(.86,1.08); col=np.array([(.95,.70,.26),(.90,.62,.20),(.99,.79,.38)][r.integers(3)])*t
        for ox in (-N,0,N):
            for oy in (-N,0,N):
                if not(-20<x+ox<N+20 and -20<y+oy<N+20): continue
                c.save(); c.translate(x+ox,y+oy); c.rotate(a); c.save(); c.scale(L,w); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgb(*(col*.55)); c.fill(); c.save(); c.translate(-.6,-.9); c.scale(L*.90,w*.80); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgb(*np.minimum(col,1)); c.fill(); c.save(); c.translate(-2,-w*.34); c.scale(L*.55,w*.26); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgb(*np.minimum(col*1.22,1)); c.fill(); c.set_source_rgb(*(col*.62)); c.set_line_width(1.1); c.move_to(-L*.8,w*.22); c.line_to(L*.8,w*.22); c.stroke(); c.restore()
a=np.ndarray((N,N,4),np.uint8,s.get_data())[:,:,2::-1].astype(np.float32)/255; a=a*(.86+.28*ruido(N,N,3,4,5))[...,None]; guarda('t_trigo',a)
