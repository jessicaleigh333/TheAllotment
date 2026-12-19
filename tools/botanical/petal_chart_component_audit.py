"""Offline per-chart indexed face-component gate. No spatial welding."""
from collections import defaultdict

def audit_chart_components(faces, face_charts, vertex_count, expected):
    """expected: independent {stable_chart_id: positive component count}."""
    if type(vertex_count) is not int or vertex_count <= 0:
        raise ValueError("invalid vertex count")
    if not isinstance(expected, dict) or not expected or any(
        type(k) is not str or not k or type(v) is not int or v <= 0
        for k,v in expected.items()
    ):
        raise ValueError("invalid independent chart manifest")
    if len(faces) != len(face_charts) or not faces:
        raise ValueError("missing face/chart coverage")
    graph = [set() for _ in faces]
    edge_owner = {}
    vertex_chart = {}
    by_chart = defaultdict(set)
    seen = set()
    for i,(face,chart) in enumerate(zip(faces,face_charts)):
        if type(chart) is not str or chart not in expected:
            raise ValueError("unexpected chart")
        if len(face) != 3 or any(
            type(v) is not int or not 0 <= v < vertex_count for v in face
        ):
            raise ValueError("invalid face")
        a,b,c = face
        key = tuple(sorted(face))
        if len(set(face)) != 3 or key in seen:
            raise ValueError("degenerate or duplicate face")
        seen.add(key)
        by_chart[chart].add(i)
        for v in face:
            if vertex_chart.setdefault(v,chart) != chart:
                raise ValueError("shared vertex across declared split charts")
        for x,y in ((a,b),(b,c),(c,a)):
            edge = tuple(sorted((x,y)))
            owners = edge_owner.setdefault(edge,[])
            if len(owners) >= 2:
                raise ValueError("nonmanifold edge")
            for j in owners:
                graph[i].add(j)
                graph[j].add(i)
            owners.append(i)
    if len(vertex_chart) != vertex_count or set(by_chart) != set(expected):
        raise ValueError("unreferenced vertex or missing chart")
    receipt = {}
    for chart in sorted(expected):
        remaining = set(by_chart[chart])
        components = []
        while remaining:
            seed = remaining.pop()
            stack = [seed]
            size = 0
            while stack:
                i = stack.pop()
                size += 1
                for j in graph[i]:
                    if j in remaining:
                        remaining.remove(j)
                        stack.append(j)
            components.append(size)
        if len(components) != expected[chart]:
            raise ValueError(f"{chart}: expected {expected[chart]} components, "
                             f"found {len(components)}")
        receipt[chart] = sorted(components)
    return {"status":"indexed_chart_component_counts_only",
            "face_counts_per_component":receipt}

if __name__ == "__main__":
    def reject(f,c,n,e):
        try:
            audit_chart_components(f,c,n,e)
        except ValueError:
            return
        raise AssertionError("invalid chart accepted")
    joined = [(0,1,2),(2,1,3)]
    split = [(0,1,2),(3,4,5)]
    assert audit_chart_components(joined,["p","p"],4,{"p":1})["face_counts_per_component"] == {"p":[2]}
    assert audit_chart_components(split,["p","q"],6,{"p":1,"q":1})["face_counts_per_component"] == {"p":[1],"q":[1]}
    assert audit_chart_components(split,["p","p"],6,{"p":2})["face_counts_per_component"] == {"p":[1,1]}
    reject(split,["p","p"],6,{"p":1})
    reject(joined,["p","q"],4,{"p":1,"q":1})
    reject(joined,["p"],4,{"p":1})
    reject(joined,["p","p"],4,{"p":1,"q":1})
    reject(joined,["p","q"],4,{"p":1})
    reject(joined,["p","p"],5,{"p":1})
    reject([(0,1,2),(2,1,0)],["p","p"],3,{"p":1})
    reject([(0,1,2),(1,0,3),(0,1,4)],["p"]*3,5,{"p":1})
    reject(joined,["p","p"],4,{"p":True})
    reject([(0,1,4)],["p"],4,{"p":1})
    # Vertex-only contact is not face connectivity.
    reject([(0,1,2),(0,3,4)],["p","p"],5,{"p":1})
    print("3 positive assertions and 11 expected rejections")
