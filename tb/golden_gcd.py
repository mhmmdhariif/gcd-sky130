import math, random

WIDTH = 16
N_TOTAL = 1024                 
MAX = (1 << WIDTH) - 1
random.seed(2026)              

directed = [
    (0, 0), (0, 5), (7, 0), (1, 1), (MAX, MAX), (MAX, 1), (1, MAX),
    (MAX, MAX - 1),            # dua bilangan berurutan -> gcd 1
    (1 << (WIDTH - 1), 1 << (WIDTH - 2)),   # pangkat 2 -> banyak SHIFT
    (48, 18), (18, 48), (12, 12), (17, 34), (270, 192),
    (0xFFF0, 0x0FF0), (2, 3), (1024, 3),
]

vectors = list(directed)
while len(vectors) < N_TOTAL:
    vectors.append((random.randint(0, MAX), random.randint(0, MAX)))

hex_digits = (WIDTH + 3) // 4
with open("vectors.hex", "w") as f:
    for a, b in vectors:
        g = math.gcd(a, b)
        f.write(f"{a:0{hex_digits}x}{b:0{hex_digits}x}{g:0{hex_digits}x}\n")
print(f"{len(vectors)} vektor ditulis ke vectors.hex")