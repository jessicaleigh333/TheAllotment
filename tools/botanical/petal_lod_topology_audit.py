"""Canonical petal subdivision connectivity audit; run after audit_join."""
from petal_lod_join_audit import _read, audit_join

def audit_topology(left, right, pose, level, revision, position_tol, uv_tol):
    receipt = audit_join(left, right, pose, level, revision, position_tol, uv_tol)
    lk, _, _, _, lf, _ = _read(left, pose, (level-1, level), revision)
    rk, _, _, _, rf, _ = _read(right, pose, (level, level+1), revision)
    def edge(a,b):
        return tuple(sorted((a,b)))
    def incidence(faces):
        seen, uses = set(), {}
        for a,b,c in faces:
            face = tuple(sorted((a,b,c)))
            if face in seen:
                raise ValueError("duplicate face")
            seen.add(face)
            for x,y in ((a,b),(b,c),(c,a)):
                e = edge(x,y)
                direction = x < y
                if e in uses:
                    n, first = uses[e]
                    if n != 1 or direction == first:
                        raise ValueError("nonmanifold or inconsistent edge winding")
                    uses[e] = (2, first)
                else:
                    uses[e] = (1, direction)
        return uses
    coarse_edges = incidence(lf)
    fine_edges = incidence(rf)
    forward, reverse = {}, {}
    def bind(token, index):
        if forward.setdefault(token,index) != index:
            raise ValueError("split midpoint or inherited vertex")
        if reverse.setdefault(index,token) != token:
            raise ValueError("merged distinct vertices or edges")
    for i,(a,b,c) in enumerate(lf):
        va,vb,vc = ("v",a),("v",b),("v",c)
        ab,bc,ca = ("e",*edge(a,b)),("e",*edge(b,c)),("e",*edge(c,a))
        pattern = ((va,ab,ca),(ab,vb,bc),(ca,bc,vc),(ab,bc,ca))
        for tokens,face in zip(pattern,rf[4*i:4*i+4]):
            for token,index in zip(tokens,face):
                bind(token,index)
    if len(forward) != len(lk)+len(coarse_edges) or len(reverse) != len(rk):
        raise ValueError("subdivision vertex coverage")
    expected_boundary = set()
    for (a,b),(n,_) in coarse_edges.items():
        if n == 1:
            m = forward[("e",a,b)]
            expected_boundary.update((edge(forward[("v",a)],m),
                                      edge(m,forward[("v",b)])))
    actual_boundary = {e for e,(n,_) in fine_edges.items() if n == 1}
    if actual_boundary != expected_boundary:
        raise ValueError("subdivision boundary changed")
    return dict(receipt, status="join_geometry_uv_edge_topology_only",
                coarse_edges=len(coarse_edges), midpoint_vertices=len(coarse_edges),
                fine_edges=len(fine_edges), fine_boundary_edges=len(actual_boundary))

if __name__ == "__main__":
    import json, struct
    from copy import deepcopy
    from fractions import Fraction
    from petal_lod_join_audit import CONTRACT
    p = [(0,0,0),(0,2,0),(2,0,0),(2,2,0),
         (0,1,0),(1,1,0),(1,0,0),(1,2,0),(2,1,0)]
    def capture(pair,n,ix):
        def pack(rows):
            return [[struct.pack("<f",v).hex() for v in row] for row in rows[:n]]
        return dict(pose_id="half",lod_pair=pair,contract=CONTRACT,
                    exporter_revision="v1",precision="binary32",
                    vertex_keys=[["p0","upper",str(i)] for i in range(n)],
                    start=pack(p),finish=pack(p),uv=pack([(x/2,y/2) for x,y,z in p]),
                    indices=ix)
    l=capture([0,1],4,[0,1,2,2,1,3])
    r=capture([1,2],9,[0,4,6,4,1,5,6,5,2,4,5,6,
                        2,5,8,5,1,7,8,7,3,5,7,8])
    def dump(g): return json.dumps(g,allow_nan=False).encode()
    args=("half",1,"v1",Fraction(0),Fraction(0))
    assert audit_topology(dump(l),dump(r),*args)["fine_boundary_edges"] == 8
    assert audit_topology(dump(l),dump(r),*args)["midpoint_vertices"] == 5
    bad=deepcopy(r)
    bad["vertex_keys"].append(["p0","upper","split5"])
    for field in ("start","finish","uv"):
        bad[field].append(bad[field][5][:])
    bad["indices"][12:]=[9 if i==5 else i for i in bad["indices"][12:]]
    # Identical coordinates and inherited identities: old audit cannot detect split.
    assert audit_join(dump(l),dump(bad),*args)["status"] == "join_geometry_uv_only"
    try: audit_topology(dump(l),dump(bad),*args)
    except ValueError: pass
    else: raise AssertionError("split midpoint accepted")
    print("3 positive assertions and 1 expected rejection")
