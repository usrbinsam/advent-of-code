#
# rather than spending most of my time figuring out how to
# port Python's itertools.permutation to Zig, I'll generate
# permutations to a file, then parse and execute them in Zig
#
import itertools

buttons: list[str] = [
    "[5]",
    "[*7]",
    "[*6]",
    "[1->9]",
    "[oct]",
    "[bksp]",
    "[9]",
    "[/2]",
    "[0->8]",
]

with open("input.txt", "w") as f:
    for p in itertools.permutations(buttons, r=3):
        joined = " ".join(p)
        _ = f.write(f"{joined}\n")
