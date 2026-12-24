import json,struct,numpy as np
def load(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); bin=b[28+n:]
    def acc(i):
        a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]
        T={5126:('<f4',4),5123:('<u2',2),5125:('<u4',4),5121:('u1',1),5122:('<i2',2),5120:('i1',1)}[a['componentType']]
        c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); s=v.get('byteStride',T[1]*c)
        r=np.zeros((a['count'],c))
        if s==T[1]*c: r=np.frombuffer(bin,T[0],a['count']*c,o).reshape(-1,c)
        else:
            r=np.array([np.frombuffer(bin,T[0],c,o+k*s) for k in range(a['count'])])
        return r
    out=[]
    for q in g['nodes']:
        if 'mesh' in q:
            for p in g['meshes'][q['mesh']]['primitives']:
                v=acc(p['attributes']['POSITION']).astype(float); 
                if 'scale' in q: v=v*np.array(q['scale'])
                if 'rotation' in q:
                    x,y,z,w=q['rotation']; R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]); v=v@R.T
                v=v+np.array(q.get('translation',[0,0,0]))
                ix=acc(p['indices']).ravel() if 'indices' in p else np.arange(len(v))
                m=g['materials'][p['material']] if 'material' in p else {}
                out.append((q.get('name'),m.get('name'),v,ix.reshape(-1,3),m, list(p['attributes'])))
    return out
