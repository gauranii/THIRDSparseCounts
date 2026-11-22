# -----------------------------------------------------------------------------
# File:    python/riskdiff/rng.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Figures 1 to 3, Tables 7 to 15.
# Purpose: The random numbers of R (default kinds): set.seed() with its
#          initial scrambling, the Mersenne-Twister, unif_rand(), runif()
#          and rbinom() (inversion when n p < 30, else the BTPE algorithm of
#          Kachitvichyanukul and Schmeiser), so that a seed gives the same
#          simulated counts as in R. One stream per process, as in R.
# Inputs:  None.
# Outputs: None.
# Usage:   from riskdiff import rng
#          rng.set_seed(8791); rng.runif(3, 0.001, 0.05); rng.rbinom(3, [20, 40, 80], 0.01)
# Source:  R 4.6.1: src/main/RNG.c, src/nmath/runif.c, src/nmath/rbinom.c,
#          src/main/arithmetic.c (R_pow_di).
# -----------------------------------------------------------------------------
import platform

import numpy as np
from llvmlite import ir
from numba import njit
from numba.core import types
from numba.extending import intrinsic


@intrinsic
def muladd(typingctx, a, b, c):
    """a * b + c with a single rounding (fused multiply-add)."""
    sig = types.float64(types.float64, types.float64, types.float64)

    def codegen(context, builder, signature, args):
        double = ir.DoubleType()
        fnty = ir.FunctionType(double, [double, double, double])
        fn = builder.module.declare_intrinsic("llvm.fma", [double], fnty)
        return builder.call(fn, args)

    return sig, codegen


N = 624  # words of the Mersenne-Twister state
M = 397

# The stream: N state words, then the position of the next word.
_state = np.zeros(N + 1, dtype=np.uint32)
_state[N] = N + 1

# R's C code is compiled with one rounding for a product followed by a sum
# on arm64 (fused multiply-add); runif(n, a, b) follows it.
FUSED = platform.machine().lower() in ("arm64", "aarch64")


@njit(cache=True)
def _seed(state, seed):
    """Fill the state from a seed as `set.seed()` does.

    Parameters: state (uint32 array of length N + 1), seed (integer).
    Returns: None; `state` is overwritten.
    """
    s = np.uint32(seed)
    for _ in range(50):  # initial scrambling
        s = np.uint32(69069) * s + np.uint32(1)
    for j in range(N + 1):
        s = np.uint32(69069) * s + np.uint32(1)
        if j > 0:
            state[j - 1] = s
    state[N] = N  # the first word is replaced by the position


@njit(cache=True)
def _unif(state):
    """One uniform number in (0, 1): `unif_rand()`.

    Parameters: state (the stream). Returns: float.
    """
    mti = state[N]
    if mti >= N:
        for kk in range(N):
            y = (state[kk] & np.uint32(0x80000000)) | (state[(kk + 1) % N] & np.uint32(0x7FFFFFFF))
            v = state[(kk + M) % N] ^ (y >> np.uint32(1))
            if y & np.uint32(1):
                v ^= np.uint32(0x9908B0DF)
            state[kk] = v
        mti = 0
    y = state[mti]
    state[N] = mti + 1
    y ^= y >> np.uint32(11)
    y ^= (y << np.uint32(7)) & np.uint32(0x9D2C5680)
    y ^= (y << np.uint32(15)) & np.uint32(0xEFC60000)
    y ^= y >> np.uint32(18)
    x = float(y) * 2.3283064365386963e-10
    if x <= 0.0:
        return 0.5 * 2.328306437080797e-10
    if 1.0 - x <= 0.0:
        return 1.0 - 0.5 * 2.328306437080797e-10
    return x


@njit(cache=True)
def _runif(state, n, a, b, fused):
    """`runif(n, a, b)`: a + (b - a) u for n uniform numbers u.

    Parameters: state (the stream), n, a, b, fused (one rounding for the
    product and the sum). Returns: float array.
    """
    out = np.empty(n)
    for i in range(n):
        if a == b:
            out[i] = a
        else:
            u = _unif(state)
            out[i] = muladd(b - a, u, a) if fused else a + (b - a) * u
    return out


@njit(cache=True)
def _pow_di(x, n):
    """x to the integer power n >= 0 by repeated squaring: `R_pow_di()`.

    Parameters: x (float), n (integer). Returns: float.
    """
    xn = 1.0
    if n != 0:
        while True:
            if n & 1:
                xn *= x
            n >>= 1
            if n:
                x *= x
            else:
                break
    return xn


@njit(cache=True)
def _rbinom(state, n, pp):
    """One binomial number: `rbinom(1, n, pp)`.

    Parameters: state (the stream), n (integer size), pp (probability in
    [0, 1]). Returns: int.
    """
    if n == 0 or pp == 0.0:
        return 0
    if pp == 1.0:
        return n

    p = min(pp, 1.0 - pp)
    q = 1.0 - p
    np_ = n * p
    r = p / q
    g = r * (n + 1)
    ix = 0

    if np_ < 30.0:
        # inverse of the distribution function
        qn = _pow_di(q, n)
        done = False
        while not done:
            ix = 0
            f = qn
            u = _unif(state)
            while True:
                if u < f:
                    done = True
                    break
                if ix > 110:
                    break
                u -= f
                ix += 1
                f *= (g / ix - r)
    else:
        # BTPE: triangle, parallelograms and exponential tails
        ffm = np_ + p
        m = int(ffm)
        fm = float(m)
        npq = np_ * q
        p1 = int(2.195 * np.sqrt(npq) - 4.6 * q) + 0.5
        xm = fm + 0.5
        xl = xm - p1
        xr = xm + p1
        c = 0.134 + 20.5 / (15.3 + fm)
        al = (ffm - xl) / (ffm - xl * p)
        xll = al * (1.0 + 0.5 * al)
        al = (xr - ffm) / (xr * q)
        xlr = al * (1.0 + 0.5 * al)
        p2 = p1 * (1.0 + c + c)
        p3 = p2 + c / xll
        p4 = p3 + c / xlr
        while True:
            u = _unif(state) * p4
            v = _unif(state)
            if u <= p1:  # triangle
                ix = int(xm - p1 * v + u)
                break
            if u <= p2:  # parallelogram
                x = xl + (u - p1) / c
                v = v * c + 1.0 - abs(xm - x) / p1
                if v > 1.0 or v <= 0.0:
                    continue
                ix = int(x)
            elif u > p3:  # right tail
                ix = int(xr - np.log(v) / xlr)
                if ix > n:
                    continue
                v = v * (u - p3) * xlr
            else:  # left tail
                ix = int(xl + np.log(v) / xll)
                if ix < 0:
                    continue
                v = v * (u - p2) * xll
            # acceptance test
            k = abs(ix - m)
            if k <= 20 or k >= npq / 2 - 1:
                # explicit evaluation
                f = 1.0
                if m < ix:
                    for i in range(m + 1, ix + 1):
                        f *= (g / i - r)
                elif m != ix:
                    for i in range(ix + 1, m + 1):
                        f /= (g / i - r)
                if v <= f:
                    break
            else:
                # squeeze with bounds on log(f(x))
                amaxp = (k / npq) * ((k * (k / 3.0 + 0.625) + 0.1666666666666) / npq + 0.5)
                ynorm = -k * k / (2.0 * npq)
                alv = np.log(v)
                if alv < ynorm - amaxp:
                    break
                if alv <= ynorm + amaxp:
                    # Stirling's formula for the final test
                    x1 = ix + 1.0
                    f1 = fm + 1.0
                    z = n + 1 - fm
                    w = n - ix + 1.0
                    z2 = z * z
                    x2 = x1 * x1
                    f2 = f1 * f1
                    w2 = w * w
                    bound = (xm * np.log(f1 / x1) + (n - m + 0.5) * np.log(z / w)
                             + (ix - m) * np.log(w * p / (x1 * q))
                             + (13860.0 - (462.0 - (132.0 - (99.0 - 140.0 / f2) / f2) / f2) / f2) / f1 / 166320.0
                             + (13860.0 - (462.0 - (132.0 - (99.0 - 140.0 / z2) / z2) / z2) / z2) / z / 166320.0
                             + (13860.0 - (462.0 - (132.0 - (99.0 - 140.0 / x2) / x2) / x2) / x2) / x1 / 166320.0
                             + (13860.0 - (462.0 - (132.0 - (99.0 - 140.0 / w2) / w2) / w2) / w2) / w / 166320.0)
                    if alv <= bound:
                        break

    if pp > 0.5:
        ix = n - ix
    return ix


@njit(cache=True)
def _rbinom_vector(state, count, size, prob):
    """`rbinom(count, size, prob)` with `size` and `prob` recycled.

    Parameters: state (the stream), count, size (int64 array), prob (float
    array). Returns: float array of counts.
    """
    out = np.empty(count)
    for i in range(count):
        out[i] = _rbinom(state, size[i % len(size)], prob[i % len(prob)])
    return out


def set_seed(seed):
    """`set.seed(seed)`: start the stream of this process at a seed.

    Parameters: seed (integer). Returns: None.
    """
    _seed(_state, int(seed) & 0xFFFFFFFF)


def runif(n, lower=0.0, upper=1.0):
    """`runif(n, lower, upper)`: n uniform numbers. Returns: float array."""
    return _runif(_state, n, float(lower), float(upper), FUSED)


def rbinom(n, size, prob):
    """`rbinom(n, size, prob)`: n binomial numbers; `size` and `prob` are
    recycled.

    Parameters: n, size (whole numbers below 2^31), prob (probabilities in
    [0, 1]). Returns: float array of counts.
    """
    size = np.atleast_1d(np.asarray(size, dtype=float))
    prob = np.atleast_1d(np.asarray(prob, dtype=float))
    if np.any(size != np.floor(size)) or np.any(size < 0) or np.any(size >= 2**31 - 1):
        raise ValueError("size must hold whole numbers from 0 to 2^31 - 2")
    if np.any(~((prob >= 0) & (prob <= 1))):
        raise ValueError("prob must be in [0, 1]")
    return _rbinom_vector(_state, n, size.astype(np.int64), prob)
