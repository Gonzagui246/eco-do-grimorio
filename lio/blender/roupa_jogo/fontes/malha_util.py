import numpy as np
import ctypes as C_; from meshoptimizer import simplifier as _s
_f=_s.lib.meshopt_simplifyWithAttributes; _f.restype=C_.c_size_t; _f.argtypes=[C_.c_void_p,C_.c_void_p,C_.c_size_t,C_.c_void_p,C_.c_size_t,C_.c_size_t,C_.c_void_p,C_.c_size_t,C_.c_void_p,C_.c_size_t,C_.c_void_p,C_.c_size_t,C_.c_float,C_.c_uint,C_.c_void_p]
def simplifica(tri,p,at,pe,alvo):
    i=np.ascontiguousarray(tri.astype(np.uint32).ravel()); p=np.ascontiguousarray(p.astype('f')); at=np.ascontiguousarray(at.astype('f')); pe=np.asarray(pe,'f'); d=np.zeros(i.size,np.uint32); e=C_.c_float(0)
    c=_f(d.ctypes.data,i.ctypes.data,i.size,p.ctypes.data,len(p),12,at.ctypes.data,at.shape[1]*4,pe.ctypes.data,len(pe),None,int(alvo)*3,1.,0,C_.byref(e)); return d[:c].reshape(-1,3).astype(int),e.value
