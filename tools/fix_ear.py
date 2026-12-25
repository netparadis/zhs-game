# Repairs the damaged right ear of the avatar by mirroring the clean left side
# (geometry via symmetric UVs + texture), then writes a new GLB.
import sys, json, struct, io, numpy as np
from PIL import Image, ImageFilter
src, dst = sys.argv[1], sys.argv[2]
raw = open(src,'rb').read()
clen = struct.unpack_from('<I', raw, 12)[0]
j = json.loads(raw[20:20+clen])
bo = 20+clen+8
blen = struct.unpack_from('<I', raw, 20+clen)[0]
B = bytearray(raw[bo:bo+blen])
def acc(i, comps):
    a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
    off = bv.get('byteOffset',0)+a.get('byteOffset',0)
    assert a['componentType']==5126 and bv.get('byteStride',4*comps)==4*comps
    return off, a['count']
CX, CY, RX, RY = 0.215, 0.50, 0.125, 0.27
def weight(u, v):
    e = ((u-CX)/RX)**2 + ((v-CY)/RY)**2
    return np.clip((1-e)/0.4, 0, 1)
for name in ['AvatarHead']:
    p = [m for m in j['meshes'] if m['name']==name][0]['primitives'][0]
    po, n = acc(p['attributes']['POSITION'],3); no,_ = acc(p['attributes']['NORMAL'],3); uo,_ = acc(p['attributes']['TEXCOORD_0'],2)
    P = np.frombuffer(B,'<f4',n*3,po).reshape(n,3).copy()
    N = np.frombuffer(B,'<f4',n*3,no).reshape(n,3).copy()
    UV = np.frombuffer(B,'<f4',n*2,uo).reshape(n,2).copy()
    w = weight(UV[:,0], UV[:,1])
    idx = np.where(w>0)[0]
    tgt = UV[idx].copy(); tgt[:,0] = 1-tgt[:,0]
    d = ((tgt[:,None,:]-UV[None,:,:])**2).sum(-1)
    k = d.argmin(1); err = np.sqrt(d.min(1))
    print(name,'verts in region',len(idx),'uv match err median',np.median(err),'max',err.max())
    ok = err < 0.01
    idx, k, ww = idx[ok], k[ok], w[idx][ok][:,None]
    M = np.array([-1,1,1],dtype=np.float32)
    P[idx] = P[idx]*(1-ww) + P[k]*M*ww
    Nn = N[idx]*(1-ww) + N[k]*M*ww
    N[idx] = Nn/np.maximum(np.linalg.norm(Nn,axis=1,keepdims=True),1e-6)
    B[po:po+n*12] = P.astype('<f4').tobytes(); B[no:no+n*12] = N.astype('<f4').tobytes()
    a = j['accessors'][p['attributes']['POSITION']]; a['min']=P.min(0).tolist(); a['max']=P.max(0).tolist()
def fix_img(key, normal):
    for im in j['images']:
        if key in im['name']:
            bv = j['bufferViews'][im['bufferView']]; o = bv.get('byteOffset',0)
            I = Image.open(io.BytesIO(bytes(B[o:o+bv['byteLength']]))).convert('RGB')
            W,H = I.size
            A = np.asarray(I).astype(np.float32); F = A[:,::-1,:].copy()
            if normal: F[:,:,0] = 255-F[:,:,0]
            xs,ys = np.meshgrid((np.arange(W)+0.5)/W,(np.arange(H)+0.5)/H)
            m = np.clip((1-(((xs-CX)/RX)**2+((ys-CY)/RY)**2))/0.3,0,1)
            m = np.asarray(Image.fromarray((m*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(W/120))).astype(np.float32)[:,:,None]/255
            R = A*(1-m)+F*m
            if not normal:
                s_ = H/1024.0
                y0,y1,dy,xw = int(385*s_),int(455*s_),int(75*s_),int(70*s_)
                for xa,xb in ((0,xw),(W-xw,W)):
                    patch = R[y0-dy:y1-dy, xa:xb].copy()
                    hh,ww_ = patch.shape[:2]
                    fy = np.minimum(np.arange(hh),np.arange(hh)[::-1])/ (hh*0.25)
                    fx = (np.arange(ww_)[::-1] if xa==0 else np.arange(ww_))/(ww_*0.3)
                    f = np.clip(fy,0,1)[:,None]*np.clip(fx,0,1)[None,:]
                    R[y0:y1, xa:xb] = R[y0:y1, xa:xb]*(1-f[:,:,None]) + patch*f[:,:,None]
            out = Image.fromarray(np.clip(R,0,255).astype(np.uint8))
            buf = io.BytesIO(); out.save(buf,'JPEG',quality=93); data = buf.getvalue()
            while len(B)%4: B.append(0)
            j['bufferViews'].append({'buffer':0,'byteOffset':len(B),'byteLength':len(data)})
            im['bufferView'] = len(j['bufferViews'])-1
            B.extend(data)
            if len(sys.argv)>3 and not normal: out.save(sys.argv[3])
            print('patched',im['name'])
fix_img('AvatarHeadMale_Color', False)
fix_img('AvatarHeadMale_Normal', True)
while len(B)%4: B.append(0)
j['buffers'][0]['byteLength'] = len(B)
js = json.dumps(j,separators=(',',':')).encode()
while len(js)%4: js += b' '
out = struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(B)) + struct.pack('<I4s',len(js),b'JSON') + js + struct.pack('<I4s',len(B),b'BIN\x00') + bytes(B)
open(dst,'wb').write(out); print('wrote',len(out))
