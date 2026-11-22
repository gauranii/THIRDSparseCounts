# -----------------------------------------------------------------------------
# File:    checks/pdf_data.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Read the lines of a size figure from an R pdf() file: for every
#          panel the ten plotted values of each test, mapped from page
#          coordinates to sizes with the labelled grid lines of the y axis.
#          Standard library only.
# Usage:   python3 checks/pdf_data.py figure.pdf   (prints a summary)
# -----------------------------------------------------------------------------
import re
import sys
import zlib

NUM = r"(-?\d+(?:\.\d+)?)"

# Line colours of the tests (the Dark2 palette in the order of the legend).
TEST_COLOURS = {"Tnew": (0.106, 0.620, 0.467), "Qs": (0.851, 0.373, 0.008),
                "QWLS": (0.459, 0.439, 0.702), "ZK": (0.906, 0.161, 0.541),
                "ZLWLS": (0.400, 0.651, 0.118), "ZV": (0.902, 0.671, 0.008),
                "ZWLS": (0.651, 0.463, 0.114), "ZWLSR": (0.400, 0.400, 0.400)}


def content(path):
    """Concatenated, decompressed page content streams of an R pdf file."""
    raw = open(path, "rb").read()
    parts = []
    for m in re.finditer(rb"/Length (\d+)( /Filter /FlateDecode)?\s*>>\s*stream\r?\n", raw):
        body = raw[m.end():m.end() + int(m.group(1))]
        if m.group(2):
            body = zlib.decompress(body)
        parts.append(body.decode("latin1"))
    return "\n".join(parts)


def test_of(colour):
    """Name of the test drawn in a colour (r, g, b), or None."""
    for test, rgb in TEST_COLOURS.items():
        if all(abs(a - b) < 0.002 for a, b in zip(colour, rgb)):
            return test
    return None


def marks(path):
    """Paths and texts of the page.

    Returns: dict with 'paths' [(clip rectangle, stroke colour, [(x, y)])],
    one per stroked path, and 'texts' [(x, y, string)], in page coordinates
    (pt).
    """
    tokens = content(path).split("\n")
    clip = stroke = None
    current = []
    paths, texts = [], []
    for raw_line in tokens:
        for line in re.split(r"(?<= [SnfBQq]) (?=\S)", raw_line.strip()):
            m = re.fullmatch(r"(?:Q q )?" + " ".join([NUM] * 4) + " re W n", line)
            if m:
                clip = tuple(float(v) for v in m.groups())
                continue
            m = re.fullmatch(" ".join([NUM] * 3) + " (SCN|RG)", line)
            if m:
                stroke = tuple(float(v) for v in m.groups()[:3])
                continue
            m = re.fullmatch(NUM + " " + NUM + " ([ml])", line)
            if m:
                if m.group(3) == "m":
                    current = []
                current.append((float(m.group(1)), float(m.group(2))))
                continue
            if line == "S" and current:
                paths.append((clip, stroke, current))
                current = []
                continue
            m = re.search(NUM + " " + NUM + r" Tm \((.*)\) Tj", line)
            if m:
                texts.append((float(m.group(1)), float(m.group(2)), m.group(3)))
    return {"paths": paths, "texts": texts}


def size_lines(path):
    """The plotted sizes of a size figure.

    Panels are ordered by row from the top and by column from the left; a
    line is a stroked path of ten points in the colour of a test. The y
    coordinates are mapped to sizes with the grid lines next to the axis
    labels of the panel row.

    Returns: dict {(row, column, test): [ten sizes]}, rows and columns from 0.
    """
    mk = marks(path)
    lines = [(clip, test_of(colour), points) for clip, colour, points in mk["paths"]
             if clip and colour and len(points) == 10 and test_of(colour)]
    clips = sorted({clip for clip, _, _ in lines})
    lefts = sorted({round(c[0], 1) for c in clips})
    bottoms = sorted({round(c[1], 1) for c in clips}, reverse=True)
    out = {}
    for clip, test, points in lines:
        row = bottoms.index(round(clip[1], 1))
        column = lefts.index(round(clip[0], 1))
        scale = y_scale(mk, clip)
        out[(row, column, test)] = [scale(y) for _, y in points]
    return out


def y_scale(mk, clip):
    """Function from a y coordinate to a size, for the panels at the height
    of `clip`: a line through the grid lines that carry the axis labels."""
    left, bottom, width, height = clip
    grid = sorted({points[0][1] for c, _, points in mk["paths"]
                   if c and abs(c[1] - bottom) < 0.1 and len(points) == 2
                   and abs(points[0][1] - points[1][1]) < 1e-9
                   and abs(points[1][0] - points[0][0]) > 0.9 * width})
    pairs = []
    for x, y, text in mk["texts"]:
        if re.fullmatch(r"\d\.\d+", text) and bottom - 5 <= y <= bottom + height:
            near = [g for g in grid if 0 < g - y < 4]  # the label sits just below its line
            if near:
                pairs.append((min(near), float(text)))
    pairs = sorted(set(pairs))
    if len(pairs) < 2:
        raise ValueError("no labelled grid lines found for a panel")
    (y0, v0), (y1, v1) = pairs[0], pairs[-1]
    return lambda y: v0 + (y - y0) * (v1 - v0) / (y1 - y0)


if __name__ == "__main__":
    for p in sys.argv[1:]:
        found = size_lines(p)
        print(p, "lines", len(found), "panels", len({key[:2] for key in found}))
