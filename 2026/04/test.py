cases = (
    ("??bg?v??", "bvbg"),
    ("??b?????", "b"),
    ("o??v???y", "ovyvo"),
)


def grow(curr: list[str], new_size: int) -> list[str]:
    n = ["?"] * new_size
    assert len(n) > len(curr)

    for i, c in enumerate(curr):
        n[i] = c

    return n


def empty(v: list[str]) -> bool:
    for c in v:
        if c != "?":
            return False

    return True


def solve(barcode: str) -> str:
    unique = {c for c in barcode}
    unique.remove("?")
    unique = tuple(unique)

    min_len = len(unique)
    max_len = (len(barcode) // 2) + 1

    idx = min_len

    out = ["?"] * min_len

    while "?" in out:
        assert idx <= max_len  # <= ?

        lhs = barcode[0:idx]
        rhs = barcode[idx:]

        print(f"{lhs=} {rhs=}")

        for i in reversed(range(len(lhs))):
            lchr = lhs[i]
            try:
                rchr = rhs[i]
            except IndexError:
                rchr = None

            print(f"{out=} {lchr=} {rchr=} {idx=} {i=}")

            # shift cursor to the right until we find a useable character
            if lchr == "?" and empty(out):
                idx += 1
                out = grow(out, idx)
                print(f"empty at cursor, inc solution size = {idx}")
                break

            if rchr and rchr != "?" and lchr != "?":
                idx += 1
                out = grow(out, idx)
                print(f"left & right both non-blank, inc solution size = {idx}")
                break

            """
            left is longer than right, then the cursor
            is at a repeated character.

            this must be max size of the solution.

                o ? ? v ?  |  ? ? y
            (4)         ^           ^ 
            """
            if rchr is None and lchr == "?":
                c = lhs[0]
                print(f"WRAP: {max_len=} {i=} {c=}")

                out[i] = c

            # pick any from the set (maybe last used?)
            if rchr and rchr == "?" and lchr == "?":
                print(f"pick any {i=} {idx=}")
                out[i] = unique[0]

            print(f"copying rhs[:{i + 1}] -> lhs")
            for j, lch in reversed(list(enumerate(lhs[: i + 1]))):
                rch = rhs[j]
                print(f"j={j} lhs[{j}]={lch}  rhs[{j}]={rch}    {out=}")

                if out[j] == "?" and lch == "?":
                    if rch != "?":
                        print(f"out[{j}] = {rch}")
                        out[j] = lch
                    elif lch == "?" and rch == "?":
                        print("pick any")
                        out[j] = unique[0]
                        print(f"out[{j}] = {unique[0]}")
            return

    return "".join(out)


ttl = 0
answers = {}
for barcode, _ in cases:
    ans = solve(barcode)
    answers[barcode] = ans

for k, v in answers.items():
    print(f"{k} = {v} ({len(v)})")
    ttl += len(v)

print(f"{ttl=}")


# solve(cases[2][0])
