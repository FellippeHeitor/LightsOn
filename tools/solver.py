# Reference GF(2) solver for Lights On (neighbour-only toggle rule).
#
#   python3 tools/solver.py            print the real minimum moves for each level grid
#   python3 tools/solver.py --cases N  print N random test boards with their minimum,
#                                      used by tools/check_solver.sh to check the BASIC solver
#   python3 tools/solver.py --self-test  check minsol against brute force on small grids

import random
import sys

LEVEL_GRIDS = [(1, 2), (2, 2), (4, 5), (5, 7), (7, 9), (7, 11), (10, 10), (9, 11), (11, 17), (20, 20)]


def system(W, H):
    """One bitmask row per cell: the presses that toggle that cell."""
    rows = []
    for j in range(H):
        for i in range(W):
            r = 0
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                a, b = i + di, j + dj
                if 0 <= a < W and 0 <= b < H:
                    r |= 1 << (b * W + a)
            rows.append(r)
    return W * H, rows


def minsol(W, H, target):
    """Fewest presses whose combined toggles equal `target` (bit c = cell c must flip)."""
    n, rows = system(W, H)
    A = [[rows[c], (target >> c) & 1] for c in range(n)]
    r = 0
    piv = []
    for col in range(n):
        p = next((k for k in range(r, n) if A[k][0] >> col & 1), None)
        if p is None:
            continue
        A[r], A[p] = A[p], A[r]
        for k in range(n):
            if k != r and A[k][0] >> col & 1:
                A[k][0] ^= A[r][0]
                A[k][1] ^= A[r][1]
        piv.append(col)
        r += 1
    if any(A[k][1] for k in range(r, n)):
        return None
    # Particular solution (free variables = 0) plus one null-space vector per free variable.
    # Walk all combinations in Gray-code order so each step is a single XOR.
    free = [c for c in range(n) if c not in piv]
    x = 0
    for k, col in enumerate(piv):
        if A[k][1]:
            x |= 1 << col
    null = []
    for f in free:
        v = 1 << f
        for k, col in enumerate(piv):
            if A[k][0] >> f & 1:
                v |= 1 << col
        null.append(v)
    best = popcount(x)
    for g in range(1, 1 << len(free)):
        x ^= null[(g & -g).bit_length() - 1]
        best = min(best, popcount(x))
    return best


def brute_force(W, H, target):
    """Try every press set. Only for tiny grids; used to sanity-check minsol."""
    n = W * H
    best = None
    for x in range(1 << n):
        s = 0
        for c in range(n):
            if x >> c & 1:
                s = press(W, H, s, c % W, c // W)
        if s == target and (best is None or popcount(x) < best):
            best = popcount(x)
    return best


def popcount(x):
    return bin(x).count("1")


def press(W, H, s, i, j):
    for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        a, b = i + di, j + dj
        if 0 <= a < W and 0 <= b < H:
            s ^= 1 << (b * W + a)
    return s


def scramble(W, H, presses):
    s = 0
    for _ in range(presses):
        s = press(W, H, s, random.randrange(W), random.randrange(H))
    return s


def print_table():
    for W, H in LEVEL_GRIDS:
        full = (1 << (W * H)) - 1
        res = [minsol(W, H, full ^ scramble(W, H, max(1, W * H // 2))) for _ in range(5 if W * H < 300 else 2)]
        print(f"{W}x{H}: min moves for 5 random starts {res}")


def print_cases(count):
    # Line format: W,H,bits,min   (min = -1 if unsolvable; bits = IsOn per cell, row by row, top row first)
    random.seed(1)
    grids = LEVEL_GRIDS + [(3, 3), (5, 5), (6, 8), (13, 13), (16, 16), (19, 19)]
    for t in range(count):
        W, H = grids[t % len(grids)]
        s = scramble(W, H, random.randint(1, W * H))
        full = (1 << (W * H)) - 1
        bits = "".join("1" if s >> c & 1 else "0" for c in range(W * H))
        m = minsol(W, H, full ^ s)
        print(W, H, bits, -1 if m is None else m, sep=",")  # -1 = all-on can't be reached


def self_test():
    random.seed(2)
    for W, H in [(1, 2), (2, 2), (3, 3), (2, 5), (4, 4)]:
        full = (1 << (W * H)) - 1
        for _ in range(5):
            target = full ^ scramble(W, H, random.randint(0, W * H))
            assert minsol(W, H, target) == brute_force(W, H, target), (W, H, target)
    print("minsol matches brute force on small grids")


if __name__ == "__main__":
    if len(sys.argv) == 2 and sys.argv[1] == "--self-test":
        self_test()
    elif len(sys.argv) == 3 and sys.argv[1] == "--cases":
        print_cases(int(sys.argv[2]))
    else:
        print_table()
