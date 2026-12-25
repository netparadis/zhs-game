# Makes the avatar more muscular: pushes body + clothes vertices outward along normals,
# weighted by which bones they follow (chest, shoulders, arms, thighs). Also widens the shoulders slightly.
import sys, json, struct, numpy as np
src, dst = sys.argv[1], sys.argv[2]
K = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
raw = open(src,'rb').read()
clen = struct.unpack_from('<I', raw, 12)[0]
j = json.loads(raw[20:20+clen]); bo = 20+clen+8
blen = struct.unpack_from('<I', raw, 20+clen)[0]
B = bytearray(raw[bo:bo+blen])
names = [n.get('name','') for n in j['nodes']]
def arr(i):
    a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
    comps = {'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    dt = {5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
    off = bv.get('byteOffset',0)+a.get('byteOffset',0)
    stride = bv.get('byteStride',0)
    isz = np.dtype(dt).itemsize*comps
    assert stride in (0, isz), (stride, isz)
    A = np.frombuffer(B, dt, a['count']*comps, off).reshape(a['count'],comps).copy()
    if a.get('normalized'): A = A/float(np.iinfo(np.dtype(dt)).max)
    return A, off, a
# cm of push per bone (body); clothes get a bit more so skin never pokes through
AMT = {'Spine2':2.2,'Spine1':1.1,'Spine':0.3,'LeftShoulder':2.0,'RightShoulder':2.0,'LeftArm':2.5,'RightArm':2.5,
       'LeftForeArm':1.6,'RightForeArm':1.6,'LeftUpLeg':1.2,'RightUpLeg':1.2,'LeftLeg':0.5,'RightLeg':0.5,'Neck':0.5}
def amt_for(n):
    for k,v in AMT.items():
        if n == k or (n.startswith(k) and n[len(k):].isdigit() and k in ('LeftForeArm','RightForeArm','LeftArm','RightArm')): return v
    return 0.0
skin_of = {}
for n in j['nodes']:
    if 'mesh' in n and 'skin' in n: skin_of[n['mesh']] = n['skin']
for mi, m in enumerate(j['meshes']):
    nm = m['name']
    if nm == 'AvatarHead' or 'Eye' in nm or 'Teeth' in nm or 'shoes' in nm.lower(): 
        if nm != 'AvatarHead': continue
    if mi not in skin_of: continue
    joints = j['skins'][skin_of[mi]]['joints']
    ja = np.array([amt_for(names[n]) for n in joints])
    cloth = 1.22 if 'outfit' in nm.lower() else 1.0
    for p in m['primitives']:
        at = p['attributes']
        if 'JOINTS_0' not in at: continue
        P, po, pa = arr(at['POSITION']); N,_,_ = arr(at['NORMAL']); J,_,_ = arr(at['JOINTS_0']); Wt,_,_ = arr(at['WEIGHTS_0'])
        push = (ja[J.astype(int)]*Wt).sum(1) * 0.01 * K * cloth
        if nm == 'AvatarHead': push *= 0.0 if True else 1
        if nm == 'AvatarHead':
            # only thicken the neck part of the head mesh, fading out below the jaw
            neck = np.array([1.0 if names[n]=='Neck' else (0.6 if names[n] in ('Spine2','LeftShoulder','RightShoulder') else 0.0) for n in joints])
            push = (neck[J.astype(int)]*Wt).sum(1) * 0.006 * K
        P2 = P + N*push[:,None]
        # wider shoulders / upper back: scale x for upper-torso + arm vertices (arms shift out with them)
        up = np.array([1.0 if any(names[n].startswith(k) for k in ('Spine2','LeftShoulder','RightShoulder','LeftArm','RightArm','LeftForeArm','RightForeArm','LeftHand','RightHand')) else 0.0 for n in joints])
        wu = (up[J.astype(int)]*Wt).sum(1)
        if nm != 'AvatarHead': P2[:,0] *= 1 + 0.045*K*wu
        B[po:po+len(P2)*12] = P2.astype('<f4').tobytes()
        pa['min'] = P2.min(0).tolist(); pa['max'] = P2.max(0).tolist()
        print(nm, 'verts', len(P), 'max push cm', round(push.max()*100,2))
# shift arm bones outward to follow the wider shoulders (inverse bind matrices + node translation)
js = json.dumps(j,separators=(',',':')).encode()
while len(js)%4: js += b' '
out = struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(B)) + struct.pack('<I4s',len(js),b'JSON') + js + struct.pack('<I4s',len(B),b'BIN\x00') + bytes(B)
open(dst,'wb').write(out); print('wrote',len(out))
