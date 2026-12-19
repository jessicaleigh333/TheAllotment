"""Offline exact stable-key triangle lineage gate (one snapshot/LOD)."""
def audit_face_lineage(faces, charts, keys, expected):
    """expected = sequence of (chart, key0, key1, key2), oriented.
    Full stable keys must distinguish intentionally split vertices.
    """
    def valid(x):
        return type(x) is str and bool(x)
    def rows(x):
        return isinstance(x, (tuple, list))
    if not all(rows(x) for x in (faces, charts, keys, expected)):
        raise ValueError("expected finite sequences")
    if not keys or not all(map(valid, keys)) or len(set(keys)) != len(keys):
        raise ValueError("invalid or duplicate stable keys")
    if not faces or len(faces) != len(charts) or not expected:
        raise ValueError("empty or misaligned face records")
    def canonical(records):
        oriented, unoriented, used = set(), set(), set()
        for row in records:
            if not rows(row) or len(row) != 4 or not all(map(valid, row)):
                raise ValueError("invalid face record")
            chart, *k = row
            if len(set(k)) != 3:
                raise ValueError("repeated vertex in triangle")
            u = tuple(sorted(k))
            if u in unoriented:
                raise ValueError("duplicate triangle, possibly reversed")
            unoriented.add(u)
            used.update(k)
            # Cyclic permutations preserve winding; reversal does not.
            t = tuple(k)
            oriented.add((chart,) + min(t, t[1:]+t[:1], t[2:]+t[:2]))
        if used != set(keys):
            raise ValueError("face/key coverage mismatch")
        return oriented
    actual = []
    for face, chart in zip(faces, charts):
        if not rows(face) or len(face) != 3 or any(
            type(i) is not int or not 0 <= i < len(keys) for i in face
        ):
            raise ValueError("invalid triangle indices")
        actual.append((chart, *(keys[i] for i in face)))
    want, got = canonical(expected), canonical(actual)
    missing, unexpected = sorted(want-got), sorted(got-want)
    return {"status": "exact_oriented_face_lineage_only",
            "match": not missing and not unexpected,
            "missing": missing, "unexpected": unexpected}

if __name__ == "__main__":
    k = list("abcd")
    f = [(0,1,2),(0,2,3)]
    e = [("p","a","b","c"),("p","a","c","d")]
    def check(f=f,c=("p","p"),k=k,e=e):
        return audit_face_lineage(f,c,k,e)
    assert check()["match"]
    assert check(f=[(2,3,0),(1,2,0)])["match"]
    assert check(f=[(3,2,1),(3,1,0)],k=k[::-1])["match"]
    # Same vertices, one connected chart and two faces; different diagonal.
    flip = check(f=[(0,1,3),(1,2,3)])
    assert not flip["match"] and len(flip["missing"]) == len(flip["unexpected"]) == 2
    reverse = check(f=[(0,2,1),(0,3,2)])
    assert not reverse["match"] and len(reverse["missing"]) == 2
    assert not check(c=("q","p"))["match"]
    def reject(**kw):
        try:
            check(**kw)
        except ValueError:
            return
        raise AssertionError("invalid lineage accepted")
    reject(f=[(0,1,2),(2,1,0)])
    reject(e=e+[("q","c","b","a")])
    reject(k=list("abcc"))
    reject(f=[(0,1,True),(0,2,3)])
    reject(f=[(0,1,-1),(0,2,3)])
    reject(f=[(0,0,2),(0,2,3)])
    reject(e=[("p","a","b","c"),("p","a","c","x")])
    reject(c=("p",))
    reject(e=[])
    print("6 comparison assertions; 9 expected input rejections")
