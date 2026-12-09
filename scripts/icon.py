#!/usr/bin/env python3
"""앱 아이콘(1024×1024)을 그린다: 종이 바탕 위의 큐브 더미. 화면의 CubeStackView와 같은 투영·색을 쓴다."""
import pathlib
from PIL import Image, ImageDraw

INK = (27, 30, 38)
PAPER = (244, 241, 230)
TOP, LEFT, RIGHT = (250, 213, 122), (236, 150, 67), (189, 100, 46)
COS30 = 0.8660254


def draw_pile(d, rows, box, line):
    """rows[y][x] = 높이. box = (왼쪽, 위, 오른쪽, 아래) 안에 가운데로 맞춰 그린다."""
    n = len(rows)

    def height(x, y):
        return rows[y][x] if 0 <= x < n and 0 <= y < n else 0

    def unit(x, y, z):
        return ((x - y) * COS30, (x + y) * 0.5 - z)

    top = min(unit(x, y, height(x, y))[1] for y in range(n) for x in range(n))
    top = min(top, 0)
    w, h = 2 * n * COS30, n - top
    bw, bh = box[2] - box[0], box[3] - box[1]
    u = min(bw / w, bh / h)
    ox, oy = box[0] + bw / 2, box[1] + (bh - h * u) / 2 - top * u

    def pt(x, y, z):
        px, py = unit(x, y, z)
        return (ox + px * u, oy + py * u)

    def face(points, color):
        d.polygon(points, fill=color)
        d.line(points + [points[0]], fill=INK, width=line, joint="curve")

    for depth in range(2 * n - 1):
        for x in range(n):
            y = depth - x
            if not 0 <= y < n or height(x, y) == 0:
                continue
            hgt = height(x, y)
            for z in range(hgt):
                if height(x, y + 1) <= z:
                    face([pt(x, y + 1, z), pt(x + 1, y + 1, z), pt(x + 1, y + 1, z + 1), pt(x, y + 1, z + 1)], LEFT)
                if height(x + 1, y) <= z:
                    face([pt(x + 1, y, z), pt(x + 1, y + 1, z), pt(x + 1, y + 1, z + 1), pt(x + 1, y, z + 1)], RIGHT)
            face([pt(x, y, hgt), pt(x + 1, y, hgt), pt(x + 1, y + 1, hgt), pt(x, y + 1, hgt)], TOP)


if __name__ == "__main__":
    S = 4  # 슈퍼샘플링
    N = 1024 * S
    img = Image.new("RGB", (N, N), PAPER)
    d = ImageDraw.Draw(img)
    m = int(N * 0.13)
    draw_pile(d, [[3, 2, 1], [2, 2, 0], [1, 0, 0]], (m, m + int(N * 0.06), N - m, N - m + int(N * 0.06)), 14 * S)
    out = pathlib.Path(__file__).resolve().parent.parent / "CountCube/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
    img.resize((1024, 1024), Image.LANCZOS).save(out)
    print(out)
