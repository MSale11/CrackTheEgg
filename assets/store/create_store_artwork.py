import hashlib
import math
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent

FONT = {
    "A": ("01110", "10001", "10001", "11111", "10001", "10001", "10001"),
    "B": ("11110", "10001", "10001", "11110", "10001", "10001", "11110"),
    "C": ("01111", "10000", "10000", "10000", "10000", "10000", "01111"),
    "D": ("11110", "10001", "10001", "10001", "10001", "10001", "11110"),
    "E": ("11111", "10000", "10000", "11110", "10000", "10000", "11111"),
    "F": ("11111", "10000", "10000", "11110", "10000", "10000", "10000"),
    "G": ("01111", "10000", "10000", "10111", "10001", "10001", "01111"),
    "H": ("10001", "10001", "10001", "11111", "10001", "10001", "10001"),
    "I": ("11111", "00100", "00100", "00100", "00100", "00100", "11111"),
    "J": ("00111", "00010", "00010", "00010", "10010", "10010", "01100"),
    "K": ("10001", "10010", "10100", "11000", "10100", "10010", "10001"),
    "L": ("10000", "10000", "10000", "10000", "10000", "10000", "11111"),
    "M": ("10001", "11011", "10101", "10101", "10001", "10001", "10001"),
    "N": ("10001", "11001", "10101", "10011", "10001", "10001", "10001"),
    "O": ("01110", "10001", "10001", "10001", "10001", "10001", "01110"),
    "P": ("11110", "10001", "10001", "11110", "10000", "10000", "10000"),
    "Q": ("01110", "10001", "10001", "10001", "10101", "10010", "01101"),
    "R": ("11110", "10001", "10001", "11110", "10100", "10010", "10001"),
    "S": ("01111", "10000", "10000", "01110", "00001", "00001", "11110"),
    "T": ("11111", "00100", "00100", "00100", "00100", "00100", "00100"),
    "U": ("10001", "10001", "10001", "10001", "10001", "10001", "01110"),
    "V": ("10001", "10001", "10001", "10001", "10001", "01010", "00100"),
    "W": ("10001", "10001", "10001", "10101", "10101", "10101", "01010"),
    "X": ("10001", "10001", "01010", "00100", "01010", "10001", "10001"),
    "Y": ("10001", "10001", "01010", "00100", "00100", "00100", "00100"),
    "Z": ("11111", "00001", "00010", "00100", "01000", "10000", "11111"),
    "0": ("01110", "10001", "10011", "10101", "11001", "10001", "01110"),
    "1": ("00100", "01100", "00100", "00100", "00100", "00100", "01110"),
    "2": ("01110", "10001", "00001", "00010", "00100", "01000", "11111"),
    "3": ("11110", "00001", "00001", "01110", "00001", "00001", "11110"),
    "4": ("00010", "00110", "01010", "10010", "11111", "00010", "00010"),
    "5": ("11111", "10000", "10000", "11110", "00001", "00001", "11110"),
    "6": ("01110", "10000", "10000", "11110", "10001", "10001", "01110"),
    "7": ("11111", "00001", "00010", "00100", "01000", "01000", "01000"),
    "8": ("01110", "10001", "10001", "01110", "10001", "10001", "01110"),
    "9": ("01110", "10001", "10001", "01111", "00001", "00001", "01110"),
    " ": ("00000",) * 7,
    ".": ("00000", "00000", "00000", "00000", "00000", "00110", "00110"),
    "-": ("00000", "00000", "00000", "11111", "00000", "00000", "00000"),
    "+": ("00000", "00100", "00100", "11111", "00100", "00100", "00000"),
    "!": ("00100", "00100", "00100", "00100", "00100", "00000", "00100"),
    ":": ("00000", "00110", "00110", "00000", "00110", "00110", "00000"),
    "/": ("00001", "00010", "00010", "00100", "01000", "01000", "10000"),
}


def mix(a, b, amount):
    return tuple(round(a[index] + (b[index] - a[index]) * amount) for index in range(3))


class Canvas:
    def __init__(self, width, height, top, bottom):
        self.width = width
        self.height = height
        self.pixels = bytearray(width * height * 3)
        for y in range(height):
            color = mix(top, bottom, y / max(1, height - 1))
            self.horizontal(0, y, width, color)

    def blend(self, x, y, color, alpha=1.0):
        if not (0 <= x < self.width and 0 <= y < self.height) or alpha <= 0:
            return
        offset = (y * self.width + x) * 3
        alpha = min(1.0, alpha)
        for index in range(3):
            old = self.pixels[offset + index]
            self.pixels[offset + index] = round(old + (color[index] - old) * alpha)

    def horizontal(self, x, y, width, color, alpha=1.0):
        for px in range(max(0, x), min(self.width, x + width)):
            self.blend(px, y, color, alpha)

    def rectangle(self, x, y, width, height, color, alpha=1.0):
        for py in range(max(0, y), min(self.height, y + height)):
            self.horizontal(x, py, width, color, alpha)

    def ellipse(self, cx, cy, rx, ry, color, alpha=1.0):
        if rx <= 0 or ry <= 0:
            return
        for y in range(max(0, int(cy - ry)), min(self.height, int(cy + ry) + 1)):
            normalized = (y - cy) / ry
            if abs(normalized) > 1:
                continue
            half = rx * math.sqrt(max(0.0, 1 - normalized * normalized))
            self.horizontal(round(cx - half), y, round(half * 2) + 1, color, alpha)

    def disk(self, cx, cy, radius, color, alpha=1.0):
        self.ellipse(cx, cy, radius, radius, color, alpha)

    def line(self, points, color, width=1, alpha=1.0):
        radius = max(1, width // 2)
        for start, end in zip(points, points[1:]):
            dx = end[0] - start[0]
            dy = end[1] - start[1]
            steps = max(1, int(max(abs(dx), abs(dy))))
            for step in range(steps + 1):
                amount = step / steps
                self.disk(round(start[0] + dx * amount), round(start[1] + dy * amount), radius, color, alpha)

    def polygon(self, points, color, alpha=1.0):
        minimum_y = max(0, int(min(point[1] for point in points)))
        maximum_y = min(self.height - 1, int(max(point[1] for point in points)) + 1)
        for y in range(minimum_y, maximum_y + 1):
            intersections = []
            for start, end in zip(points, points[1:] + points[:1]):
                if (start[1] <= y < end[1]) or (end[1] <= y < start[1]):
                    amount = (y - start[1]) / (end[1] - start[1])
                    intersections.append(start[0] + amount * (end[0] - start[0]))
            intersections.sort()
            for index in range(0, len(intersections) - 1, 2):
                self.horizontal(round(intersections[index]), y, round(intersections[index + 1] - intersections[index]) + 1, color, alpha)

    def text_width(self, text, scale):
        return max(0, len(text) * 6 * scale - scale)

    def text(self, x, y, text, scale, color, alpha=1.0, shadow=True):
        if shadow:
            self.text(x + max(1, scale // 2), y + max(1, scale // 2), text, scale, (3, 7, 18), alpha * 0.75, False)
        cursor = x
        for character in text.upper():
            glyph = FONT.get(character, FONT[" "])
            for row, pattern in enumerate(glyph):
                for column, bit in enumerate(pattern):
                    if bit == "1":
                        self.rectangle(cursor + column * scale, y + row * scale, scale, scale, color, alpha)
            cursor += 6 * scale
        return cursor - x - scale

    def centered_text(self, cx, y, text, scale, color, alpha=1.0, shadow=True):
        return self.text(round(cx - self.text_width(text, scale) / 2), y, text, scale, color, alpha, shadow)

    def save(self, path):
        raw = bytearray()
        stride = self.width * 3
        for y in range(self.height):
            raw.append(0)
            raw.extend(self.pixels[y * stride : (y + 1) * stride])

        def chunk(kind, payload):
            return struct.pack(">I", len(payload)) + kind + payload + struct.pack(">I", zlib.crc32(kind + payload) & 0xFFFFFFFF)

        data = b"\x89PNG\r\n\x1a\n"
        data += chunk(b"IHDR", struct.pack(">IIBBBBB", self.width, self.height, 8, 2, 0, 0, 0))
        data += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        data += chunk(b"IEND", b"")
        path.write_bytes(data)
        return hashlib.sha256(data).hexdigest()


def star(canvas, cx, cy, radius, color, alpha=1.0):
    points = []
    for index in range(10):
        angle = -math.pi / 2 + index * math.pi / 5
        distance = radius if index % 2 == 0 else radius * 0.42
        points.append((cx + math.cos(angle) * distance, cy + math.sin(angle) * distance))
    canvas.polygon(points, color, alpha)


def egg(canvas, cx, cy, rx, ry):
    canvas.ellipse(cx + rx * 0.08, cy + ry * 0.93, rx * 0.85, ry * 0.16, (2, 5, 16), 0.45)
    for scale, alpha in ((1.25, 0.05), (1.15, 0.08), (1.07, 0.12)):
        canvas.ellipse(cx, cy, rx * scale, ry * scale, (39, 229, 242), alpha)

    def shape(horizontal_radius, vertical_radius, gradient):
        for y in range(int(cy - vertical_radius), int(cy + vertical_radius) + 1):
            normalized = (y - cy) / vertical_radius
            if abs(normalized) > 1:
                continue
            width_factor = 0.80 + 0.20 * (normalized + 1) / 2
            half = horizontal_radius * math.sqrt(max(0.0, 1 - normalized * normalized)) * width_factor
            color = mix((115, 235, 255), (139, 92, 246), (normalized + 1) / 2) if gradient else (8, 15, 35)
            canvas.horizontal(round(cx - half), y, round(half * 2) + 1, color)

    shape(rx + max(5, rx // 18), ry + max(5, ry // 18), False)
    shape(rx, ry, True)
    canvas.ellipse(cx - rx * 0.28, cy - ry * 0.35, rx * 0.22, ry * 0.30, (255, 255, 255), 0.20)
    canvas.ellipse(cx - rx * 0.36, cy - ry * 0.48, rx * 0.08, ry * 0.12, (255, 255, 255), 0.42)

    crack = [(-0.10, -0.72), (0.08, -0.43), (-0.09, -0.18), (0.17, 0.02), (0.00, 0.25), (0.20, 0.55)]
    points = [(cx + x * rx, cy + y * ry) for x, y in crack]
    canvas.line(points, (5, 10, 28), max(5, rx // 15))
    canvas.line(points, (255, 244, 180), max(2, rx // 38))
    branches = [
        [points[2], (cx - rx * 0.38, cy - ry * 0.02)],
        [points[3], (cx + rx * 0.43, cy - ry * 0.18)],
        [points[4], (cx - rx * 0.30, cy + ry * 0.43)],
    ]
    for branch in branches:
        canvas.line(branch, (5, 10, 28), max(4, rx // 20))
        canvas.line(branch, (255, 244, 180), max(2, rx // 45))


def pet(canvas, cx, cy, scale, body, accent):
    canvas.ellipse(cx, cy + 42 * scale, 70 * scale, 18 * scale, (2, 5, 16), 0.35)
    canvas.ellipse(cx - 38 * scale, cy - 52 * scale, 25 * scale, 34 * scale, body)
    canvas.ellipse(cx + 38 * scale, cy - 52 * scale, 25 * scale, 34 * scale, body)
    canvas.ellipse(cx - 38 * scale, cy - 52 * scale, 12 * scale, 20 * scale, accent, 0.75)
    canvas.ellipse(cx + 38 * scale, cy - 52 * scale, 12 * scale, 20 * scale, accent, 0.75)
    canvas.ellipse(cx, cy, 68 * scale, 62 * scale, body)
    canvas.ellipse(cx, cy + 20 * scale, 45 * scale, 32 * scale, accent, 0.35)
    for direction in (-1, 1):
        canvas.ellipse(cx + direction * 25 * scale, cy - 10 * scale, 15 * scale, 18 * scale, (255, 255, 255))
        canvas.disk(cx + direction * 25 * scale + 3 * scale, cy - 7 * scale, 7 * scale, (5, 10, 28))
        canvas.disk(cx + direction * 25 * scale + 5 * scale, cy - 11 * scale, 2 * scale, (255, 255, 255))
        canvas.ellipse(cx + direction * 42 * scale, cy + 48 * scale, 25 * scale, 14 * scale, body)
    canvas.ellipse(cx, cy + 15 * scale, 8 * scale, 6 * scale, (5, 10, 28))
    canvas.line([(cx, cy + 20 * scale), (cx - 10 * scale, cy + 28 * scale)], (5, 10, 28), max(2, round(3 * scale)))
    canvas.line([(cx, cy + 20 * scale), (cx + 10 * scale, cy + 28 * scale)], (5, 10, 28), max(2, round(3 * scale)))


def create_icon():
    canvas = Canvas(512, 512, (8, 15, 35), (30, 27, 75))
    canvas.ellipse(256, 260, 235, 235, (39, 229, 242), 0.06)
    canvas.ellipse(256, 260, 190, 190, (139, 92, 246), 0.10)
    for x, y, radius in ((65, 120, 10), (435, 145, 13), (85, 365, 8), (430, 360, 9), (370, 70, 6)):
        star(canvas, x, y, radius, (255, 224, 102), 0.85)
    canvas.centered_text(256, 45, "COLOSSUS", 5, (255, 255, 255))
    egg(canvas, 256, 260, 105, 125)
    canvas.centered_text(256, 400, "HATCH", 7, (255, 224, 102))
    canvas.text(385, 15, "DRAFT", 3, (255, 224, 102))
    return canvas


def create_thumbnail():
    canvas = Canvas(1920, 1080, (5, 12, 32), (36, 24, 82))
    for x in range(0, 1920, 120):
        canvas.line([(x, 0), (x, 1080)], (39, 229, 242), 1, 0.035)
    for y in range(0, 1080, 120):
        canvas.line([(0, y), (1920, y)], (139, 92, 246), 1, 0.045)
    canvas.ellipse(1450, 500, 500, 500, (39, 229, 242), 0.055)
    canvas.ellipse(1450, 500, 390, 390, (139, 92, 246), 0.08)
    for x, y, radius in ((1040, 130, 15), (1770, 170, 18), (1840, 650, 12), (1100, 620, 10), (920, 900, 12), (1530, 90, 9)):
        star(canvas, x, y, radius, (255, 224, 102), 0.85)

    canvas.rectangle(82, 72, 12, 310, (39, 229, 242))
    canvas.text(125, 82, "COLOSSUS", 11, (255, 255, 255))
    canvas.text(125, 205, "HATCH", 20, (255, 224, 102))
    canvas.text(130, 385, "CRACK EGGS. COLLECT PETS.", 6, (115, 235, 255))
    canvas.text(130, 445, "TEAM UP.", 6, (255, 255, 255))

    bullets = ((630, "42 ANIMALS", (39, 229, 242)), (715, "FUSION + REBIRTH", (139, 92, 246)), (800, "1-8 PLAYERS", (255, 224, 102)))
    for y, label, color in bullets:
        canvas.rectangle(125, y, 720, 62, (8, 15, 35), 0.82)
        canvas.rectangle(125, y, 8, 62, color)
        canvas.text(160, y + 15, label, 4, (255, 255, 255))

    egg(canvas, 1440, 475, 245, 325)
    pet(canvas, 1160, 835, 1.15, (255, 183, 77), (255, 224, 102))
    pet(canvas, 1690, 850, 1.25, (115, 235, 255), (139, 92, 246))
    canvas.text(125, 995, "VERTICAL SLICE - DRAFT", 3, (203, 213, 225))
    canvas.text(1640, 40, "DRAFT", 4, (115, 235, 255))
    return canvas


def main():
    outputs = (("icon-draft.png", create_icon()), ("thumbnail-draft.png", create_thumbnail()))
    for name, canvas in outputs:
        path = ROOT / name
        digest = canvas.save(path)
        print(f"STORE_ART_OK file={name} width={canvas.width} height={canvas.height} bytes={path.stat().st_size} sha256={digest}")


if __name__ == "__main__":
    main()
