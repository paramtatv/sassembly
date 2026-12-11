"""Six sorts, same algorithms, LCG and checksum as क्रमणम्.t1. usage: sorts.py ALG N"""
import sys
M = (1 << 64) - 1
def fill(n):
    a, x = [0] * n, 12345
    for i in range(n):
        x = (x * 1103515245 + 12345) & 2147483647
        a[i] = x
    return a
def check(a):
    ok, s = 1, 0
    for i in range(len(a)):
        s = (s + a[i] * (i + 1)) & M
        if i > 0 and a[i - 1] > a[i]: ok = 0
    print(ok, s)
def bubble(a):
    ch, lim = True, len(a)
    while ch:
        ch = False
        for k in range(1, lim):
            if a[k - 1] > a[k]:
                a[k - 1], a[k] = a[k], a[k - 1]; ch = True
        lim -= 1
def selection(a):
    n = len(a)
    for i in range(n):
        m = i
        for j in range(i + 1, n):
            if a[j] < a[m]: m = j
        a[i], a[m] = a[m], a[i]
def insertion(a):
    for i in range(1, len(a)):
        key, j = a[i], i
        while j > 0 and a[j - 1] > key:
            a[j] = a[j - 1]; j -= 1
        a[j] = key
def merge(a):
    n = len(a); t = [0] * n; w = 1
    while w < n:
        lo = 0
        while lo < n:
            mid = min(lo + w, n); hi = min(mid + w, n); i, j = lo, mid
            for k in range(lo, hi):
                if i < mid and (j >= hi or not (a[j] < a[i])):
                    t[k] = a[i]; i += 1
                else:
                    t[k] = a[j]; j += 1
            lo = hi
        a[:] = t; w *= 2
def quick(a, lo, hi):
    if hi - lo < 2: return
    mid = lo + (hi - lo) // 2; last = hi - 1
    a[mid], a[last] = a[last], a[mid]; piv = a[last]; st = lo
    for k in range(lo, last):
        if a[k] < piv:
            a[k], a[st] = a[st], a[k]; st += 1
    a[st], a[last] = a[last], a[st]
    quick(a, lo, st); quick(a, st + 1, hi)
def sift(a, root, end):
    while True:
        c = 2 * root + 1
        if c >= end: return
        b = root
        if a[b] < a[c]: b = c
        if c + 1 < end and a[b] < a[c + 1]: b = c + 1
        if b == root: return
        a[root], a[b] = a[b], a[root]; root = b
def heap(a):
    n = len(a); s = n // 2
    while s > 0:
        s -= 1; sift(a, s, n)
    e = n
    while e > 1:
        e -= 1; a[0], a[e] = a[e], a[0]; sift(a, 0, e)
sys.setrecursionlimit(100000)
alg, n = int(sys.argv[1]), int(sys.argv[2])
a = fill(n)
[None, bubble, selection, insertion, merge, lambda a: quick(a, 0, len(a)), heap][alg](a) if alg else None
check(a)
