"""Offline stable-key component partition audit; no proximity welding."""
from petal_chart_component_audit import audit_chart_components

def audit_component_identity(faces, face_charts, vertex_keys, expected):
    """expected: {chart: {component_id: [stable vertex keys]}}.
    All IDs/keys are nonempty strings; encode full native keys losslessly.
    The independent design partition must describe this exact LOD.
    """
    def valid_id(x):
        return type(x) is str and bool(x)
    if not vertex_keys or not all(map(valid_id, vertex_keys)):
        raise ValueError("invalid captured keys")
    if len(set(vertex_keys)) != len(vertex_keys):
        raise ValueError("duplicate captured key")
    if not isinstance(expected, dict) or not expected:
        raise ValueError("missing independent partition")
    owner = {}
    counts = {}
    for chart, components in expected.items():
        if not valid_id(chart) or not isinstance(components, dict) or not components:
            raise ValueError("invalid chart partition")
        counts[chart] = len(components)
        for component, keys in components.items():
            if not valid_id(component) or not isinstance(keys, (list, tuple)) or not keys:
                raise ValueError("invalid component partition")
            for key in keys:
                if not valid_id(key) or key in owner:
                    raise ValueError("invalid or multiply assigned design key")
                owner[key] = (chart, component)
    if set(vertex_keys) != set(owner):
        raise ValueError("design/capture key coverage mismatch")
    # Prior audit verifies full indexed coverage, split charts and edge connectivity.
    receipt = audit_chart_components(faces, face_charts, len(vertex_keys), counts)
    sizes = {chart: {component: 0 for component in components}
             for chart, components in expected.items()}
    for face, chart in zip(faces, face_charts):
        labels = {owner[vertex_keys[v]] for v in face}
        if len(labels) != 1:
            raise ValueError("face crosses independent component partition")
        assigned_chart, component = next(iter(labels))
        if assigned_chart != chart:
            raise ValueError("captured chart disagrees with design key")
        sizes[chart][component] += 1
    # Every design key is referenced, every face has one owner, and there are
    # exactly as many edge-components as nonempty design groups per chart.
    # Therefore each group must correspond to exactly one edge-component.
    return dict(receipt, status="indexed_component_vertex_membership_only",
                face_counts_by_component=sizes)

if __name__ == "__main__":
    faces = [(0,1,2),(3,4,5)]
    keys = list("abcdef")
    design = {"p":{"base":["a","b","c"],"tip":["d","e","f"]}}
    def check(f=faces,c=("p","p"),k=keys,e=design):
        return audit_component_identity(f,c,k,e)
    def reject(**kw):
        try:
            check(**kw)
        except ValueError:
            return
        raise AssertionError("invalid partition accepted")
    assert check()["face_counts_by_component"] == {"p":{"base":1,"tip":1}}
    assert check(f=faces[::-1]) == check()
    assert check(f=[(5,4,3),(2,1,0)],k=keys[::-1]) == check()
    assert check(c=("p","q"),e={"p":{"base":list("abc")},"q":{"tip":list("def")}})["face_counts_by_component"] == {"p":{"base":1},"q":{"tip":1}}
    # Same chart counts and face-count multiset, wrong vertex membership.
    wrong = [(0,1,3),(2,4,5)]
    assert audit_chart_components(wrong,["p","p"],6,{"p":2}) == audit_chart_components(faces,["p","p"],6,{"p":2})
    reject(f=wrong)
    reject(k=list("abcc ef".replace(" ","")))
    reject(k=list("abcdeg"))
    reject(e={"p":{"base":list("abc"),"tip":list("cdef")}})
    reject(e={"p":{"base":list("abc"),"tip":list("de")}})
    reject(e={"p":{"base":list("abc"),"tip":[]}})
    reject(c=("q","p"),e={"p":{"base":list("abc")},"q":{"tip":list("def")}})
    reject(f=[(0,1,2),(0,2,3)],k=list("abcd"),e={"p":{"base":list("ab"),"tip":list("cd")}})
    reject(e={"p":{"base":list("abcdef")}})
    print("5 positive assertions; 9 expected rejections")
