import numpy as np
v=[];uv=[];groups={}
for l in open('/tmp/base.obj'):
 a=l.split()
 if not a:continue
 if a[0]=='v':v.append(list(map(float,a[1:])))
 if a[0]=='vt':uv.append(list(map(float,a[1:])))
 if a[0]=='g':g=groups.setdefault(a[1],[])
 if a[0]=='f':g.append([tuple(int(i)-1 for i in t.split('/')[:2]) for t in a[1:]])
v=np.array(v)
for f,w in [('caucasian-male-young',.84),('african-male-young',.16),('universal-male-young-maxmuscle-averageweight',.28)]:
 a=np.loadtxt('/tmp/'+f+'.target');v[a[:,0].astype(int)]+=w*a[:,1:]
n=max(i for face in groups['body'] for i,t in face)+1
v[:,1]-=v[:n,1].min()
v*=1.805/v[:n,1].max()
if __name__=='__main__':
 print(n,v[:n].min(0),v[:n].max(0))
 for k,faces in groups.items():
  if k.startswith('joint-') and k[6:] in ['l-eye','head','neck','l-shoulder','l-hand','l-elbow','l-hand-2','l-finger-3-4','l-finger-1-4','l-knee','l-ankle','l-upper-leg']:print(k,v[[i for face in faces for i,t in face]].mean(0))
 for y in np.arange(1.53,1.805,.015):
  sl=v[:n][(abs(v[:n,1]-y)<.0075)&(abs(v[:n,0])<.15)]
  if len(sl):print(round(y,3),sl.min(0).round(3),sl.max(0).round(3))
