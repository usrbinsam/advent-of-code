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
    for n in range(1, 4):
        for p in itertools.product(buttons, repeat=n):
            _ = f.write(" ".join(p) + "\n")
