"""Rebirth character workshop. Run in Blender 5, background mode.
Profiles are authored in centimetre-like game units. Right is +X, face is -Y.
Each moving island has a named origin. Materials store dye and finish per vertex.
"""
import bpy, math, sys, random, os
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi,tau
base=Path(__file__).resolve().parents[1]/'models'
base.mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
ink='121326';black='090b19';red='e43148';gold='f8b958';silver='becfde';white='ffebc5';sky='4ee9ff'
roles=['Rin','Blade','Gunner','Chef','Witness','Warden','Marksman','Guest']
coats=['343265','8a2444','e7dbc8','e9e3ce','177889','342b49','334e68','744999']
bands=[red,'fa8249','b72047','26506b','e9b65b','ed8531','ff392e','62becc']
manes=['211b38','361c2b','16142a','391d2b','21253a','352531','cbd7f2','843948']
skins=['eab298','c27b58','d59c71','af6446','edae87','b57553','d49576','edaf85']
def rgb(c):
 return tuple(((int(c[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))
def shade(c,f):
 return ''.join(f'{min(255,int(int(c[i:i+2],16)*f)):02x}' for i in (0,2,4))
def bone(n,par,xyz):
 ob=bpy.data.objects.new(n,None)
 collection.objects.link(ob)
 ob.parent=nodes.get(par);ob.location=xyz
 nodes[n]=ob;shapes[n]=([],[],[])
def loft(n,rows,col,N=12,power=1,kind=0,ripple=0):
 # Rows are center xyz and radii on the local axes. Rings retain quad flow.
 vs,fs,cs=shapes[n]
 k=len(vs)
 for i,(x,y,z,a,b) in enumerate(rows):
  for j in range(N):
   t=tau*j/N
   cr=lambda s:math.copysign(abs(s)**power,s)
   f=1+ripple*cos(t*5+i*.63)
   vs.append((x+a*cr(cos(t))*f,y+b*cr(sin(t))*f,z))
   hue=shade(col,1.0-0.09*(1-i/max(1,len(rows)-1))+0.024*sin(t*3))
   cs.append((*rgb(hue),(1.0,.76,.53,.27)[kind]))
   if i:
    z0=k+(i-1)*N+j;q=k+(i-1)*N+(j+1)%N
    fs.append((z0,q,q+N,z0+N))
 for begin,rev in [(k,True),(k+N*(len(rows)-1),False)]:
  for j in range(1,N-2,2):
   face=(begin,begin+j,begin+j+1,begin+j+2)
   fs.append(face[::-1] if rev else face)
def pad(n,xyz,dims,col,kind=0,rounds=False,N=12):
 x,y,z=xyz;a,b,h=[v/2 for v in dims]
 profile=[(-1,.11),(-.83,.56),(-.5,.87),(0,1),(.5,.87),(.83,.56),(1,.11)] if rounds else [(-1,.83),(-.76,1),(.76,1),(1,.83)]
 loft(n,[(x,y,z+h*i,a*f,b*f) for i,f in profile],col,N,1 if rounds else .34,kind)
def cord(n,points,widths,col,kind=0,N=8,flat=.78):
 vs,fs,cs=shapes[n];start=len(vs)
 points=list(map(Vector,points))
 for i,(pt,r) in enumerate(zip(points,widths)):
  direction=(points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
  ref=Vector((0,1,0)) if abs(direction.y)<.96 else Vector((1,0,0))
  u=direction.cross(ref).normalized();v=direction.cross(u).normalized()
  for j in range(N):
   t=tau*j/N
   vs.append(tuple(pt+u*cos(t)*r+v*sin(t)*r*flat))
   cs.append((*rgb(col),(1,.76,.53,.27)[kind]))
   if i:
    k=start+(i-1)*N+j;q=start+(i-1)*N+(j+1)%N
    fs.append((k,q,q+N,k+N))
 for begin,rev in [(start,True),(start+(len(points)-1)*N,False)]:
  for j in range(1,N-2,2):
   face=(begin,begin+j,begin+j+1,begin+j+2)
   fs.append(face[::-1] if rev else face)
def body(n,profile,col,**kw):loft(n,[(0,0,z,a,b) for z,a,b in profile],col,**kw)
def build(id):
 coat=coats[id];sash=bands[id];hair=manes[id];skin=skins[id]
 chief=id==5;hero=id==0;woman=id in (0,4,7)
 broad=1.22 if chief else .89 if woman else 1.0
 bone('Hips',None,(0,0,54))
 body('Hips',[(-8,9,6),(-4,12,8),(2,11,8),(5,9,7)],ink,power=.72)
 bone('Torso','Hips',(0,0,0))
 bone('Coat','Torso',(0,0,0))
 n='Coat'
 loft(n,[(0,-lean,z,a*broad,b) for z,a,b,lean in [(0,10,7,0),(6,11,7,0),(11,10,7,.4),(19,13,9,1.1),(26,16,10,1.4),(31,17,8,1),(35,12,7,.6),(37,6,6,.5)]],coat,20,.78,0,.033)
 body('Torso',[(31,5,5),(36,5,5),(43,4,4)],skin,kind=2)
 for sign in [-1,1]:
  cord(n,[(sign*6,-4,36),(sign*8,-8,32),(sign*4,-11.8,24),(-sign*4,-9,14),(-sign*8,-6,5)],[2.2,2.4,1.7,1.2,.3],shade(coat,.51))
  for j in range(3):
   cord(n,[(sign*9,-4,9+j*2),(sign*6,-7.2,7+j*2),(sign*1,-8.4,6+j*2)],[.15,.62,.06],shade(coat,1.19))
  if id in [1,2,6]:
   cord(n,[(sign*6,-4,36),(sign*9,-9,29),(sign*6,-11,28),(0,-11,17)],[1.2,3.8,1.6,.1],shade(coat,.7))
  if id in [2,3,4,6,7]:
   cord(n,[(sign*10,1,4),(sign*12,1,-2),(sign*13,1,-12),(sign*14,2,-19)],[3,4,3.6,.7],coat,flat=1.9)
 body(n,[(-1,11,8),(0,12,9),(5,12,9),(7,10,8)],sash)
 body(n,[(.7,12,9),(2,12.4,9.3),(2.7,12,9)],gold,kind=1)
 pad(n,(0,-9,3),(5.5,2.3,4.2),gold,1)
 pad(n,(0,-10,3),(3.2,1.3,2.4),ink,1)
 if id==2:
  cord(n,[(0,-7,34),(0,-11.7,28),(0,-11.9,22),(0,-8.3,9)],[1.2,2,1.1,2.4],red)
 if id in (3,4):
  loft(n,[(0,-7,-19,14,4),(0,-7,-16,14,4),(0,-7,2,11,4),(0,-8,7,9,3),(0,-11,26,8,1.2)],sash,power=.56,ripple=.033)
  pad(n,(0,-11.4,-5),(15,1,9),shade(sash,.71))
  for side in (-1,1):cord(n,[(side*6,-11,25),(side*8,-9,32),(side*7,-2,36)],[1.1,1.1,1.3],sash)
 if id==1:
  # Scalloped lacquer bib with braided cords and a two-tone rolled collar.
  body(n,[(30,9,9),(33,11,10),(37,9,9),(39,7,7)],'24162e',ripple=.05)
  for j in range(4):
   z=11+4.4*j
   for side in (-1,1):
    x=side*(8+j*1.1)
    cord(n,[(x,-7,z+1),(x*.7,-11,z),(0,-12.1,z-1)],[1.5,2.4,2.3],('321a30','50223b')[j%2],1,flat=.52)
    cord(n,[(x,-7.8,z-.5),(x*.7,-12.4,z-1.6),(0,-13.6,z-2.5)],[.18,.44,.47],gold,1)
  for side in (-1,1):
   cord(n,[(side*9,-7,31),(side*6,-12.5,27),(side*5,-13,15),(side*6,-10,8)],[.4,.8,.67,.24],sash)
 if chief:
  for j in range(6):
   z=7+j*4.4
   pad(n,(0,-7-j*.25,z),(27+j,7,5.3),shade(coat,1+j*.056),1)
   pad(n,(0,-10.65-j*.25,z-1.6),(25+j,1,.75),gold,1)
   for x in [-10,-6,6,10]:pad(n,(x,-11-j*.25,z),(1.55,1.25,2.5),sash,0)
 if hero:
  # Contrast trim on a fitted wrap and a keeper for the scabbard.
  for j in range(3):
   cord(n,[(-11,-5,25-j*4),(-6,-10,24-j*4),(1,-12,21-j*4),(10,-7,14-j*4)],[.35,.93,.58,.13],['726faa','524585','c59a62'][j])
  for side in [-1,1]:
   cord(n,[(side*10,3,7),(side*10,5,14),(side*10,7,27),(side*8,6,32)],[.2,1.3,1.1,.15],'4c4076')
  for j in range(3):
   pad(n,(6,-9.6,3+j*1.5),(2.3,2,1.4),gold if j==1 else red,1,True,8)
  body(n,[(28,8,8),(32,12,10),(34,11,10),(37,9,8),(40,8.5,8)],red,N=20,ripple=.085)
  cord(n,[(-8,-4,36),(-4,-10,33),(4,-10,34),(9,-5,37)],[.3,.96,1.3,.25],'ff7465')
  cord(n,[(9,-7,3),(-7,1,1),(-26,12,-6),(-39,24,-14)],[2,2.5,2,1.75],ink,1)
  pad(n,(-39,24,-14),(4,4,3),gold,1)
 for sign,side in [(-1,'L'),(1,'R')]:
  n='Thigh'+side
  bone(n,'Hips',(sign*6.4,0,-3))
  body(n,[(-23,4.7,4.6),(-20,5,5),(-15,5.5,6),(-8,6.6,7),(-3,6.3,6.6),(2,5.8,5.7)],'242237' if not hero else '262145',ripple=.045)
  for i in range(2):
   body(n,[(-18+i*3,5.5,5.8),(-17+i*3,5.7,5.9),(-16+i*3,5.6,5.9)],ink if i else shade(sash,.79))
  if chief or id==6:pad(n,(sign*5,0,-8),(4,11,16),shade(coat,.85),1)
  sub='Shin'+side
  bone(sub,n,(0,0,-22))
  body(sub,[(-23,3.5,4),(-16,3.8,4.5),(-10,4.7,5.4),(-3,5,5.4),(2,4.6,4.6)],ink)
  pad(sub,(0,-4,0),(9,4,9),shade(coat,.66),1,True)
  for j in range(4):body(sub,[(-20+4*j,4+j*.34,4.7+j*.35),(-18.5+4*j,4.15+j*.34,4.7+j*.35)],sash if j==3 else '41405a')
  foot='Foot'+side;bone(foot,sub,(0,0,-23))
  loft(foot,[(0,-3,-5.7,4.4,8.8),(0,-3,-4.7,5,9),(0,-4,-1.7,4.7,9),(0,-2,.1,4.1,6.5),(0,0,2,3.9,4)],black,power=.6)
  pad(foot,(0,-3,-5.3),(9.8,18,1.8),shade(sash,.7))
  for j in range(3):pad(foot,(0,-6.8+j,-1+j*.69),(7,1.3,1),silver)
  arm='Upper'+side
  bone(arm,'Torso',(sign*15*broad,0,30))
  body(arm,[(-17.5,4,4),(-15,5.2,5),(-8,5.7,6),(-3,6,6.8),(2,5.1,5.8),(5,2,3)],coat,ripple=.04)
  if chief or id in [0,6]:
   for i in range(3 if chief else 2):
    pad(arm,(sign*(5+.9*i),0,1-i*4),(5 if chief else 3,17 if chief else 11,6),sash if i==0 and chief else shade(coat,1.35),1)
    pad(arm,(sign*(7+.9*i),0,-1-i*4),(1.9,13 if chief else 9,1.1),gold,1)
  if id==1:
   for j in range(3):
    x=sign*(4.8+j*.9)
    z=2-j*4.1
    loft(arm,[(x,0,z-2,2.8,8.6),(x,0,z-1,3.2,8.9),(x,0,z+2,2.6,8.1),(x,0,z+3,1.5,5.5)],['632037','422038','281b2d'][j],12,.68,1)
    cord(arm,[(x,-8.6,z-1.6),(x+sign*3,0,z-1.5),(x,8.6,z-1.6)],[.4,.59,.4],gold,1)
    for y in [-4,4]:pad(arm,(x+sign*3,y,z),(1.6,1.5,1.5),gold,1,True,8)
  if id in [1,7]:
   for i in range(4):pad(arm,(sign*5,-1,-5-i*2.7),(1.8,4+i%2,1.6),gold,1)
  lower='Lower'+side
  bone(lower,arm,(0,0,-16))
  body(lower,[(-16,3.2,3.2),(-9,4.6,4.3),(-3,4.8,4.8),(1,4.5,4.5)],skin if id in [1,3,7] else shade(coat,.71),kind=2 if id in [1,3,7] else 0)
  for j in range(3):
   body(lower,[(-15+j*2.3,3.6+j*.4,3.7+j*.37),(-13.5+j*2.3,3.8+j*.4,4+j*.37)],gold if j==1 else ink,kind=1 if j==1 else 0)
  hand='Hand'+side
  bone(hand,lower,(0,0,-16))
  handcolor=skin if id in [3,4,7] else ink
  pad(hand,(0,0,-2),(6.1,7,7),handcolor,2,True)
  for j in range(4):pad(hand,(sign*.4,-2.5+j*1.65,-4.3),(5.1,1.8,4.1),shade(handcolor,1.35),2,True,8)
  pad(hand,(-sign*2,-2.4,-2),(3,3.6,4),handcolor,2,True,8)
 n='Head'
 bone(n,'Torso',(0,-.8,37))
 loft(n,[(0,-4,0,3.8,4.4),(0,-3,1.3,5.9,6.1),(0,-1.5,4,8.2,8.1),(0,-1,7,9.3,9),(0,-.5,11,9.4,9.2),(0,.3,15,9.7,9.7),(0,1.2,19,8.5,8.2),(0,1.2,22,6,6),(0,1,23,2,2)],skin,24,.91,2)
 for sign in [-1,1]:
  pad(n,(sign*9,.25,8),(3,3.7,6),skin,2,True)
  pad(n,(sign*10,-.3,6.3),(1.2,1.8,1.6),gold,1,True,8)
  if hero and sign==-1:continue
  cord(n,[(sign*1,-10,9.1),(sign*3.7,-9.6,9.6),(sign*6.9,-8.5,10.4)],[.18,1.38,.22],ink,2)
  cord(n,[(sign*1.6,-10.25,9.12),(sign*3.85,-10.14,9.46),(sign*6.6,-8.91,10.03)],[.15,.82,.1],sky if hero else white,3 if hero else 2)
  pad(n,(sign*3.5,-10.58,9.41),(1.33,.68,1.47),white if hero else ink,3 if hero else 2,True,8)
  cord(n,[(sign*1,-10,11.3),(sign*4,-9.4,12.4),(sign*7,-7.4,12.6)],[.44,.81,.05],hair)
 if id in [0,5,6]:
  bone('FaceWrap','Head',(0,0,0))
  n='FaceWrap'
  loft(n,[(0,-4,-1,4,5),(0,-3,.5,7,7.7),(0,-1.3,4,9.2,10.4),(0,-1.1,7,9.8,10.4),(0,-1.1,7.8,9.9,10.2)],ink,20,.89)
  for sign in [-1,1]:
   for i in range(3):cord(n,[(0,-11.65,5.4-i*1.8),(sign*5,-10.75,6-i*1.8),(sign*9,-5,7.7-i*1.8)],[.28,.55,.18],gold if chief else '494562',1)
  if hero:
   cord(n,[(-9,-5,6),(-6,-9.5,8.2),(-2,-10.8,10.5),(2,-10.4,13.4),(8,-7,15)],[2.5,2.4,1.9,1.2,.6],black)
   cord(n,[(-9,-6,9),(-4,-10.2,11),(2,-10.4,14),(7,-8,15)],[.2,.52,.45,.2],red)
 else:
  pad(n,(0,-9.9,7),(2.5,2.3,2.7),shade(skin,.94),2,True)
  cord(n,[(-2.6,-9.45,3.8),(0,-10,3.35),(2.7,-9.45,3.8)],[.12,.43,.09],'8b3f41',2)
 if id==2:
  for sign in [-1,1]:pad(n,(4.5*sign,-9.8,9.5),(8.3,2,4.6),black,1)
  pad(n,(0,-10.3,9.8),(5,1.3,.8),gold,1)
 bone('Hair','Head',(0,0,0))
 n='Hair'
 loft(n,[(0,5,5,8,6),(0,4,10,10.5,8.1),(0,1.5,15,10.9,11.8),(0,1.5,19,10.1,11.3),(0,1.7,22,8,9.7),(0,2,24,5.7,7),(0,2,25,1.8,2)],hair,24,1,0,.03)
 for i in range(21):
  angle=tau*i/21
  dx=cos(angle);dy=sin(angle)
  front=dy<-.48
  z=(12.7+sin(i*4.52)*1.6) if front else (1 if woman else 5)+sin(i*41)*4
  if hero and front:
   z=11+dx*4.4+sin(i*4.5)*1.25
  cord(n,[(0,3,24.5),(dx*7,dy*7+1,23.1),(dx*10.4,dy*11+1,18),(dx*10.4-0.8,dy*11.4+1,14),(dx*9.85-3,dy*12.1+1,z)],[.45,1.8,2.21,1.81,.06],shade(hair,1.1+.18*sin(i*7)),0,8)
 if id in [0,4,7]:
  pad(n,(0,10,18),(12,11,13),hair,0,True)
  pad(n,(0,13,16),(9,8,5),sash,0,True)
 if hero:
  for side in (-1,1):
   for j in range(3):
    x=side*(8.1+j*.74)
    cord(n,[(side*4,2,23),(x,-3,19),(x*1.12,-6+j,12),(x*1.1,-7+j,6-j),(x*1.05,-6+j,2-j*1.55)],[1,1.62,1.28,.84,.05],shade(hair,1.18+.23*j))
   cord(n,[(side*3,11,19),(side*8,12,22),(side*10,14,20),(side*6,15,17),(side*2,15,17)],[.7,1.5,1.3,1.2,.35],red)
  pad(n,(0,15,18),(6,3,6),gold,1,True)
  for i in range(6):
   t='Braid'+str(i)
   bone(t,n if i==0 else 'Braid'+str(i-1),(0,13,16) if i==0 else (0,0,-6.5))
   for sign in [-1,1]:cord(t,[(sign*1,0,.6),(-sign*1.58,sign*.77,-3.3),(-sign*.75,0,-7)],[2.5-i*.22,2.65-i*.2,2.22-i*.2],shade(hair,1.1+sign*.2))
  body(t,[(-8,2.4,2.4),(-5,2.4,2.4)],gold,kind=1)
  cord(t,[(0,0,-7),(0,1,-10),(0,-1,-15)],[1.9,2.4,.15],hair)
  for j in [0,1]:
   for i in range(4):
    t='Silk'+str(j)+str(i)
    bone(t,'Torso' if not i else 'Silk'+str(j)+str(i-1),(-6+j*5,7,35) if i==0 else (0,0,-11))
    loft(t,[(0,0,-11.5,2.55-.33*i,.5),(0,0,-6,2.95-.33*i,.67),(0,0,0,3-.33*i,.51)],red if j==0 else 'b51d43',8)
 if id==3:
  body(n,[(13,11,12),(15,11.8,12),(18,11,12),(22,12,12),(25,10,11),(26,4,4)],white,ripple=.05)
  body(n,[(13,11.45,12.3),(15,11.8,12.4)],sash)
 if id in (1,5):
  k=1.23 if chief else 1
  if id==1:
   bone('Crest','Head',(0,0,0))
   # The keeper wears a pair of gilded carp with enamel fins.
   for sign in (-1,1):
    pts=[(-sign*4,-5,24),(sign*3,-10,22),(sign*12,-9,19),(sign*13,1,20),(sign*8,9,21),(-sign*1,11,20)]
    pts=[(x,y*sign,z) for x,y,z in pts]
    cord('Crest',pts,[.8,3,2.7,2,1.3,.28],gold,1,N=12,flat=.58)
    pad('Crest',(2*sign,-11*sign,23.8),(1.65,1.65,1.5),black,1,True,8)
    for end in [5,14]:
     cord('Crest',[pts[-2],pts[-1],(-sign*8,sign*end,22)],[.25,1.23,.12],red)
   body('Crest',[(24,3,3),(25,4,4),(27,3,3),(28,1,1)],red,kind=1)
   body('Crest',[(10.2,22,22),(11,22.7,22.7),(11.7,22.3,22.3)],red,N=36)
  body(n,[(11,21*k,21*k),(12,22*k,22*k),(13,22*k,22*k),(16,16*k,16*k),(22,8*k,8*k),(24,2,2)],'44243b' if chief else '986335',N=36,kind=1 if chief else 0)
  body(n,[(11.7,22.16*k,22.16*k),(12.8,22.16*k,22.16*k)],gold,N=36,kind=1)
  for j in range(24):
   t=tau*j/24
   cord(n,[(2*cos(t),2*sin(t),24.5),(12*k*cos(t),12*k*sin(t),19.6),(21.7*k*cos(t),21.7*k*sin(t),13.3)],[.19,.33,.2],gold,1,N=6)
  if chief:
   for sign in [-1,1]:
    cord(n,[(0,-21,15),(sign*9,-18,19),(sign*16,-12,28),(sign*20,-8,39)],[3.1,3.8,2.4,.05],gold,1)
   pad(n,(0,-21,16),(6,3,7),red,1)
 if id in [0,1,5]:
  n='Blade'
  bone(n,'HandR',(0,0,-3))
  L=66 if chief else 56
  cord(n,[(0,13,0),(0,2,0),(0,-5,0)],[1.5,1.5,1.56],ink)
  for j in range(7):pad(n,(0,11-2*j,0),(3.3,.59,3.2),gold,1)
  pad(n,(0,-5,0),(8,1.7,8),gold,1,True)
  for z,color in [(0,silver),(1.1,sky if hero else white)]:
   cord(n,[(0,-5,z),(0,-22,z),(0,-L+5,z+2),(0,-L,z+3.4)],[1.4 if z==0 else .55,1.2 if z==0 else .52,1.0 if z==0 else .4,.03],color,1 if z==0 else 3)
 if id in [0,2,6]:
  n='Gun'
  bone(n,'HandR',(0,0,-2))
  L=52 if id==6 else 28
  for pos,dims,color in [((0,-10,4),(5,24,6),ink),((0,-6,6),(5.5,15,2),'535b78'),((0,-8,-2),(3.5,5,9),black),((0,-L*.61,4),(2.1,L*.8,2.3),'454761'),((0,-L,4),(3.3,6,3.5),black),((0,8,2),(4,12,5),ink)]:
   pad(n,pos,dims,color,1)
  for j in range(5):pad(n,(0,-12-j*2,4.4),(5.4,.82,4.4),gold if j==0 else '3b3d4c',1)
  if id==6:
   pad(n,(0,-8,9),(5,17,5),black,1)
   pad(n,(0,-17,9),(4.5,1,4),red,3)
 if id==3:
  bone('Tray','Torso',(0,-23,14))
  pad('Tray',(0,0,0),(35,20,1.8),'592439',1)
  for x in [-8,8]:
   loft('Tray',[(x,0,1,4,4),(x,0,3,5,5),(x,0,7,7,7),(x,0,7.6,7,7)],white,N=16)
   pad('Tray',(x,0,7.7),(11,11,.6),'e28331',0,True)
   cord('Tray',[(x+1,1,8),(x+5,4,12)],[.45,.3],gold,1)
 if id==7:
  pad('HandR',(0,-2,-1),(5,2,9),black,1)
  pad('HandR',(0,-3,-1),(4,1,7),sky,3)
for idx,name in enumerate(roles):
 if os.environ.get('CAST_ONLY') and name not in os.environ['CAST_ONLY'].split(','):continue
 bpy.ops.object.select_all(action='SELECT')
 bpy.ops.object.delete(use_global=False)
 nodes={};shapes={}
 collection=bpy.context.scene.collection
 build(idx)
 for key,(verts,faces,colors) in shapes.items():
  if not verts:continue
  mesh=bpy.data.meshes.new(key+'Surface')
  mesh.from_pydata(verts,[],faces)
  mesh.update()
  assert all(len(f.vertices)==4 for f in mesh.polygons)
  mesh.polygons.foreach_set('use_smooth',[True]*len(faces))
  attr=mesh.color_attributes.new(name='Dye',type='FLOAT_COLOR',domain='POINT')
  attr.data.foreach_set('color',[v for row in colors for v in row])
  mesh.color_attributes.active_color_index=0
  ob=bpy.data.objects.new(key+'Art',mesh)
  collection.objects.link(ob)
  ob.parent=nodes[key]
 print(name,sum(len(r[0]) for r in shapes.values()),flush=True)
 bpy.ops.wm.save_as_mainfile(filepath=str(Path(sys.argv[-1])/(name+'.blend')),compress=True)
 bpy.ops.export_scene.gltf(filepath=str(base/(name.lower()+'.glb')),export_format='GLB',export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=True,export_yup=True,export_animations=False)
