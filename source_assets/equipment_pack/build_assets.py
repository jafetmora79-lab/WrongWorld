import bpy, math, os, json, sys, random
from mathutils import Vector, Quaternion
from math import pi, sin, cos
OUT=os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT+'/glb',exist_ok=True)
random.seed(42)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene; sc.name='WrongWorld | Asset Library'
# Color values interpreted as sRGB; convert for correct render appearance.
def lin(x): return x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4
def mat(name,hex,rough=.57,metal=0,emit=0):
    h=hex.lstrip('#'); rgb=[lin(int(h[i:i+2],16)/255) for i in (0,2,4)]
    m=bpy.data.materials.new(name); m.diffuse_color=(*rgb,1); m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF'); p.inputs['Base Color'].default_value=(*rgb,1); p.inputs['Roughness'].default_value=rough; p.inputs['Metallic'].default_value=metal
    if emit: p.inputs['Emission Color'].default_value=(*rgb,1); p.inputs['Emission Strength'].default_value=emit
    return m
LE=mat('Leather • chestnut','9A6038',.7); LIT=mat('Leather • saddle tan','C28B50',.66); DK=mat('Leather • dark seams','67432F',.78)
DARK=mat('Iron • graphite','3F4850',.48,.37); IRON=mat('Steel • slate','7C8793',.43,.45); EDGE=mat('Steel • sharpened','CBD3D6',.35,.6)
BR=mat('Brass • antique','B98236',.44,.55); GOLD=mat('Brass • polished','E2B35F',.42,.45); WOOD=mat('Wood • walnut','865231',.75)
CLOTH=mat('Canvas • oatmeal','D2B48C',.86); CLOTHDK=mat('Canvas • folds','A28361',.88); GREEN=mat('Wool • forest','667F43',.83); GREENL=mat('Wool • sage','8FA558',.78); BLUE=mat('Cloth • petrol','3A7482',.75)
TEAL=mat('Magic • turquoise crystal','38CBD0',.26,.12,.30); TL=mat('Magic • pale facet','9DFBF2',.28,.08,.52); TD=mat('Magic • deep facet','147A89',.34,.1,.13); RUNE=mat('Magic • luminous inlay','76FFF2',.36,.04,1.6)
GLASS=mat('Magic • dark translucent-look lens','265B68',.25,.25); YELLOW=mat('Lantern • amber luminous','FFD064',.3,0,1.8)
WING=mat('Wings • ivory','D7E5DC',.56,.02); WING2=mat('Wings • cool edge','8FBDC0',.5,.08); STONE=mat('Stone • warm basalt','777D76',.89); STONED=mat('Stone • dark rock','565D58',.92); MOSS=mat('Stone • moss accent','647D3C',.8); BRISTLE=mat('Brush • golden fiber','D9AD63',.83); BRISTLED=mat('Brush • shadow fiber','AC7D3B',.85)
BLACK=mat('Rubber • dark grip','333333',.84); WHITE=mat('Text • cream','F1DFC0',.7); BACK=mat('Gallery • blue charcoal','141B28',.85)
current=None; root=None; names=[]; objects=[]; report=[]
def own(o,name,material=None):
    o.name=name
    for c in list(o.users_collection): c.objects.unlink(o)
    current.objects.link(o)
    if root is not None: o.parent=root
    if material is not None: o.data.materials.append(material)
    return o
def bevel(o,r=.035,seg=2):
    mod=o.modifiers.new('Rounded crafted edges','BEVEL'); mod.width=r; mod.segments=seg; mod.limit_method='ANGLE'
    mod=o.modifiers.new('Weighted normals','WEIGHTED_NORMAL'); mod.keep_sharp=True; mod.weight=35
    return o
def box(name,loc,dim,material,r=.045,rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc); o=bpy.context.object
    o.dimensions=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if rot: o.rotation_euler=rot
    own(o,name,material)
    if r: bevel(o,min(r,min(dim)*.45))
    return o
def ball(name,loc,scale,material,segments=16,rings=8,smooth=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=rings,radius=1,location=loc)
    o=bpy.context.object; o.scale=scale; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    own(o,name,material)
    if smooth:
        for p in o.data.polygons:p.use_smooth=True
    return o
def cone(name,a,b,r1,r2,material,verts=16,bev=.012):
    a,b=Vector(a),Vector(b); d=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=verts,radius1=r1,radius2=r2,depth=d.length,location=(a+b)/2)
    o=bpy.context.object; o.rotation_mode='QUATERNION'; o.rotation_quaternion=d.to_track_quat('Z','Y'); own(o,name,material)
    if bev: bevel(o,bev,2)
    return o
def rod(name,a,b,r,material,verts=12):return cone(name,a,b,r,r,material,verts)
def torus(name,loc,major,minor,material,axis=(0,0,1),segments=24,sides=8):
    bpy.ops.mesh.primitive_torus_add(major_segments=segments,minor_segments=sides,location=loc,major_radius=major,minor_radius=minor)
    o=bpy.context.object; o.rotation_mode='QUATERNION'; o.rotation_quaternion=Vector(axis).to_track_quat('Z','Y'); own(o,name,material)
    return o
def mesh(name,verts,faces,material,bev=0):
    me=bpy.data.meshes.new(name); me.from_pydata(verts,[],faces); me.update(); o=bpy.data.objects.new(name,me);current.objects.link(o)
    if root:o.parent=root
    if material:me.materials.append(material)
    if bev:bevel(o,bev)
    return o
def tube(name,pts,r,material,res=2,cyclic=False):
    cu=bpy.data.curves.new(name,'CURVE');cu.dimensions='3D';cu.resolution_u=12;cu.bevel_depth=r;cu.bevel_resolution=res;cu.resolution_u=8;cu.use_fill_caps=True
    sp=cu.splines.new('BEZIER');sp.bezier_points.add(len(pts)-1)
    for p,co in zip(sp.bezier_points,pts):p.co=co;p.handle_left_type='AUTO';p.handle_right_type='AUTO'
    sp.use_cyclic_u=cyclic
    o=bpy.data.objects.new(name,cu);current.objects.link(o)
    if root:o.parent=root
    cu.materials.append(material);return o
def rim(name,a,b,outer,inner,material,n=24):
    a,b=Vector(a),Vector(b);d=b-a;q=d.to_track_quat('Z','Y'); verts=[]
    for z,rr in ((0,outer),(d.length,outer),(d.length,inner),(0,inner)):
        for i in range(n): verts.append(a+q@Vector((rr*cos(i*2*pi/n),rr*sin(i*2*pi/n),z)))
    faces=[]
    for j in range(4):
        for i in range(n):faces.append((j*n+i,j*n+(i+1)%n,((j+1)%4)*n+(i+1)%n,((j+1)%4)*n+i))
    return mesh(name,verts,faces,material,.008)
def rivet(x,y,z,r=.032,m=GOLD): return ball('Brass rivet',(x,y,z),(r,r*.65,r),m,10,6)
def poly_ring(name,center,r,n,material,t=.025,axis='front',phase=pi/2):
    x,y,z=center
    if axis=='front':pts=[(x+r*cos(phase+2*pi*i/n),y,z+r*sin(phase+2*pi*i/n)) for i in range(n)]
    else:pts=[(x+r*cos(phase+2*pi*i/n),y+r*sin(phase+2*pi*i/n),z) for i in range(n)]
    for i in range(n):rod(name,pts[i],pts[(i+1)%n],t,material,6)
def emblem(center,s=.20,style='hex',axis='front'):
    x,y,z=center
    if axis=='front':
        poly_ring('Outer rune',center,s,6,RUNE,.018)
        poly_ring('Inner rune',(x,y-.005,z),s*.55,6,RUNE,.014)
        ball('Rune core',(x,y-.018,z),(s*.14,.018,s*.14),RUNE,8,5)
    else:
        poly_ring('Surface rune',center,s,6,RUNE,.015,'top')
        poly_ring('Surface rune inner',(x,y,z+.001),s*.52,6,RUNE,.011,'top')
def crystal(name,loc,scale=(.22,.18,.35)):
    x,y,z=loc; sx,sy,sz=scale;n=6
    v=[(x,y,z+sz)]+[(x+sx*cos(2*pi*i/n),y+sy*sin(2*pi*i/n),z+sz*.2)for i in range(n)]+[(x+sx*.84*cos(2*pi*i/n),y+sy*.84*sin(2*pi*i/n),z-sz*.30)for i in range(n)]+[(x,y,z-sz)]
    f=[];idx=[]
    for i in range(n):
        j=(i+1)%n;f.extend([(0,1+i,1+j),(1+i,7+i,7+j,1+j),(7+i,13,7+j)])
        idx.extend([i%3,(i+1)%3,(i+2)%3])
    o=mesh(name,v,f,TEAL);o.data.materials.append(TL);o.data.materials.append(TD)
    for p,k in zip(o.data.polygons,idx):p.material_index=k
    return o
def buckle(x,y,z,w=.16,h=.18):
    for a,b in [((x-w/2,y,z-h/2),(x+w/2,y,z-h/2)),((x-w/2,y,z+h/2),(x+w/2,y,z+h/2)),((x-w/2,y,z-h/2),(x-w/2,y,z+h/2)),((x+w/2,y,z-h/2),(x+w/2,y,z+h/2))]:rod('Buckle frame',a,b,.024,GOLD,8)
    rod('Buckle tongue',(x,y-.012,z-h*.35),(x,y-.012,z+h*.3),.015,BR,8)
def strap(x,y,z,w,h,material=LIT):box('Leather strap',(x,y,z),(w,.055,h),material,.018)
def wing(name,rootpos,side=1,size=.55):
    # Overlapping rigid feathers, all tapered with beveled ellipsoid surfaces.
    x,y,z=rootpos
    for i,(dx,dz,length) in enumerate([(0.26,.22,.47),(.33,.09,.52),(.30,-.03,.47),(.21,-.13,.33)]):
        a=Vector((x,y,z));b=Vector((x+side*dx*size*2,y+.035,z+dz*size*2));d=b-a
        o=ball(name+' feather %d'%i,(a+b)/2,(.070*size*2,.045*size*2,length*size*.72),WING if i%2==0 else WING2,12,6)
        o.rotation_mode='QUATERNION';o.rotation_quaternion=d.to_track_quat('Z','Y')
def band_y(name,y,r,w,material,x=0,z=.6):return rim(name,(x,y-w/2,z),(x,y+w/2,z),r,r-.065,material)
def leather_pack(tier=1,courier=False,greater=False):
    base=DARK if tier==3 or greater else LE; trim=LIT if tier<3 and not greater else BR
    box('Main stitched bag',(0,0,.66),(1.04,.65,1.05),base,.15)
    box('Reinforced bottom',(0,0,.19),(1.03,.67,.15),DK,.065)
    box('Curved top flap',(0,-.08,1.12),(1.11,.81,.35),trim,.14)
    box('Front flap',(0,-.365,.94),(1.06,.14,.46),trim,.09)
    tube('Flap seam',[(-.46,-.445,1.11),(-.43,-.46,.77),(0,-.46,.72),(.43,-.46,.77),(.46,-.445,1.11)],.014,DK)
    for x in [-.29,.29]:
        strap(x,-.46,.65,.15,.52,DK);strap(x,-.495,.72,.105,.34,LIT);buckle(x,-.53,.66)
        rivet(x,-.53,.88,.024)
    for side in [-1,1]:
        box('Side pocket',(side*.53,-.01,.48),(.20,.42,.48),base,.065)
        box('Side pocket flap',(side*.57,-.02,.72),(.18,.46,.15),trim,.06)
        tube('Rear harness',[(side*.29,.28,1.02),(side*.39,.49,.82),(side*.36,.52,.46),(side*.24,.29,.22)],.055,DK)
    tube('Carry handle',[(-.24,.05,1.22),(-.19,.05,1.41),(.19,.05,1.41),(.24,.05,1.22)],.06,DK)
    if tier in [2,3]:
        col=GREEN if tier==2 else BLUE
        rod('Rolled blanket',(-.60,.04,1.40),(.60,.04,1.40),.165,col,20)
        for x in [-.4,.4]:rim('Blanket lash',(x-.05,.04,1.40),(x+.05,.04,1.40),.185,.15,BR if tier==3 else LIT)
        for x in [-.605,.605]:torus('Rolled spiral',(x,.04,1.40),.105,.014,DK if tier==2 else TD,(1,0,0))
    if tier==3 or greater:
        cone('Rune medallion',(0,-.53,.48),(0,-.65,.48),.255,.255,BR,12)
        cone('Crystal insert',(0,-.65,.48),(0,-.69,.48),.19,.19,TD,8)
        emblem((0,-.707,.48),.14)
    if courier:
        for side in [-1,1]:wing('Courier wing',(side*.48,-.11,.92),side,.66)
        tube('Wing sign left',[(-.27,-.465,.95),(-.12,-.49,.88),(0,-.49,.88)],.032,GOLD)
        tube('Wing sign right',[(.27,-.465,.95),(.12,-.49,.88),(0,-.49,.88)],.032,GOLD)
def sack(kind):
    materials={'pouch':(LIT,DK),'cloth':(CLOTH,CLOTHDK),'bottomless':(DARK,IRON)}
    main,fold=materials[kind]; n=24; rings=[(.10,.43),(.23,.60),(.55,.61),(.85,.39),(1.02,.24),(1.12,.27),(1.23,.35)]
    verts=[]
    for j,(z,r) in enumerate(rings):
        for i in range(n):
            t=i*2*pi/n; rr=r*(1+(.035 if j<4 else .10)*cos(6*t))
            verts.append((rr*cos(t),rr*.77*sin(t),z+(.045*sin(5*t) if j==6 else 0)))
    faces=[tuple(range(n-1,-1,-1))]
    for j in range(len(rings)-1):
        for i in range(n):faces.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    # inset opening
    for i in range(n):
        t=i*2*pi/n;verts.append((.23*cos(t),.18*sin(t),1.17+.035*sin(5*t)))
    for i in range(n):faces.append((6*n+i,6*n+(i+1)%n,7*n+(i+1)%n,7*n+i))
    faces.append(tuple(range(7*n,8*n)))
    o=mesh('Gathered pouch fabric',verts,faces,main,.025);o.data.materials.append(fold)
    for p in o.data.polygons:
        p.use_smooth=True
        if p.index==len(o.data.polygons)-1:p.material_index=1
    torus('Drawstring collar',(0,0,1.015),.265,.041,GOLD if kind=='bottomless' else WOOD)
    tube('Tied cord',[(.14,-.23,1.05),(.40,-.33,.98),(.50,-.32,.77),(.56,-.31,.68)],.035,GOLD)
    tube('Second tied cord',[(.15,-.22,1.05),(.50,-.24,1.09),(.61,-.25,.96)],.028,GOLD)
    if kind=='bottomless':emblem((0,-.48,.55),.21)
    else:
        for rr in [.17,.085]:poly_ring('Embossed sigil',(0,-.48,.50),rr,4,fold,.016)
def boot(x=0,tall=False,winged=False,speed=False,advanced=False):
    height=1.22 if tall else .92
    box('Sole',(x,-.13,.12),(.55,.94,.18),DK,.075)
    box('Sole rim',(x,-.15,.215),(.57,.93,.10),LIT,.045)
    box('Rounded toe',(x,-.31,.36),(.52,.57,.34),LE,.13)
    box('Toe cap',(x,-.48,.35),(.49,.22,.23),LIT,.07)
    box('Ankle',(x,.08,.49),(.48,.50,.56),LE,.09)
    cone('Boot shaft',(x,.08,.44),(x,.08,height),.245,.30,DARK if tall else LE,16)
    rim('Open boot cuff',(x,.08,height-.04),(x,.08,height+.08),.324,.24,LIT,18)
    cone('Interior shadow',(x,.08,height-.07),(x,.08,height-.05),.235,.235,DK,16)
    for z in [.50,height-.22]:
        rim('Ankle leather band',(x,.08,z-.035),(x,.08,z+.035),.267,.228,BR if tall else LIT,16)
        buckle(x,-.193,z,.15,.135)
    if tall:box('Shin plate',(x,-.18,.82),(.34,.10,.42),IRON,.055)
    tube('Toe stitched seam',[(x-.21,-.48,.39),(x,-.57,.43),(x+.21,-.48,.39)],.012,DK)
    if winged: wing('Boot wing',(x+.21,.05,height-.22),1,.86);wing('Boot wing',(x-.21,.09,height-.22),-1,.65 if advanced else .42)
    if speed:
        for i in range(3):
            x0=x+.18;z=.32+i*.17
            mesh('Speed streak',[(x0,.22,z),(x0+.61,.65,z+.16),(x0+.14,.37,z+.045),(x0+.09,.29,z-.03)],[(0,1,2,3)],RUNE)
def glove(x=0,y=0,z=0,tier=0,quick=False):
    # Fingers point toward -Y. Wrist behind palm. Gauntlet sits with slight curled digits.
    base=LE if tier<2 else DARK
    box('Glove palm',(x,y,z+.22),(.62,.63,.23),base,.10)
    box('Leather knuckle pad',(x,y-.25,z+.30),(.60,.29,.18),LIT,.065)
    cone('Wrist cuff',(x,y+.25,z+.20),(x,y+.67,z+.20),.29,.34,base,12)
    rim('Cuff border',(x,y+.58,z+.20),(x,y+.70,z+.20),.35,.27,BR,16)
    for i in range(4):
        fx=x+(-.225+i*.15);length=[.31,.39,.37,.30][i]
        box('Finger segment',(fx,y-.39,z+.19),(.125,length,.17),LE,.048,rot=(.23,0,0))
        box('Finger tip',(fx,y-.54-length*.20,z+.13),(.12,.18,.16),LIT,.049,rot=(.42,0,0))
        if tier:box('Finger armor',(fx,y-.40,z+.29),(.105,.18,.06),BR if tier<3 else IRON,.015)
    o=box('Thumb',(x-.37,y-.04,z+.16),(.20,.38,.20),LE,.06,rot=(0,0,-.55))
    if tier:
        box('Back of hand armor',(x,y+.04,z+.36),(.55,.42,.10),IRON if tier>=2 else BR,.055)
        box('Armor inset',(x,y+.03,z+.423),(.34,.23,.04),DARK if tier==1 else (TD if tier>=3 else LE),.035)
        for a in [-.22,.22]:
            ball('Plate rivet',(x+a,y-.08,z+.421),(.026,.026,.017),GOLD,8,5)
        rim('Gauntlet brass trim',(x,y+.27,z+.20),(x,y+.34,z+.20),.31,.26,BR)
    if tier>=3:
        box('Turquoise knuckle insert',(x,y-.24,z+.405),(.40,.08,.055),TEAL,.022)
        for i in range(3):box('Conductive bar',(x-.16+i*.16,y+.39,z+.45),(.085,.16,.04),RUNE,.015)
    if quick:
        for i in range(3):
            zl=z+.10+i*.115
            mesh('Speed streak',[(x+.26,y+.15,zl),(x+.96,y+.45,zl+.08),(x+.6,y+.24,zl+.025),(x+.31,y+.11,zl-.02)],[(0,1,2,3)],TEAL if i%2 else RUNE)
def scraper(wide=False):
    w=1.47 if wide else .82
    verts=[(-w/2,-.10,0),(w/2,-.10,0),(w*.37,-.04,.58),(-w*.37,-.04,.58),(-w/2,.00,0),(w/2,.00,0),(w*.37,.07,.58),(-w*.37,.07,.58)]
    mesh('Beveled scraper blade',verts,[(0,1,2,3),(4,7,6,5),(0,4,5,1),(0,3,7,4),(1,5,6,2),(2,6,7,3)],IRON,.017)
    box('Sharpened cutting edge',(0,-.065,.055),(w,.055,.105),EDGE,.012)
    box('Brass blade spine',(0,.01,.55),(w*.78,.20,.14),BR,.04)
    box('Handle tang',(0,.10,.69),(.27,.22,.22),DARK,.035)
    box('Carved wooden grip',(0,.15,.99),(.23,.23,.61),WOOD,.055,rot=(-.2,0,0))
    for j in range(3):box('Grip detail',(0,.023,.82+j*.14),(.19,.035,.055),LIT,.01)
    for x in [-w*.30,w*.30]:rivet(x,-.105,.54,.03)
def brush(rotary=0):
    if not rotary:
        box('Wooden brush block',(0,0,.57),(1.30,.72,.27),WOOD,.065)
        box('Beveled brass trim',(0,0,.70),(1.23,.64,.075),BR,.025)
        box('Crystal grip',(0,0,.82),(.64,.30,.18),TEAL,.055)
        for i in range(9):
            for j in range(5):
                x=-.55+i*.137;y=-.27+j*.135
                a=(x,y,.46);b=(x*1.12,y*1.17,.10+random.random()*.045)
                cone('Fiber bundle',b,a,.057,.047,BRISTLE if (i+j)%3 else BRISTLED,7,.004)
    else:
        rod('Brush housing',(0,0,.39),(0,0,.64),.52,BR,24)
        rod('Brush housing upper',(0,0,.64),(0,0,.75),.43,DARK,24)
        for ring,n in [(.37,22),(.23,16),(.09,8)]:
            for i in range(n):
                t=i*2*pi/n; c=cos(t);s=sin(t)
                cone('Rotary fiber bundle',(c*ring*1.13,s*ring*1.13,.06+random.random()*.035),(c*ring,s*ring,.41),.070,.055,TEAL if rotary==2 and i%3 else BRISTLE,7,.005)
        rod('Motor top',(0,0,.75),(0,0,.91),.23,DARK,16)
        torus('Motor brass collar',(0,0,.79),.23,.034,GOLD)
        for a in [0,pi/2,pi,pi*1.5]:ball('Housing fastener',(.43*cos(a),.43*sin(a),.71),(.035,.035,.021),EDGE,10,6)
        if rotary==1:
            rod('Crank shaft',(0,0,.89),(.34,0,.89),.055,IRON)
            rod('Crank handle',(.34,0,.89),(.56,0,.89),.083,WOOD)
        else:
            tube('Power loop',[(-.28,.04,.79),(-.36,.28,1.13),(.28,.29,1.12),(.38,.04,.65)],.072,TD)
            tube('Glowing cable',[(-.28,.00,.80),(-.36,.24,1.13),(.28,.25,1.12),(.38,.00,.65)],.027,RUNE)
            rod('Magic motor core',(0,0,.90),(0,0,.99),.16,TEAL,12)
def nozzle(kind):
    # Horizontal craft tool: hollow inlet at -Y, motor and handle toward +Y.
    if kind in ['vacuum','cyclone','spider']:
        r=.34 if kind=='vacuum' else .30;z=.57
        rim('Hollow suction nozzle',(0,-.75,z),(0,-.39,z),r,r*.77,IRON,24)
        band_y('Nozzle lip',-.73,r+.035,.085,EDGE,z=z)
        cone('Dark recessed chamber',(0,-.405,z),(0,-.34,z),r*.76,r*.76,GLASS,24)
        cone('Stepped body',(0,-.38,z),(0,-.09,z),r,.41,DARK,18)
        band_y('Brass front collar',-.22,.39,.095,BR,z=z)
        rod('Main canister',(0,-.06,z),(0,.65,z),.39,DARK,20)
        if kind=='vacuum':
            rod('Turquoise collection tank',(0,.10,z),(0,.55,z),.405,TEAL,18)
            for y in [.11,.54]:band_y('Tank clamp',y,.43,.078,BR,z=z)
            tube('Carry handle',[(-.01,-.02,.95),(-.01,.07,1.17),(-.01,.46,1.17),(-.01,.54,.95)],.067,DARK)
        elif kind=='cyclone':
            rim('Turbine frame',(0,.64,z),(0,.81,z),.43,.32,IRON)
            cone('Turbine disc',(0,.66,z),(0,.69,z),.32,.32,TD,24)
            for i in range(8):
                t=i*2*pi/8; a=Vector((.04*cos(t),.71,z+.04*sin(t)));b=Vector((.29*cos(t+.35),.71,z+.29*sin(t+.35)));d=b-a
                o=box('Turbine blade',(a+b)/2,(.082,.055,d.length),TEAL,.016);o.rotation_mode='QUATERNION';o.rotation_quaternion=d.to_track_quat('Z','Y')
            cone('Turbine hub',(0,.69,z),(0,.83,z),.10,.08,BR,12)
            tube('Copper return hose',[(.35,.50,z),(.56,.43,.24),(.52,-.18,.18),(.32,-.38,.34)],.07,LE)
        else:
            tube('Flexible hose',[(.26,.60,z),(.65,.63,.65),(.75,.30,.22),(.45,-.31,.20),(.18,-.44,.33)],.095,BLACK)
            for i in range(8):
                y=.53-i*.075
                torus('Hose cuff detail',(.64,y,.37+.15*cos(i*.4)),.10,.022,IRON,(0,1,0),12,6)
            band_y('Copper motor clamp',.33,.41,.12,BR,z=z)
        cone('Motor end cap',(0,.61,z),(0,.72,z),.40,.31,DARK,20)
    else:
        large=kind=='sprayer_ii';z=.89
        rod('Sprayer pipe',(0,-.61,z),(0,.54,z),.085,BR)
        rim('Hollow spray tip',(0,-.73,z),(0,-.59,z),.11,.054,GOLD)
        box('Bronze valve body',(0,.0,z),(.30,.42,.26),BR,.045)
        box('Valve top',(0,.02,z+.17),(.18,.23,.10),DARK,.03)
        if not large:
            cone('Bottle shoulder',(0,0,.61),(0,0,.76),.24,.12,TEAL,16)
            rod('Magic solution bottle',(0,0,.19),(0,0,.61),.25,TEAL,16)
            cone('Bottle bottom',(0,0,.12),(0,0,.19),.20,.25,TD,16)
            emblem((0,-.255,.39),.11)
            box('Angled handle',(0,.36,.53),(.15,.20,.56),WOOD,.055,rot=(-.32,0,0))
        else:
            rod('Pressure reservoir',(0,-.30,.40),(0,.49,.40),.36,TEAL,16)
            for y in [-.24,.40]:band_y('Reservoir straps',y,.39,.11,BR,z=.4)
            cone('Tank end cap',(0,-.37,.4),(0,-.30,.4),.30,.36,DARK,16)
            emblem((0,-.39,.4),.16)
            tube('Carry handle',[(0,-.24,.82),(0,-.08,1.12),(0,.34,1.12),(0,.46,.82)],.065,DARK)
            tube('Power hose',[(.32,.47,.43),(.57,.55,.61),(.57,-.09,.95),(.19,-.22,.92)],.07,LE)
def staff(wind=False):
    rod('Carved staff shaft',(0,0,.06),(0,0,1.56),.075,WOOD,12)
    for z in [.13,.25,1.19,1.38,1.51]:
        rim('Brass ferrule',(0,0,z-.04),(0,0,z+.04),.105,.074,BR,12)
    rod('Wrapped grip',(0,0,.55),(0,0,1.11),.092,DK,12)
    for i in range(7):torus('Grip wrap',(0,0,.58+i*.08),.093,.014,LIT,segments=16,sides=6)
    z=1.81
    crystal('Ancient focus crystal',(0,0,z),(.22,.17,.30))
    torus('Crystal cage',(0,0,z),.28,.047,BR,(0,1,0),20,8)
    for i in range(5):
        t=i*2*pi/5+pi/2
        ball('Cage clasp',(.28*cos(t),-.025,z+.28*sin(t)),(.079,.078,.079),GOLD,12,6)
    if wind:
        for r,h in [(.48,1.73),(.66,1.60)]:
            pts=[(r*cos(t),r*sin(t)*.48,h+.045*sin(t*2)) for t in [i*2*pi/30 for i in range(29)]]
            tube('Wind orbit',pts,.023,RUNE)
def pixie(loc=(0,0,0),s=1,greater=False):
    # Build at origin and transform all new parts; squat mechanical sprites, no humanoid fairy.
    before=set(current.objects)
    box('Pixie brass shell',(0,0,.47),(.55,.43,.51),BR,.15)
    box('Top steel cap',(0,0,.70),(.30,.28,.14),IRON,.05)
    cone('Front bezel',(0,-.23,.48),(0,-.29,.48),.205,.205,GOLD,12)
    crystal('Pixie eye',(0,-.32,.48),(.13,.065,.13))
    for a in [-1,1]:
        wing('Pixie wing',(a*.25,.03,.55),a,.57)
        rod('Dangle leg',(a*.13,0,.26),(a*.19,-.02,.04),.045,DARK)
        ball('Pixie foot',(a*.19,-.06,.04),(.065,.075,.05),IRON,10,6)
    if greater:
        for a in [-1,1]:box('Reinforced side',(a*.26,0,.46),(.12,.27,.32),IRON,.04)
    for o in set(current.objects)-before:
        o.location=Vector(loc)+o.location*s;o.scale*=s
def group_pixies(n):
    coords={1:[(0,0,.15,1.05)],2:[(-.42,.03,.34,.83),(.45,-.11,.10,.72)],3:[(-.56,.10,.15,.69),(0,.12,.66,.8),(.56,-.05,.10,.67)],4:[(-.48,.15,.55,.62),(.45,.02,.65,.59),(-.38,-.1,.02,.65),(.42,-.15,.08,.64)]}
    for x,y,z,s in coords[n]:pixie((x,y,z),s)
def lantern():
    rod('Lantern base',(0,0,.08),(0,0,.20),.39,DARK,8)
    rod('Golden chamber',(0,0,.20),(0,0,.83),.28,YELLOW,8)
    rod('Lantern top band',(0,0,.80),(0,0,.90),.40,IRON,8)
    cone('Hipped roof',(0,0,.89),(0,0,1.10),.39,.19,DARK,8)
    for i in range(8):
        t=i*2*pi/8+pi/8;x=.33*cos(t);y=.33*sin(t)
        rod('Steel cage', (x,y,.17),(x,y,.86),.032,IRON,8)
    torus('Handle loop',(0,0,1.24),.19,.033,DARK,(0,1,0))
def cloak():
    n=16;v=[]
    for j,(zz,rx,ry) in enumerate([(1.38,.24,.21),(1.15,.36,.27),(.73,.56,.32),(.13,.83,.41)]):
        for i in range(n+1):
            t=-pi*.04+i*(pi*1.92)/n
            # opening faces camera -Y
            a=t-pi/2;r=1+.06*cos(6*t)
            v.append((rx*r*cos(a),ry*r*sin(a),zz+.06*cos(5*t) if j==3 else zz))
    f=[]
    for j in range(3):
        for i in range(n):f.append((j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i))
    o=mesh('Heavy wool cloak',v,f,GREEN);o.modifiers.new('Cloth thickness','SOLIDIFY').thickness=.045;bevel(o,.018)
    for i in [0,n]:tube('Gold front edging',[v[j*(n+1)+i] for j in range(4)],.035,GOLD)
    tube('Gold hem',v[3*(n+1):],.035,GOLD)
    torus('Collar',(0,0,1.35),.26,.065,BR)
    cone('Collar clasp',(0,-.27,1.28),(0,-.33,1.28),.12,.10,GOLD,6)
    crystal('Clasp crystal',(0,-.36,1.28),(.07,.034,.07))
    emblem((.28,-.30,.50),.115)
def compression():
    box('Dark crate body',(0,0,.64),(1.18,.94,1.12),DARK,.065)
    for x in [-.57,.57]:
        for y in [-.43,.43]:box('Vertical wooden corner',(x,y,.64),(.11,.11,1.18),WOOD,.021)
    for z in [.12,1.15]:
        for y in [-.47,.47]:box('Wooden rails',(0,y,z),(1.28,.16,.17),WOOD,.028)
        for x in [-.59,.59]:box('Wooden side rails',(x,0,z),(.16,1.03,.17),WOOD,.028)
        for x in [-.58,.58]:
            for y in [-.45,.45]:
                box('Brass corner block',(x,y,z),(.23,.22,.23),BR,.033)
                rivet(x,y-.12 if y<0 else y+.12,z,.031)
    crystal('Front compression crystal',(0,-.52,.64),(.22,.075,.32))
    emblem((0,0,1.26),.22,axis='top')
def connection():
    # monolithic carved rune stone
    verts=[(-.52,-.25,.10),(.52,-.25,.10),(.49,-.25,1.08),(.25,-.25,1.43),(-.20,-.25,1.51),(-.50,-.25,1.23)]
    verts += [(x,y+.45,z) for x,y,z in verts]
    n=6;f=[tuple(range(n)),tuple(range(n,2*n))[::-1]]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh('Ancient rune monolith',verts,f,STONE,.075)
    emblem((0,-.30,.91),.26)
    for x in [-.27,0,.27]:
        rod('Lower rune stroke',(x,-.305,.32),(x,-.305,.50),.024,RUNE)
        rod('Lower rune branch',(x-.05,-.305,.45),(x,-.305,.40),.018,RUNE)
    for i,(x,y,r) in enumerate([(-.54,-.02,.24),(.55,-.08,.23),(-.33,-.39,.17),(.37,-.40,.18),(.53,.27,.22)]):
        ball('Base rubble',(x,y,.14),(r,r*.8,r*.7),MOSS if i in [2,4] else STONED,8,5,False)
def dexterity():
    z=.64;cone('Gear medallion',(0,-.09,z),(0,.10,z),.48,.48,BR,24)
    for i in range(10):
        a=i*2*pi/10;box('Gear tooth',(.50*cos(a),0,z+.50*sin(a)),(.21,.20,.20),GOLD,.027,rot=(0,-a,0))
    cone('Inset disc',(0,-.12,z),(0,-.095,z),.37,.37,DARK,24)
    torus('Brass circular rim',(0,-.13,z),.39,.028,GOLD,(0,1,0))
    ball('Runner head',(.11,-.155,.86),(.075,.035,.075),RUNE,12,7)
    for p,q in [((.04,.78),(-.06,.58)),((.04,.78),(.19,.66)),((.19,.66),(.30,.73)),((.04,.78),(-.13,.72)),((-.13,.72),(-.25,.63)),((-.06,.58),(.12,.50)),((.12,.50),(.19,.32)),((-.06,.58),(-.20,.44)),((-.20,.44),(-.32,.45))]:
        rod('Running rune',(p[0],-.16,p[1]),(q[0],-.16,q[1]),.031,RUNE,8)
def grapple():
    # metal triple claw and coiled rope
    rod('Hook stem',(0,0,.40),(0,0,1.30),.068,IRON)
    ball('Hook crown',(0,0,1.34),(.12,.12,.11),IRON,12,6)
    for i in range(3):
        a=i*2*pi/3
        pts=[(0,0,1.30),(.26*cos(a),.26*sin(a),1.44),(.46*cos(a),.46*sin(a),1.32),(.51*cos(a),.51*sin(a),1.10)]
        tube('Curved grappling claw',pts,.066,IRON)
        cone('Hook tip',pts[-1],(.47*cos(a),.47*sin(a),1.03),.067,.01,EDGE,10)
    for i in range(3):torus('Coiled rope',(0,0,.10+i*.067),.48-i*.035,.045,BRISTLED,segments=32,sides=8)
    tube('Loose rope',[(-.44,-.08,.20),(-.60,-.35,.13),(-.20,-.55,.12),(.17,-.37,.29),(0,0,.48)],.042,GOLD)
    torus('Hook eye',(0,0,.46),.105,.042,BR,(0,1,0))
def levitation():
    rim('Levitation plinth',(0,0,.05),(0,0,.16),.53,.33,BR,24)
    torus('Rune plinth trim',(0,0,.18),.43,.035,GOLD)
    crystal('Floating core',(0,0,.85),(.26,.23,.49))
    for x in [-.55,.55]:crystal('Floating shard',(x,0,.61),(.13,.105,.21))
def portable():
    # lathed open cauldron with rim and interior
    n=24;rings=[(.09,.30),(.16,.42),(.44,.57),(.69,.50),(.75,.48),(.75,.39),(.63,.37)]
    v=[(r*cos(i*2*pi/n),r*sin(i*2*pi/n),z)for z,r in rings for i in range(n)]
    f=[tuple(range(n-1,-1,-1))]
    for j in range(len(rings)-1):
        for i in range(n):f.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    f.append(tuple(range((len(rings)-1)*n,len(rings)*n)))
    mesh('Cast iron cauldron',v,f,DARK,.018)
    torus('Thick cauldron rim',(0,0,.75),.46,.065,IRON)
    rod('Magic liquid',(0,0,.65),(0,0,.67),.375,TEAL,24)
    for i in range(3):
        a=i*2*pi/3+pi/2
        cone('Cauldron foot',(.40*cos(a),.40*sin(a),.06),(.32*cos(a),.32*sin(a),.25),.075,.11,IRON,12)
    for x in [-.53,.53]:torus('Side handle',(x,0,.58),.125,.033,BR,(1,0,0))
    emblem((0,-.58,.44),.17)
    # sculptural magical vapor; stable actual geometry (no transparency needed)
    for i in [-1,0,1]:
        tube('Magic vapor',[(i*.14,0,.72),(i*.17+.05,0,.86),(i*.15-.04,0,1.02),(i*.16+.04,0,1.15+(.10 if i==0 else 0))],.035,TEAL,2)

ASSETS=[
('ancient_staff','Ancient Staff',lambda:staff(False)),('backpack','Backpack',lambda:leather_pack(1)),('backpack_ii','Backpack II',lambda:leather_pack(2)),('backpack_iii','Backpack III',lambda:leather_pack(3)),('boots','Boots',lambda:[boot(x) for x in [-.34,.34]]),('bottomless','Bottomless',lambda:sack('bottomless')),('bright','Bright',lantern),('brush','Brush',lambda:brush(0)),('climb_i','Climb I',lambda:glove(tier=1)),
('climb_ii','Climb II',lambda:glove(tier=2)),('climb_iii','Climb III',lambda:glove(tier=3)),('cloak','Cloak',cloak),('cloth_bag','Cloth Bag',lambda:sack('cloth')),('compression','Compression',compression),('connection','Connection',connection),('courier','Courier',lambda:leather_pack(1,True)),('cyclone','Cyclone',lambda:nozzle('cyclone')),('dexterity','Dexterity',dexterity),
('gloves','Gloves',lambda:[glove(x=x) for x in [-.46,.46]]),('grapple','Grapple',grapple),('greater','Greater',lambda:leather_pack(3,False,True)),('legs','Legs',lambda:[boot(x,tall=True) for x in [-.34,.34]]),('levitation','Levitation',levitation),('pixie','Pixie',lambda:group_pixies(1)),('pixie_i','Pixie I',lambda:group_pixies(2)),('pixies','Pixies',lambda:group_pixies(3)),('portable','Portable',portable),
('pouch','Pouch',lambda:sack('pouch')),('quick_i','Quick I',lambda:glove(tier=0,quick=True)),('quick_ii','Quick II',lambda:glove(tier=2,quick=True)),('rotary','Rotary',lambda:brush(1)),('rotary_ii','Rotary II',lambda:brush(2)),('scraper','Scraper',lambda:scraper(False)),('spider','Spider',lambda:nozzle('spider')),('sprayer','Sprayer',lambda:nozzle('sprayer')),('sprayer_ii','Sprayer II',lambda:nozzle('sprayer_ii')),
('sprint','Sprint',lambda:boot(speed=True)),('sprint_ii','Sprint II',lambda:boot(winged=True,speed=True)),('swarm','Swarm',lambda:group_pixies(4)),('vacuum','Vacuum',lambda:nozzle('vacuum')),('wide_scraper','Wide Scraper',lambda:scraper(True)),('wind_boots','Wind Boots',lambda:boot(winged=True,advanced=True)),('wind_staff','Wind Staff',lambda:staff(True))]
# Collection creation and export while the root is at its local origin.
asset_collections=[]
def bounds(col):
    bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get(); pts=[]
    for o in col.objects:
        if o.type in ('MESH','CURVE'):
            ev=o.evaluated_get(dg)
            pts.extend([o.matrix_world@Vector(co) for co in ev.bound_box])
    return Vector(tuple(min(p[i] for p in pts) for i in range(3))),Vector(tuple(max(p[i] for p in pts) for i in range(3)))
def convert_curves(col):
    curves=[o for o in col.objects if o.type=='CURVE']
    for o in curves:
        bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
        bpy.ops.object.convert(target='MESH')
for i,(key,label,fn) in enumerate(ASSETS):
    current=bpy.data.collections.new(label);sc.collection.children.link(current)
    root=bpy.data.objects.new(key,None);current.objects.link(root);root.empty_display_size=.16
    fn()
    convert_curves(current)
    lo,hi=bounds(current)
    # center X/Y and put asset base at floor; retain editable individual parts.
    shift=Vector((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z))
    for o in list(current.objects):
        if o!=root:o.location+=shift
    bpy.context.view_layer.update()
    lo,hi=bounds(current)
    bpy.ops.object.select_all(action='DESELECT')
    for o in current.objects:o.select_set(True)
    bpy.context.view_layer.objects.active=root
    path=OUT+'/glb/'+key+'.glb'
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_materials='EXPORT',export_animations=False)
    dg=bpy.context.evaluated_depsgraph_get();tri=0
    for o in current.objects:
        if o.type=='MESH':
            ev=o.evaluated_get(dg); m=ev.to_mesh();m.calc_loop_triangles();tri+=len(m.loop_triangles);ev.to_mesh_clear()
    report.append({'id':key,'name':label,'file':'glb/'+key+'.glb','objects':len(current.objects)-1,'triangles':tri,'dimensions_m':[round(v,3) for v in (hi-lo)]})
    root['asset_id']=key;root['asset_name']=label;root['reference']='WrongWorld approved equipment sheet'
    current.asset_mark()
    asset_collections.append((current,root,lo,hi,key,label))
    print('ASSET %02d/43 %s tri=%d'%(i+1,key,tri),flush=True)
# Arrange source assets in an editable floor grid.
for i,(col,r,lo,hi,key,label) in enumerate(asset_collections):
    r.location=((i%9)*2.65,(i//9)*3.0,0)
    col.instance_offset=r.location
# Gallery camera is orthographic, with a separate display scene using collection instances.
gallery=bpy.data.scenes.new('WrongWorld | Reference Sheet')
world=bpy.data.worlds.new('Studio ambient');gallery.world=world;world.use_nodes=True
world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.30,.37,.48,1)
world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.48
gcol=bpy.data.collections.new('Gallery display (instances only)');gallery.collection.children.link(gcol)
current=gcol;root=None
cam_data=bpy.data.cameras.new('Gallery Camera');cam=bpy.data.objects.new('Gallery Camera',cam_data);gcol.objects.link(cam)
cam.location=(6,-13,8.4);cam.rotation_euler=(-Vector(cam.location)).to_track_quat('-Z','Y').to_euler();gallery.camera=cam;cam_data.type='ORTHO';cam_data.ortho_scale=25.8
quat=cam.rotation_euler.to_quaternion();right=quat@Vector((1,0,0));up=quat@Vector((0,1,0));toward=quat@Vector((0,0,1))
def label_text(body,loc,size,matl):
    d=bpy.data.curves.new(body,'FONT');d.body=body;d.size=size;d.align_x='CENTER';d.align_y='CENTER';d.materials.append(matl)
    o=bpy.data.objects.new(body,d);gcol.objects.link(o);o.location=loc;o.rotation_euler=cam.rotation_euler;return o
# Separate cards in camera plane, depth offsets prevent overlaps.
for i,(col,r,lo,hi,key,label) in enumerate(asset_collections):
    row=i//9; colnum=i%9
    if row==4: cx=(colnum-3)*2.84
    else:cx=(colnum-4)*2.84
    cy=(2-row)*2.64-.10
    center=right*cx+up*cy
    # bounding-box projection determines scale and compensates center.
    verts=[Vector((x,y,z))for x in [lo.x,hi.x]for y in [lo.y,hi.y]for z in [lo.z,hi.z]]
    # slightly cant staves to reflect concept sheet
    q=Quaternion((0,0,1),0)
    if key in ['ancient_staff','wind_staff']:q=Quaternion(toward,-.48)
    proj=[q@p for p in verts]; minx=min(p.dot(right) for p in proj);maxx=max(p.dot(right) for p in proj);miny=min(p.dot(up) for p in proj);maxy=max(p.dot(up) for p in proj)
    s=min(2.32/(maxx-minx),1.87/(maxy-miny))
    inst=bpy.data.objects.new('Display '+label,None);gcol.objects.link(inst);inst.instance_type='COLLECTION';inst.instance_collection=col;inst.rotation_mode='QUATERNION';inst.rotation_quaternion=q;inst.scale=(s,s,s)
    inst.location=center+up*.17-right*((minx+maxx)*.5*s)-up*((miny+maxy)*.5*s)
    # square card positioned behind model, aligned with camera.
    card=box('Card '+label,center-toward*2.8,(2.67,2.48,.035),BACK,.02);card.rotation_euler=cam.rotation_euler
    label_text(label.upper(),center-up*1.08+toward*.15,.23,WHITE)
label_text('WRONGWORLD   /   EQUIPMENT & ABILITIES',up*7.20,.39,WHITE)
def light(name,loc,energy,color,type='AREA',size=10):
    d=bpy.data.lights.new(name,type);d.energy=energy;d.color=color
    if type=='AREA':d.shape='DISK';d.size=size
    o=bpy.data.objects.new(name,d);gcol.objects.link(o);o.location=loc;o.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
light('Key sunlight',(-6,-9,12),2.3,(1,.86,.68),'SUN')
light('Fill sunlight',(6,-5,5),1.15,(.62,.83,1),'SUN')
light('Rim sunlight',(0,5,9),1.4,(.75,.9,1),'SUN')
gallery.render.engine='CYCLES';gallery.cycles.samples=32;gallery.cycles.use_denoising=False;gallery.cycles.max_bounces=4;gallery.cycles.diffuse_bounces=2;gallery.cycles.glossy_bounces=2
gallery.render.resolution_x=2600;gallery.render.resolution_y=1560;gallery.render.resolution_percentage=100
cam_data.ortho_scale=26.1
gallery.render.image_settings.file_format='PNG';gallery.render.filepath='//WrongWorld_Asset_Preview.png'
gallery.view_settings.view_transform='AgX'

# Unlit gallery cards and labels, with separate studio ambient and camera background.
def flat_gallery(mat,color):
    n=mat.node_tree.nodes;n.clear()
    output=n.new('ShaderNodeOutputMaterial');em=n.new('ShaderNodeEmission');em.inputs['Color'].default_value=(*color,1);em.inputs['Strength'].default_value=1
    mat.node_tree.links.new(em.outputs[0],output.inputs['Surface'])
flat_gallery(BACK,(.015,.020,.035))
flat_gallery(WHITE,(.82,.76,.61))
wn=world.node_tree.nodes;wl=world.node_tree.links;ambient=wn.get('Background');worldout=wn.get('World Output')
lp=wn.new('ShaderNodeLightPath');background=wn.new('ShaderNodeBackground');background.inputs['Color'].default_value=(.007,.010,.017,1)
mix=wn.new('ShaderNodeMixShader');wl.new(lp.outputs['Is Camera Ray'],mix.inputs[0]);wl.new(ambient.outputs[0],mix.inputs[1]);wl.new(background.outputs[0],mix.inputs[2]);wl.new(mix.outputs[0],worldout.inputs['Surface'])
gallery.view_settings.exposure=.35
gallery.render.resolution_x=2200;gallery.render.resolution_y=1320;gallery.cycles.samples=20

# main scene viewport and metadata
sc.world=world
sc['Description']='43 editable procedural models based on approved WrongWorld equipment reference. Individual GLB assets at local origins.'
# Set initial scene to gallery's source scene for easy editing, and frame the main view.
bpy.context.window.scene=sc
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_distance=34
        area.spaces.active.region_3d.view_location=(10.6,6.0,0.1)
        area.spaces.active.region_3d.view_rotation=Quaternion((1,0,0),.8)
        area.spaces.active.shading.type='MATERIAL' if False else 'SOLID'
        area.spaces.active.shading.color_type='MATERIAL'
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/WrongWorld_Equipment.blend',compress=True)
with open(OUT+'/manifest.json','w') as f:json.dump({'assets':report,'count':len(report),'notes':'Unrigged static meshes; Blender Z-up, glTF Y-up; root at base center. Dimensions are design scale, not final game units.'},f,indent=2)
print('SAVED .blend and 43 GLBs',flush=True)
bpy.context.window.scene=gallery
bpy.ops.render.render(write_still=True)
print('RENDER_FINISHED',flush=True)
