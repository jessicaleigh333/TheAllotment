"""Indexed triangle vertex-link audit (offline, no welding)."""
from collections import defaultdict

def audit_vertex_links(faces, vertex_count):
    if type(vertex_count) is not int or vertex_count <= 0:
        raise ValueError("invalid vertex count")
    links = defaultdict(lambda: defaultdict(set))
    seen = set()
    for face in faces:
        a,b,c = face
        if any(type(i) is not int or not 0 <= i < vertex_count for i in face):
            raise ValueError("invalid vertex index")
        key = tuple(sorted(face))
        if len(set(face)) != 3 or key in seen:
            raise ValueError("degenerate or duplicate face")
        seen.add(key)
        for v,x,y in ((a,b,c),(b,c,a),(c,a,b)):
            links[v][x].add(y)
            links[v][y].add(x)
    if len(links) != vertex_count:
        raise ValueError("unreferenced vertex")
    boundary = 0
    for v, graph in links.items():
        degrees = [len(n) for n in graph.values()]
        ends = degrees.count(1)
        if any(d not in (1,2) for d in degrees) or ends not in (0,2):
            raise ValueError(f"vertex {v}: link is not a path or cycle")
        reached = set()
        stack = [next(iter(graph))]
        while stack:
            u = stack.pop()
            if u not in reached:
                reached.add(u)
                stack.extend(graph[u] - reached)
        if len(reached) != len(graph):
            raise ValueError(f"vertex {v}: disconnected incident fans")
        boundary += ends == 2
    return dict(vertices=vertex_count, boundary_vertices=boundary,
                interior_vertices=vertex_count-boundary)

def audit_lod_vertex_links(left, right, pose, level, revision, position_tol, uv_tol):
    from petal_lod_topology_audit import audit_topology
    from petal_lod_join_audit import _read
    receipt = audit_topology(left,right,pose,level,revision,position_tol,uv_tol)
    lk, _, _, _, lf, _ = _read(left,pose,(level-1,level),revision)
    rk, _, _, _, rf, _ = _read(right,pose,(level,level+1),revision)
    return dict(receipt, status="join_geometry_uv_edge_and_vertex_link_topology_only",
                coarse_vertex_links=audit_vertex_links(lf,len(lk)),
                fine_vertex_links=audit_vertex_links(rf,len(rk)))

if __name__ == "__main__":
    def reject(faces,n):
        try:
            audit_vertex_links(faces,n)
        except ValueError:
            return
        raise AssertionError("invalid link accepted")
    assert audit_vertex_links([(0,1,2),(2,1,3)],4)["boundary_vertices"] == 4
    assert audit_vertex_links([(0,1,2),(0,2,3),(0,3,1)],4)["interior_vertices"] == 1
    # Two closed fans touching only at vertex zero: edge incidence and
    # winding are legal, but the vertex link contains two cycles.
    tetra = [(0,2,1),(0,1,3),(1,2,3),(2,0,3)]
    double = tetra + [(0,5,4),(0,4,6),(4,5,6),(5,0,6)]
    assert audit_vertex_links(tetra,4)["interior_vertices"] == 4
    reject(double,7)
    reject([(0,1,2),(0,3,4)],5)
    reject([(0,1,2),(0,1,3),(0,1,4)],5)
    reject([(0,1,2),(2,1,0)],3)
    reject([(0,1,2)],4)
    assert audit_vertex_links([(0,1,2),(3,4,5)],6)["boundary_vertices"] == 6
    print("4 positive assertions and 5 expected rejections")
