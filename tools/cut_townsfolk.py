#!/usr/bin/env python3
"""First cut of a townsman from his turnaround sheet (assets/art/characters/townsfolk/source/<who>_turnaround.png): writes
<who>_drawn.png beside it, which make_townsfolk_art.py dresses the knight's body with: eight heads (28 x 24) in the first row, eight
fronts of his clothes (15 x 10) in the second, seen from south, south-east, east, ... south-west.
Then the picture is worked over by hand (the TOUCH table here): cutting again keeps those.  Run: python3 tools/cut_townsfolk.py [who ...]
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as N
from pathlib import Path
S=str(Path(__file__).resolve().parent.parent/"assets/art/characters/townsfolk/source")+"/"
EY=dict(perrin=(167,802),godric=(160,783),hob=(193,826),rowan=(187,817),aldous=(193,823),bart=(169,773),jocelin=(183,814),ansel=(197,823),tam=(169,807),wat=(159,775),hodge=(200,831),edmund=(179,793),garrick=(171,789),edith=(193,814),oswin=(187,813),isolde=(180,817),lucan=(187,814),barnaby=(171,792),wilkin=(136,770),osric=(216,841))
LAST=dict(perrin=31,godric=32,hob=30,rowan=29,aldous=31,bart=31,jocelin=29,ansel=29,tam=31,wat=33,hodge=30,osric=30,edmund=31,garrick=31,edith=30,oswin=30,isolde=30,lucan=32,barnaby=30,wilkin=32)  # the row of his chin
def fgmask(w):
    a=np.array(Image.open(S+w+"_turnaround.png").convert("RGB")).astype(float)
    bg=np.median(a[:, :30].reshape(-1,3),0)
    sat=np.ptp(a,-1)
    near=(np.abs(a-bg).max(-1)<17)&(sat<14)
    l,n=N.label(near); s=N.sum(near,l,range(1,n+1)); back=np.isin(l,[i+1 for i,v in enumerate(s) if v>800])
    fg=N.binary_opening(~back,iterations=2)
    return a,fg
def boxes(fg):
    m=N.binary_closing(fg,iterations=4); l,n=N.label(m); o=N.find_objects(l); s=N.sum(m,l,range(1,n+1))
    b=[(o[i][1].start,o[i][0].start,o[i][1].stop,o[i][0].stop) for i in range(n) if s[i]>30000]
    return sorted(b,key=lambda q:(q[1]>400,q[0]))
def cell(a,fg,x0,y0,x1,y1,need=.5):
    x0,y0,x1,y1=[int(round(v)) for v in (x0,y0,x1,y1)]
    m=fg[max(y0,0):y1,max(x0,0):x1]
    if m.size==0 or m.mean()<need: return None
    c=a[max(y0,0):y1,max(x0,0):x1][m]
    lum=c@[.3,.59,.11]; t=np.percentile(lum,58); d=np.abs(lum-t)
    return np.median(c[d<=np.percentile(d,45)],0)
def mute(c,k=.74):
    """As quiet, and as light, as the knight and the farmer are."""
    c=255*(c/255)**.80
    g=c@np.array([.3,.59,.11]); return g+(c-g)*k
def run(w,sh=17.5,sb=25.):
    a,fg=fgmask(w); B=boxes(fg)
    H=np.zeros((8,24,28,4)); C=np.zeros((8,10,15,4)); info=[]
    for i,(x0,y0,x1,y1) in enumerate(B):
        ey=EY[w][i//4]; foot=y1
        f=fg[foot-60:foot,x0:x1]; xs=np.nonzero(f.any(0))[0]; fc=x0+(xs.min()+xs.max())/2
        band=fg[int(ey-5):int(ey+60),x0:x1]; xs=np.nonzero(band.mean(0)>.25)[0]; L,Rr=x0+xs.min(),x0+xs.max()
        # x of column 24
        if i in(0,4): cx=(L+Rr)/2
        elif i<4: cx=Rr-(7. if i<3 else 6.)*sh
        else: cx=L+(7. if i>5 else 6.)*sh
        for y in range(24):       # rows 10..33
            for x in range(28):   # cols 10..37
                X=cx+(x+10-24)*sh; Y=ey+(y+10-24.5)*sh
                if Y<y0-sh*.6 or y+10>LAST[w]: continue
                c=cell(a,fg,X,Y,X+sh,Y+sh)
                if c is not None: H[i,y,x]=(*mute(c),255)
        for y in range(10):
            for x in range(15):
                X=fc+(x-7.5)*sb; Y=foot-341+y*sb
                c=cell(a,fg,X,Y,X+sb,Y+sb)
                if c is not None: C[i,y,x]=(*mute(c),255)
        info.append((cx,fc))
    return H,C
# ---------------------------------------------------------------- worked over by hand

SKINS=dict(  # t u v V r: shade to light, and red
    perrin="8a6654 b08870 c9a088 d6b09a c48a78",godric="7c5340 a87859 bf8d6a cda07c a8705a",hob="885c46 b8886c c99a7c d6ac8e c48068",
    rowan="6e4834 9c6c4e b07e5c bd8c68 a86c54",aldous="8c6c58 bc9478 d2a98c deb89a cc8a74",bart="94644e c08c70 d0a084 dcb094 c47c68",
    jocelin="94684e c89478 dcaa8a e6b898 cc8070",ansel="986c58 cc9c84 e0b298 e8bea6 dc9c88",tam="7c5a48 a87e64 c49a7a d0a888 b8846c",
    wat="946048 c08a70 d09c84 daaa92 c87c68",hodge="84583f b88668 cc9c7c d8ac8c c8846e",
    edmund="885f46 b5876a c79a79 d3a98a be8068",garrick="8a604a b88a70 c99d82 d6ac92 c08068",edith="94684e cc9c7c deb192 e8bfa2 d0887a",
    oswin="74503a a0744f b88a62 c89c74 b0704e",isolde="9c7868 d4b098 e6c8b0 f0d6c2 cc8a80",lucan="90604a c8987c dab094 e4bea4 c87c68",barnaby="96664c c8927a d8ab8e e4bca0 cf7f6c",wilkin="8a5a48 bd8468 cf9a7a dcb090 b8614f")
MORE=dict(  # E his eyes, b his brows; m a moustache, W teeth, k the gap, g G gold, i iron, h a hood
    perrin="E5c6670 b8c8880 h5a5b62",godric="E4a2e22 b2a201c i9a9c9c",hob="E5a3c24 b8c5232 m7a4628 We6dac4 k3a2018",
    rowan="E44523a b38201a",aldous="E5a4030 b8e8478",bart="E94644e b5a4030 m4a3224",jocelin="E5a3a22 b4a3024 ga4804c Gd0ac6c",
    ansel="E4c5668 b86683e",tam="E6e5230 b4c4640",wat="E4c6470 b9c5430",hodge="E5a4426 b5c3c28 h6c6446 wd8ccb0 ya08468",
    edmund="E5a3c24 b6a5844 ca04434",garrick="E52647a b2c2420",edith="E5e5c30 b6a4228",oswin="E7a4e20 b2e1e16 We6dac4",
    isolde="E5c7486 b1c1818 sc8c6c2 ga88844",lucan="E4c6e3c b7a3c1c m7a3c1c We6dac4",barnaby="E4e4224 ba07c48 yd0ac58",wilkin="E4c7a94 b84807a m968f86 Wc4b8a0 k3a1c18 la87a30 d6e685f")
FACE={  # his eyes as the knight has them: a dark dash, the iris under it; brows a row higher
    0:[(22,21,"bb...bb"),(23,21,"vvvvvvv"),(24,21,"KKvVvKK"),(25,21,"uEvuvEu")],
    1:[(22,25,"bb..b"),(23,25,"vvvvv"),(24,24,"vKKvvK"),(25,24,"vuEvvE")],
    2:[(22,27,"bb"),(23,27,"vv"),(24,27,"KKv"),(25,27,"uEv")],
    6:[(22,19,"bb"),(23,19,"vv"),(24,18,"vKK"),(25,18,"vEu")],
    7:[(22,19,"b..bb"),(23,19,"vvvvv"),(24,19,"KvvKKv"),(25,19,"EvvEuv")]}
# KEEP: who -> eight views: "row:from-to" what of that row is his head (the rest is his shoulders); rows after the last named go
KEEP=dict(
    wilkin="28:12-39 29:21-27 30:22-26 31:23-25|28:12-39 29:24-30 30:24-30 31:26-29|28:12-39 29:25-28 30:25-29 31:27-28|28:12-39|28:12-39|28:12-39 29:20-23 30:19-22|28:12-39 29:17-22 30:18-21 31:19-20|28:12-39 29:18-25 30:20-25 31:21-23",
    barnaby="28:19-29 29:21-27|28:20-29 29:22-29|28:23-29 29:25-28|27:12-39|27:12-39|27:12-39 28:17-21|28:18-24 29:19-22|28:18-27 29:18-25",
    perrin="27:17-30 28:18-30 29:18-29 30:19-29|28:18-28 29:19-28 30:19-28|28:19-28 29:20-28 30:20-27|28:18-28 29:18-27|28:17-30|28:18-28 29:18-27|28:18-28 29:18-28 30:19-28|28:18-28 29:18-28 30:18-27",
    godric="28:19-28 29:20-28 30:21-27 31:22-26 32:23-25|28:17-29 29:22-29 30:24-29 31:25-28 32:26-28|28:17-30 29:26-30 30:27-30 31:28-30 32:28-29|28:18-28 29:18-21 30:19-20|28:21-25 29:21-25 30:22-24|28:26-30 29:26-30 30:28-30|28:17-25 29:17-20 30:17-20 31:17-19 32:18-19|28:17-24 29:17-23 30:18-22 31:18-21 32:19-20",
    hob="28:20-28|28:22-29|28:24-29|27:12-39|27:12-39|27:12-39|28:19-24|28:20-26",
    rowan="25:18-31 26:19-31 27:19-31 28:21-28|27:16-29 28:22-28|27:23-29 28:24-29|25:12-27 26:12-25 27:12-25 28:19-25|25:12-28 26:12-28 27:20-27 28:20-27|27:27-32 28:28-32|27:18-23 28:18-20|28:20-24",
    aldous="28:17-30 29:19-28 30:21-26 31:22-25|28:17-28 29:23-28 30:24-27 31:24-27|28:16-29 29:25-29 30:26-29 31:26-28|28:12-39|28:12-39|28:12-39|28:18-32 29:18-21 30:18-20 31:19-20|28:18-31 29:19-24 30:20-23 31:20-23",
    bart="28:19-28 29:19-28 30:20-27|28:21-29 29:21-29 30:22-28|28:24-30 29:25-29 30:25-28|28:19-28|28:19-28|28:18-27|28:17-25 29:18-23 30:18-23|28:19-28 29:20-28 30:20-27",
    jocelin="28:12-39|28:12-39|28:12-39|29:12-39|29:12-39|29:26-32|28:12-39|28:12-39",
    ansel="28:20-28|28:12-39|28:12-39|28:12-39|28:12-39|28:12-39|28:12-39|28:12-39",
    tam="28:17-30 29:18-29 30:19-28|28:17-30 29:18-30 30:20-29|28:16-28 29:16-27 30:18-27|28:16-29 29:16-29 30:17-28|28:16-31 29:16-30 30:17-29|29:18-30 30:19-30|29:18-29 30:19-29|29:17-28 30:18-28",
    wat="28:17-29 29:18-28 30:19-28 31:20-27 32:21-26 33:22-25|28:22-30 29:22-30 30:23-30 31:24-30 32:25-29 33:26-29|28:24-30 29:25-30 30:26-31 31:27-31 32:27-31 33:28-30|28:18-25 29:19-23|28:19-26 29:21-23|28:22-29 29:25-28|28:17-22 29:17-21 30:16-21 31:16-20 32:17-20 33:17-19|28:17-26 29:17-25 30:18-24 31:18-23 32:18-23 33:19-22",
    edmund="28:19-28 29:20-27 30:22-25|28:20-29 29:22-29 30:26-29|28:18-29 29:24-29 30:25-28|28:12-39|28:12-39|28:12-39|28:18-26 29:18-21 30:19-20|28:17-27 29:18-22 30:19-20",
    garrick="28:20-27 29:22-25|28:22-29 29:25-28|28:24-29 29:27-28|27:12-39|27:12-39|27:12-39|28:18-22 29:19-20|28:17-22 29:19-21",
    edith="28:19-29 29:26-28 30:26-28|28:16-29 29:27-28|28:17-29|28:18-28 29:21-25|28:18-29 29:21-26|28:18-31 29:26-27|28:12-39 29:28-30|28:12-39 29:30-30",
    oswin="28:12-39 29:21-26|28:12-39 29:25-29|28:12-39 29:24-28|28:12-39|28:12-39|28:12-39|28:12-39 29:19-20|28:12-39 29:20-22",
    isolde="28:12-39 29:21-26|28:12-39 29:22-28|28:12-39 29:25-28|28:12-39|28:12-39|28:12-39|28:12-39 29:18-22|28:12-39 29:20-24",
    lucan="28:16-31 29:18-29 30:22-25 31:23-24|28:12-39 29:17-28 30:22-25 31:23-24|28:12-39 29:17-28 30:25-26|25:12-27 26:12-27 27:12-27 28:12-27 29:15-26|25:12-28 26:12-28 27:12-28 28:12-28 29:18-28|26:12-31 27:12-31 28:12-31 29:19-31|26:12-30 27:12-30 28:12-30 29:20-30 30:21-22|28:12-39 29:17-32 30:22-24",
    hodge="28:19-28 29:22-26|28:19-29|28:16-29|28:12-39|28:12-39|28:12-39|28:12-39|28:12-39")
TOUCH=dict(
    perrin={4:[(28,26,"hhhhh")]},
    godric={0:[(31,23,"iii")],1:[(22,25,".bb.b"),(24,25,"vKKvK"),(25,25,"vuEvE"),(31,26,"ii")],2:[(31,28,"ii")],6:[(31,18,"ii")],7:[(31,19,"ii")]},
    hob={0:[(26,21,"mmmmmmm"),(27,21,"mWWkWWm"),(28,21,"uvvvvvu")],1:[(26,24,"mmmmmm"),(27,25,"WWkW")],2:[(26,26,"mmmm"),(27,27,"WW")],6:[(26,18,"mmmm"),(27,19,"WW")],7:[(26,19,"mmmmmm"),(27,20,"WkWW")]},
    rowan={0:[(23,27,"V"),(27,23,"rrr")],1:[(27,26,"rr")]},
    aldous={0:[(21,21,"bb"),(22,21,"vv")]},
    bart={0:[(22,21,"bb...bb"),(24,20,"uKKvvvKKu"),(25,20,"rrvrrrvrr"),(26,19,"m.mmmmm.m"),(27,19,"mmmmummmm"),(28,23,"ttt")],1:[(25,24,"rvvrrr"),(26,23,"m.mmmmm"),(27,23,"mmmmumm")],
        2:[(25,26,"rvvrr"),(26,26,"mmmm"),(27,25,"mmm.")],6:[(25,17,"rrvvr"),(26,18,"mmmm"),(27,20,"mmm")],7:[(25,18,"rrrvvr"),(26,18,"mmmmm.m"),(27,18,"mmummmm")]},
    jocelin={0:[(18,19,"gGgGgGgGgG"),(26,20,"G.......G"),(27,23,"rrr"),(29,12,"")],1:[(18,23,"gGgGgG"),(19,20,"gGg"),(20,18,"Gg"),(27,26,"rr")],2:[(18,23,"GgGgGg"),(19,20,"gGg"),(20,19,"G"),(27,28,"r")],
        5:[(18,20,"GgG"),(19,22,"GgGg"),(20,25,"gGgGg")],6:[(18,19,"GgGg"),(19,23,"gGgG"),(20,27,"gG"),(27,19,"r")],7:[(18,20,"GgGgGg"),(19,26,"gGg"),(20,28,"G"),(27,20,"rr")]},
    ansel={0:[(27,24,"r")]},
    wilkin={0:[(25,23,"rrr"),(26,23,"rrr"),(27,20,"mmmmmmmmm"),(28,21,"mWWkWWm"),(30,23,"mmm"),(31,23,"mm")],1:[(25,27,"rr"),(26,27,"rrr"),(27,24,"mmmmmmm"),(28,25,"mWkWm"),(31,27,"mm")],2:[(25,29,"rr"),(26,29,"rr"),(27,25,"mmmmm"),(28,27,"WW")],
        3:[(23,27,"l"),(24,26,"lll"),(25,27,"l")],4:[(23,28,"l"),(24,27,"lll"),(25,28,"l")],5:[(23,28,"l"),(24,27,"lll")],6:[(25,17,"rr"),(26,17,"rr"),(27,17,"mmmmm"),(28,18,"WW")],7:[(25,20,"rr"),(26,19,"rrr"),(27,18,"mmmmmmm"),(28,19,"mWkWm"),(31,21,"mm")]},
    tam={}, wat={}, barnaby={  # heavy lids over a thin dash; straw in his hair
        0:[(23,21,"tt...tt"),(24,21,"KKvVvKK"),(25,21,"uuvuvuu"),(27,23,"rrr"),(14,20,"y"),(15,21,"y"),(16,22,"y"),(17,26,"yy")],1:[(23,25,"tt..t"),(25,24,"vuuvvu"),(27,26,"rr"),(15,19,"y"),(16,20,"y"),(17,21,"y"),(16,24,"yy")],
        2:[(23,27,"tt"),(25,27,"uu"),(27,28,"r"),(16,20,"yy"),(18,17,"y"),(17,18,"y")],3:[(16,20,"y"),(17,21,"y"),(18,22,"y"),(19,26,"yy")],4:[(15,25,"y"),(16,24,"y"),(17,23,"y"),(20,20,"yy")],5:[(16,26,"y"),(17,27,"y"),(18,28,"y"),(20,22,"yy")],
        6:[(23,19,"tt"),(25,18,"vuu"),(27,19,"r"),(16,24,"yy"),(18,28,"y"),(17,27,"y")],7:[(23,19,"t..tt"),(25,19,"uvvuuv"),(27,20,"rr"),(15,26,"y"),(16,25,"y"),(17,24,"y")]},
    edmund={1:[(23,20,"c")],2:[(23,23,"cc")],6:[(23,23,"cc")],7:[(22,27,"cc")]},
    garrick={0:[(20,26,"r"),(21,26,"r"),(23,27,"r"),(26,28,"r")],6:[(26,20,"r"),(27,21,"r")],7:[(26,23,"r"),(27,24,"r")]},
    edith={0:[(27,23,"rrr")],1:[(27,26,"rr")],2:[(27,28,"r")],6:[(27,19,"r")],7:[(27,20,"rr")]},
    oswin={0:[(27,22,"tWWWt")],1:[(27,26,"WWW")],2:[(27,28,"WW")],6:[(27,18,"WW")],7:[(27,19,"WWW")]},
    isolde={0:[(17,26,"ss"),(18,26,"sss"),(19,27,"ss"),(20,28,"s"),(21,28,"s"),(27,23,"rrr")],1:[(16,28,"s"),(17,28,"ss"),(18,28,"ss"),(19,29,"s"),(20,30,"s"),(21,30,"s"),(27,26,"rr"),(23,16,"g.g"),(24,17,"g"),(25,16,"g.g"),(26,17,"g")],
        2:[(17,27,"ss"),(18,27,"ss"),(19,26,"ss"),(20,25,"ss"),(21,24,"ss"),(22,24,"s"),(23,23,"s"),(27,28,"r"),(23,16,"g.g"),(24,17,"g.g"),(25,16,"g.g"),(26,17,"g.g")],
        3:[(17,28,"s"),(18,28,"s"),(19,28,"s"),(20,28,"s"),(21,27,"s"),(22,27,"s"),(23,26,"s"),(23,18,"g.g.g"),(24,19,"g.g"),(25,18,"g.g.g"),(26,19,"g.g")],
        4:[(23,20,"g.g.g.g"),(24,21,"g.g.g"),(25,20,"g.g.g.g"),(26,21,"g.g.g"),(27,22,"g.g")],
        5:[(17,19,"ss"),(18,19,"s"),(19,20,"s"),(20,20,"s"),(21,20,"s"),(22,21,"s"),(23,28,"g.g"),(24,27,"g.g.g"),(25,28,"g.g"),(26,27,"g.g.g")],
        6:[(17,19,"ss"),(18,19,"ss"),(19,20,"ss"),(20,21,"ss"),(21,22,"ss"),(22,23,"s"),(27,19,"r"),(23,29,"g.g"),(24,28,"g.g"),(25,29,"g.g"),(26,28,"g.g")],
        7:[(17,23,"ss"),(18,23,"ss"),(19,23,"ss"),(20,24,"s"),(21,25,"s"),(22,26,"s"),(27,20,"rr"),(24,29,"g.g"),(25,30,"g"),(26,29,"g.g")]},
    lucan={0:[(26,22,"mmvmm"),(27,23,"WWW"),(29,23,"mmm"),(30,23,"mm")],1:[(26,25,"mmmm"),(27,26,"WW"),(29,24,"mm")],2:[(26,27,"mmm"),(27,28,"WW")],6:[(26,18,"mmm"),(27,18,"WW")],7:[(26,19,"mmmm"),(27,20,"WW")]},
    hodge={0:[(13,29,"_____"),(14,29,"_____"),(15,29,"_____"),(16,29,"h____"),(17,29,"hh__"),(18,27,"w"),(17,28,"w"),(16,29,"w"),(15,30,"w"),(14,31,"y")],
        1:[(15,17,"__hhh"),(16,17,"__hhh"),(17,17,"_hhhh"),(18,17,"hhhhh"),(19,17,"hhhh"),(19,21,"w"),(18,20,"w"),(17,19,"w"),(16,18,"w"),(15,17,"y")],
        2:[(15,16,"___hhhh"),(16,16,"__hhhhh"),(17,16,"_hhhhhhh"),(18,16,"_hhhhhhh"),(19,17,"hhhhhh"),(19,22,"w"),(18,21,"w"),(17,20,"w"),(16,19,"w"),(15,18,"y")],
        3:[(15,15,"____hhh"),(16,15,"___hhhhh"),(17,16,"_hhhhhh"),(18,17,"hhhhhh"),(19,18,"hhhhh"),(19,22,"w"),(18,21,"w"),(17,20,"w"),(16,19,"w"),(15,18,"y")],
        4:[(15,15,"____hhh"),(16,15,"___hhhhh"),(17,16,"_hhhhhh"),(18,17,"hhhhhh"),(19,18,"hhhhh"),(20,19,"hhhh"),(19,22,"w"),(18,21,"w"),(17,20,"w"),(16,19,"w"),(15,18,"y")],
        5:[(15,29,"____"),(16,28,"h_____"),(17,28,"hh____"),(18,27,"hhhh__"),(19,27,"hhhh"),(20,27,"hh"),(19,26,"w"),(18,27,"w"),(17,28,"w"),(16,29,"w"),(15,30,"y")],
        6:[(16,27,"h______"),(17,26,"hhh____"),(18,25,"hhhhh__"),(19,25,"hhhhh"),(19,25,"w"),(18,26,"w"),(17,27,"w"),(16,28,"w"),(15,29,"y")],
        7:[(15,28,"_____"),(16,28,"h_____"),(17,28,"hh____"),(18,28,"hhh__"),(18,27,"w"),(17,28,"w"),(16,29,"w"),(15,30,"w"),(14,31,"y")]})


def touch(w,H):
    ink=dict(zip("tuvVr",SKINS[w].split()))|{"K":"220e0d"}|{x[0]:x[1:] for x in MORE[w].split()}
    rgb=lambda c:[int(c[i:i+2],16) for i in (0,2,4)]
    for i,spec in enumerate(KEEP[w].split("|")):
        last=0
        for part in spec.split():
            r,ab=part.split(":"); a,b=map(int,ab.split("-")); last=int(r)
            row=H[i,last-10]; row[:max(a-10,0)]=0; row[max(b-9,0):]=0
        H[i,last-9:]=0
        for r,c,letters in FACE.get(i,[])+TOUCH[w].get(i,[]):
            for n,l in enumerate(letters):
                if l=="_": H[i,r-10,c-10+n]=0
                elif l!=".": H[i,r-10,c-10+n]=(*rgb(ink[l]),255)
        # bits of the ground that came along, and crumbs
        for _ in range(2):
            on=np.pad(H[i,...,3]>0,1)
            near=on[:-2,1:-1].astype(int)+on[2:,1:-1]+on[1:-1,:-2]+on[1:-1,2:]
            c=H[i]; lum=c[...,:3]@[.3,.59,.11]
            grey=(c[...,2]>c[...,0]+3)&(lum>110)&(lum<180)&(near<4)&(w!="perrin")
            grey|=(w=="wilkin")&(np.ptp(c[...,:3],axis=-1)<12)&(lum>122)&(near<4)  # (what shows between his hairs)
            H[i][grey|(near==0)]=0


def few(H,C,n=60):
    """In few colours, his own."""
    both=np.concatenate([H[H[...,3]>0][:,:3],C[C[...,3]>0][:,:3]]).astype(np.uint8)
    pal=Image.fromarray(both[None]).quantize(n,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
    p=np.array(pal.getpalette()[:3*n]).reshape(-1,3).astype(float)
    for A in (H,C):
        q=A[...,3]>0
        A[q,:3]=p[((A[q][:,None,:3]-p[None])**2).sum(-1).argmin(1)]


if __name__=="__main__":
    for w in sys.argv[1:] or [k for k in EY if k!="osric"]:
        H,C=run(w)
        few(H,C)
        if w in KEEP: touch(w,H)
        out=np.zeros((34,28*8,4),np.uint8)
        for i in range(8):
            out[:24,i*28:i*28+28]=H[i]; out[24:34,i*28:i*28+15]=C[i]
        Image.fromarray(out).save(S+w+"_drawn.png")
