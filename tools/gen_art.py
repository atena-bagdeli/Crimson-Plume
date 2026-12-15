"""Generates all pixel-art assets for the game.  Run:  python3 tools/gen_art.py"""
from PIL import Image, ImageDraw
import random, math, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
os.makedirs(OUT, exist_ok=True)

def c(s, a=255):
    s = s.lstrip("#")
    return tuple(int(s[i:i+2], 16) for i in (0, 2, 4)) + (a,)

def from_art(rows, pal, w=None):
    h = len(rows)
    w = w or max(len(r) for r in rows)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        assert len(r) <= w, (y, len(r), r)
        for x, ch in enumerate(r):
            if ch in pal:
                img.putpixel((x, y), pal[ch])
    return img

def save(img, name):
    img.save(os.path.join(OUT, name))

# ------------------------------------------------------------------ KNIGHT
KP = {"K": c("1c1c28"), "L": c("d6dee3"), "W": c("f4f8fa"), "M": c("98a6b0"),
      "D": c("5d6b77"), "S": c("3e4954"), "V": c("14171c"),
      "R": c("c0272d"), "r": c("6e1118")}

UPPER = [
    "...........rR.......",
    "..........RRRr......",
    ".......KKKKRRK......",
    ".....KLLLLWLLMDK....",
    "....KLLLLWWLLMMDK...",
    "....KLLLLLLLMMMDK...",
    "....KMMMMMMMMMDDK...",
    "....KDVVVVVVVVVDK...",
    "....KMMMMMMMMMDDK...",
    "....KDMMDMMDMMDDK...",
    ".....KKKKKKKKKKK....",
    "..rrKMMLMMMDK.......",
    ".rRrKMMMMMMKKKKKKK..",
    ".rRrKMLMMMDKLMMMDK..",
    ".rRrKRRRRRRKLMMMDK..",
    ".rRrKMMMMMDKLMMMDK..",
    "..rrKDDDDDDKKLMDKK..",
]
# fix row 16: torso (12 chars) + shield KLMDK + pad
UPPER[16] = "..rrKDDDDDDK" + "KLMDK" + "..."

def knight_frame(L, R, liftL=0, liftR=0, pal=KP, horns=False):
    img = from_art(UPPER, pal, 20)
    img = img.crop((0, 0, 20, 20)) if img.height >= 20 else img
    full = Image.new("RGBA", (20, 20), (0, 0, 0, 0))
    full.paste(img, (0, 0))
    img = full
    def put(x, y, col):
        if 0 <= x < 20 and 0 <= y < 20:
            img.putpixel((x, y), pal[col])
    # cape tail
    for y in (17, 18, 19):
        put(3, y, "r")
    put(2, 19, "r")
    # legs
    for cx, lift in ((L, liftL), (R, liftR)):
        boot = 19 - lift
        for y in range(17, boot - 1):
            put(cx - 1, y, "K"); put(cx, y, "D"); put(cx + 1, y, "D"); put(cx + 2, y, "K")
        put(cx - 1, boot - 1, "K")
        for dx in range(3):
            put(cx + dx, boot - 1, "S")
        put(cx + 3, boot - 1, "K")
        for dx in range(-1, 4):
            put(cx + dx, boot, "K")
    # shield bottom tip (drawn after legs)
    put(13, 17, "K"); put(14, 17, "D"); put(15, 17, "K"); put(14, 18, "K")
    if horns:
        for (hx, hy) in ((6, 2), (5, 1), (4, 0), (14, 2), (15, 1), (16, 0)):
            put(hx, hy, "H")
    return img

frames = [
    knight_frame(5, 8),                        # idle
    knight_frame(4, 9),                        # walk spread
    knight_frame(5, 8, 0, 1),                  # walk lift right
    knight_frame(5, 8, 1, 0),                  # walk lift left
    knight_frame(4, 9, 1, 1),                  # jump
]
sheet = Image.new("RGBA", (20 * len(frames), 20), (0, 0, 0, 0))
for i, f in enumerate(frames):
    sheet.paste(f, (i * 20, 0))
save(sheet, "knight.png")

# ------------------------------------------------------------------ SLIME
SP = {"K": c("2a1633"), "G": c("8a4fb5"), "L": c("c39be6"), "D": c("5b2f80"),
      "W": c("ffffff")}
slime = [
    "................",
    "................",
    "................",
    ".....KKKKKK.....",
    "....KGGGGGGK....",
    "...KGLLGGGGGK...",
    "..KGLLGGGGGGGK..",
    "..KGGGGGGGGGGK..",
    ".KGGGGGGGGGGGGK.",
    ".KGGWWGGGGWWGGK.",
    ".KGGWKGGGGWKGGK.",
    ".KGGGGGGGGGGGGK.",
    ".KGGGGGGGGGGGGK.",
    ".KDGGGGGGGGGGDK.",
    ".KDDDGGGGGGDDDK.",
    "..KKKKKKKKKKKK..",
]
save(from_art(slime, SP, 16), "slime.png")

# ------------------------------------------------------------------ COIN
CP = {"K": c("5a3a0a"), "Y": c("ffd23a"), "L": c("fff2a8"), "D": c("d98c10")}
coin = [
    "...KKKK...",
    "..KYYYYK..",
    ".KYLLYYYK.",
    ".KYLYYYDK.",
    "KYYLYYYYDK",
    "KYYLYYYYDK",
    "KYYLYYYYDK",
    "KYYLYYYYDK",
    ".KYLYYYDK.",
    ".KYYYYDDK.",
    "..KDDDDK..",
    "...KKKK...",
]
c0 = from_art(coin, CP, 10)
csheet = Image.new("RGBA", (40, 12), (0, 0, 0, 0))
for i, w in enumerate([10, 6, 2, 6]):
    r = c0.resize((w, 12), Image.NEAREST)
    csheet.paste(r, (i * 10 + (10 - w) // 2, 0), r)
save(csheet, "coin.png")

# ------------------------------------------------------------------ TORCH
TP = {"k": c("7a2a14"), "O": c("e8702a"), "Y": c("ffd24a"), "S": c("6a7886"),
      "s": c("3e4954"), "B": c("6b4226"), "b": c("442a14")}
torch0 = [
    "...kk...",
    "..kOOk..",
    ".kOYYOk.",
    ".kOYYOk.",
    "..kOYk..",
    "...kk...",
    ".SSSSSS.",
    "..sSSs..",
    "...BB...",
    "...Bb...",
    "...BB...",
    "...Bb...",
    "...BB...",
    "...Bb...",
    "...BB...",
    "..bBBb..",
]
torch1 = [
    "....k...",
    "..kOk...",
    ".kOYOk..",
    ".kOYYOk.",
    "..kOYOk.",
    "...kOk..",
    ".SSSSSS.",
    "..sSSs..",
] + torch0[8:]
tsheet = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
tsheet.paste(from_art(torch0, TP, 8), (0, 0))
tsheet.paste(from_art(torch1, TP, 8), (8, 0))
save(tsheet, "torch.png")

# ------------------------------------------------------------------ BLOCKS
def block(used):
    img = Image.new("RGBA", (20, 20), c("1c1c28"))
    d = ImageDraw.Draw(img)
    if used:
        hi, base, lo = c("8c8f98"), c("6a6e78"), c("4a4d56")
        rivet = c("3e4046")
    else:
        hi, base, lo = c("fff0a0"), c("f0b030"), c("b87a14")
        rivet = c("7a4a0a")
    d.rectangle((1, 1, 18, 18), fill=c("5d6b77"))
    d.rectangle((1, 1, 18, 1), fill=c("d6dee3"))
    d.rectangle((1, 1, 1, 18), fill=c("d6dee3"))
    d.rectangle((18, 1, 18, 18), fill=c("3e4954"))
    d.rectangle((1, 18, 18, 18), fill=c("3e4954"))
    d.rectangle((3, 3, 16, 16), fill=base)
    d.rectangle((3, 3, 16, 3), fill=hi)
    d.rectangle((3, 3, 3, 16), fill=hi)
    d.rectangle((16, 3, 16, 16), fill=lo)
    d.rectangle((3, 16, 16, 16), fill=lo)
    for (x, y) in ((1, 1), (17, 1), (1, 17), (17, 17)):
        d.rectangle((x, y, x + 1, y + 1), fill=rivet)
    if not used:
        q = [".KKK.", "K...K", "....K", "..KK.", "..K..", ".....", "..K.."]
        for yy, row in enumerate(q):
            for xx, ch in enumerate(row):
                if ch == "K":
                    img.putpixel((8 + xx - 0, 6 + yy), c("5a3a0a"))
    return img
save(block(False), "block_q.png")
save(block(True), "block_used.png")

# ------------------------------------------------------------------ TILES
def brick_tile(base, mortar, hi, lo, noise, seed, moss=False):
    rnd = random.Random(seed)
    img = Image.new("RGBA", (20, 20))
    for y in range(20):
        course = y // 10
        yy = y % 10
        off = 0 if course == 0 else 5
        for x in range(20):
            xx = (x - off) % 10
            if yy == 9 or xx == 9:
                col = mortar
            elif yy == 0:
                col = hi
            elif yy == 8:
                col = lo
            else:
                col = rnd.choice(noise) if rnd.random() < 0.18 else base
            img.putpixel((x, y), col)
    if moss:
        depth = [3, 4, 4, 5, 3, 3, 6, 4, 3, 4, 5, 5, 3, 4, 3, 6, 4, 3, 4, 5]
        for x in range(20):
            for y in range(depth[x]):
                col = c("4f9a5a")
                if y == 0: col = c("86d48f")
                elif y == depth[x] - 1: col = c("2f6e40")
                elif (x + y) % 5 == 0: col = c("3f8650")
                img.putpixel((x, y), col)
    return img

stone_noise = [c("565f72"), c("444c5c"), c("5b6579")]
save(brick_tile(c("4d5566"), c("2b303c"), c("6a7488"), c("3a4150"), stone_noise, 1, moss=True), "ground_top.png")
save(brick_tile(c("4d5566"), c("2b303c"), c("6a7488"), c("3a4150"), stone_noise, 2), "ground_fill.png")
red_noise = [c("8a4040"), c("6a2e2e"), c("93484a")]
save(brick_tile(c("7b3b3b"), c("3f1c1f"), c("a05a56"), c("5a2a2c"), red_noise, 3), "brick.png")

# ------------------------------------------------------------------ BACKGROUND
def mountains(w, h, col, edge, seed):
    rnd = random.Random(seed)
    ph = [rnd.random() * 6.28 for _ in range(3)]
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for x in range(w):
        v = (0.55 * (1 - abs(math.sin(math.pi * x / w * 3 + ph[0])))
             + 0.30 * (1 - abs(math.sin(math.pi * x / w * 7 + ph[1])))
             + 0.15 * (1 - abs(math.sin(math.pi * x / w * 13 + ph[2]))))
        top = int(h - 14 - v * (h - 30))
        for y in range(top, h):
            img.putpixel((x, y), edge if y == top else col)
    return img

save(mountains(480, 100, c("343b64"), c("4a5282"), 7), "bg_mountains.png")

def castle(w=480, h=110):
    col = c("262b49")
    lit = c("e8c060")
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # wall
    d.rectangle((0, h - 34, w, h), fill=col)
    for x in range(0, w, 12):
        d.rectangle((x, h - 40, x + 6, h - 34), fill=col)
    def tower(x, tw, th, roof):
        d.rectangle((x, h - th, x + tw, h), fill=col)
        if roof:
            for i in range(tw // 2 + 2):
                d.rectangle((x - 2 + i, h - th - 2 - i, x + tw + 2 - i, h - th - 2 - i), fill=col)
        else:
            for k in range(0, tw + 1, 8):
                d.rectangle((x + k, h - th - 6, x + k + 4, h - th), fill=col)
        for wy in range(h - th + 14, h - 40, 22):
            d.rectangle((x + tw // 2 - 1, wy, x + tw // 2 + 1, wy + 4), fill=lit)
    tower(50, 36, 84, False)
    tower(176, 44, 98, True)
    tower(330, 32, 70, False)
    tower(418, 40, 92, True)
    return img

save(castle(), "bg_castle.png")

def stars():
    rnd = random.Random(11)
    img = Image.new("RGBA", (480, 270), (0, 0, 0, 0))
    for _ in range(110):
        x, y = rnd.randrange(480), rnd.randrange(200)
        a = rnd.choice([120, 180, 255])
        img.putpixel((x, y), (255, 255, 235, a))
    for _ in range(10):
        x, y = rnd.randrange(4, 476), rnd.randrange(4, 160)
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            img.putpixel((x + dx, y + dy), (255, 255, 235, 230))
    d = ImageDraw.Draw(img)
    d.ellipse((380, 28, 412, 60), fill=c("eef0fa"))
    d.ellipse((390, 28, 416, 56), fill=c("3e4670", 0))
    for (x, y, r) in ((390, 40, 3), (402, 50, 2), (396, 34, 2)):
        d.ellipse((x - r, y - r, x + r, y + r), fill=c("cdd2ea"))
    return img

save(stars(), "stars.png")

# ------------------------------------------------------------------ FLAG
def flag():
    img = Image.new("RGBA", (24, 110), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((1, 4, 2, 109), fill=c("d6dee3"))
    d.rectangle((2, 4, 2, 109), fill=c("98a6b0"))
    d.rectangle((0, 3, 3, 3), fill=c("1c1c28"))
    d.ellipse((0, 0, 3, 3), fill=c("ffd23a"))
    d.polygon([(3, 6), (23, 6), (23, 30), (13, 24), (3, 30)], fill=c("c0272d"))
    d.rectangle((3, 6, 23, 6), fill=c("e85a5a"))
    d.polygon([(3, 28), (13, 22), (23, 28), (23, 30), (13, 24), (3, 30)], fill=c("6e1118"))
    d.rectangle((3, 12, 23, 13), fill=c("ffd23a"))
    return img

save(flag(), "flag.png")



# ================================================================== NEW ASSETS
# ------------------------------------------------------------------ BLACK KNIGHT (boss 2)
KPD = {"K": c("0b0b12"), "L": c("6b6b86"), "W": c("a8a8c8"), "M": c("3e3e55"),
       "D": c("2a2a3c"), "S": c("1a1a26"), "V": c("ff3030"),
       "R": c("8a2ab0"), "r": c("3a1050"), "H": c("e8e0c8")}
bk = [
    knight_frame(5, 8, pal=KPD, horns=True),
    knight_frame(4, 9, pal=KPD, horns=True),
    knight_frame(5, 8, 0, 1, pal=KPD, horns=True),
    knight_frame(5, 8, 1, 0, pal=KPD, horns=True),
    knight_frame(4, 9, 1, 1, pal=KPD, horns=True),
]
bsheet = Image.new("RGBA", (20 * len(bk), 20), (0, 0, 0, 0))
for i, f in enumerate(bk):
    bsheet.paste(f, (i * 20, 0))
save(bsheet, "boss_knight.png")

# ------------------------------------------------------------------ SLIME KING (boss 1)
def boss_slime():
    img = Image.new("RGBA", (28, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    K, G, L, D = c("2a1633"), c("8a4fb5"), c("c39be6"), c("5b2f80")
    gold, goldD = c("ffd23a"), c("d98c10")
    d.ellipse((1, 7, 26, 27), fill=K)
    d.ellipse((2, 8, 25, 26), fill=G)
    for y in range(8, 27):
        for x in range(2, 26):
            if img.getpixel((x, y)) == G and y >= 22:
                img.putpixel((x, y), D)
    d.ellipse((5, 11, 9, 14), fill=L)
    # eyes
    d.rectangle((7, 15, 11, 19), fill=c("ffffff"))
    d.rectangle((16, 15, 20, 19), fill=c("ffffff"))
    d.rectangle((10, 17, 11, 19), fill=K)
    d.rectangle((16, 17, 17, 19), fill=K)
    # angry brows
    d.line((6, 13, 11, 15), fill=K)
    d.line((21, 13, 16, 15), fill=K)
    # mouth
    d.rectangle((9, 22, 18, 23), fill=K)
    for x in (10, 12, 14, 16):
        d.point((x, 22), fill=c("ffffff"))
    # crown
    d.polygon([(8, 10), (8, 3), (11, 6), (14, 1), (17, 6), (20, 3), (20, 10)], fill=gold, outline=K)
    d.rectangle((9, 8, 19, 9), fill=goldD)
    d.point((14, 7), fill=c("e52a3a"))
    return img
save(boss_slime(), "boss_slime.png")

# ------------------------------------------------------------------ EMBER DRAKE (boss 3)
def drake(frame):
    img = Image.new("RGBA", (44, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    K, R, Dk = c("3a0c0c"), c("c8402a"), c("8a2418")
    B, Wg, Y, H = c("f0c070"), c("7a1f2a"), c("ffe04a"), c("e8e0c8")
    if frame == 0:
        wing = [(16, 16), (6, 8), (8, 0), (16, 6), (22, 0), (28, 10), (30, 16)]
    elif frame == 1:
        wing = [(16, 18), (4, 24), (8, 34), (16, 28), (22, 35), (28, 26), (30, 20)]
    else:
        wing = [(14, 16), (10, 14), (20, 11), (31, 14), (33, 19), (20, 23)]
    d.polygon(wing, fill=Wg, outline=K)
    d.line((16, 16, 8, 3) if frame == 0 else (16, 18, 8, 32) if frame == 1 else (14, 16, 30, 14), fill=Dk)
    d.polygon([(2, 30), (12, 22), (16, 28), (8, 34)], fill=R, outline=K)
    d.polygon([(0, 33), (4, 28), (5, 35)], fill=Dk, outline=K)
    d.ellipse((10, 14, 34, 32), fill=R, outline=K)
    d.ellipse((15, 22, 30, 31), fill=B)
    d.rectangle((14, 30, 18, 35), fill=Dk, outline=K)
    d.rectangle((26, 30, 30, 35), fill=Dk, outline=K)
    d.polygon([(28, 20), (32, 10), (38, 12), (34, 24)], fill=R, outline=K)
    d.ellipse((32, 6, 42, 16), fill=R, outline=K)
    d.rectangle((38, 10, 43, 15), fill=R, outline=K)
    d.rectangle((38, 13, 43, 13), fill=K)
    d.rectangle((36, 8, 37, 9), fill=Y)
    d.polygon([(33, 7), (30, 1), (36, 5)], fill=H, outline=K)
    d.point((41, 11), fill=K)
    return img
dsheet = Image.new("RGBA", (44 * 3, 36), (0, 0, 0, 0))
for i in range(3):
    f = drake(i)
    dsheet.paste(f, (i * 44, 0), f)
save(dsheet, "boss_drake.png")

# ------------------------------------------------------------------ FIREBALL
fb = Image.new("RGBA", (16, 8), (0, 0, 0, 0))
for i, (r, ic) in enumerate(((3, 1), (2, 1))):
    d = ImageDraw.Draw(fb)
    ox = i * 8
    d.ellipse((ox + 4 - r - 1, 3 - r - 1 + 1, ox + 4 + r, 3 + r + 1), fill=c("7a2a14"))
    d.ellipse((ox + 4 - r, 3 - r + 1, ox + 3 + r, 3 + r), fill=c("e8702a"))
    d.ellipse((ox + 3, 3, ox + 4, 4), fill=c("ffe04a"))
save(fb, "fireball.png")

# ------------------------------------------------------------------ HEARTS
HP = {"K": c("1c1c28"), "R": c("e0303a"), "W": c("ff9aa0"), "G": c("3a3f4c"), "g": c("575d6c")}
heart = [
    ".KK...KK.",
    "KRRKKKRRK",
    "KRWRRRRRK",
    "KRRRRRRRK",
    ".KRRRRRK.",
    "..KRRRK..",
    "...KRK...",
    "....K....",
]
h_full = from_art(heart, HP, 9)
h_empty = from_art([r.replace("R", "G").replace("W", "g") for r in heart], HP, 9)
hs = Image.new("RGBA", (18, 8), (0, 0, 0, 0))
hs.paste(h_full, (0, 0)); hs.paste(h_empty, (9, 0))
save(hs, "heart.png")

# ------------------------------------------------------------------ GATE (iron bars tile)
g = Image.new("RGBA", (20, 20), c("14161c"))
for x in range(20):
    for y in range(20):
        xm = x % 10
        col = c("14161c")
        if 1 <= xm <= 4:
            col = c("98a6b0") if xm == 1 else (c("3e4954") if xm == 4 else c("5d6b77"))
        if 8 <= y <= 10:
            col = c("98a6b0") if y == 8 else (c("2b303c") if y == 10 else c("5d6b77"))
        g.putpixel((x, y), col)
save(g, "gate.png")

# ------------------------------------------------------------------ CHECKPOINT crystal
def checkpoint(state):
    img = Image.new("RGBA", (20, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # pedestal
    d.rectangle((4, 22, 15, 29), fill=c("5d6b77"), outline=c("1c1c28"))
    d.rectangle((2, 27, 17, 29), fill=c("3e4954"), outline=c("1c1c28"))
    d.rectangle((5, 23, 14, 23), fill=c("98a6b0"))
    if state == 0:
        body, hi, edge = c("3a4a7a"), c("5a6aa0"), c("1c1c28")
    else:
        body, hi, edge = c("4fd8ff"), c("e8fcff"), c("1c5a78")
        halo = Image.new("RGBA", (20, 30), (0, 0, 0, 0))
        hd = ImageDraw.Draw(halo)
        r = 9 if state == 1 else 10
        hd.ellipse((10 - r, 11 - r, 10 + r, 11 + r), fill=(120, 230, 255, 70))
        img.alpha_composite(halo)
        d = ImageDraw.Draw(img)
    d.polygon([(10, 2), (15, 10), (10, 19), (5, 10)], fill=body, outline=edge)
    d.line((10, 4, 7, 10), fill=hi)
    d.point((10, 6), fill=hi)
    return img
cps = Image.new("RGBA", (60, 30), (0, 0, 0, 0))
for i in range(3):
    cps.paste(checkpoint(i), (i * 20, 0))
save(cps, "checkpoint.png")



# ------------------------------------------------------------------ POTION (power-up)
PP = {"K": c("1c1c28"), "B": c("8a5a2a"), "G": c("cfe8f0"), "P": c("e8453c"),
      "L": c("ffb8a8"), "D": c("9a1c2a")}
potion = [
    "....KKKK....",
    "....KBBK....",
    "....KKKK....",
    "....KGGK....",
    "....KGGK....",
    "...KGGGGK...",
    "..KPPPPPPK..",
    ".KPPLPPPPPK.",
    ".KPLLPPPPPK.",
    ".KPLPPPPPDK.",
    ".KPPPPPPPDK.",
    ".KPPPPPPDDK.",
    ".KPPPPPDDDK.",
    "..KPPDDDDK..",
    "...KKKKKK...",
]
save(from_art(potion, PP, 12), "potion.png")

# ------------------------------------------------------------------ DRACULA'S HEART (+1 max heart)
DP = {"K": c("1a0510"), "R": c("a8142a"), "L": c("ff6a80"), "D": c("5a0a1a"),
      "G": c("ffd23a"), "V": c("2a0a30")}
dheart = [
    "................",
    "...KKKK..KKKK...",
    "..KRRRRKGGRRRRK.",
    ".KRLLRRRRRRRRRK.",
    ".KRLRRRRRRRRRDK.",
    ".KRRRRVRRRRRRDK.",
    ".KRRRRRVRRRRDDK.",
    "..KRRRRRVRRRDDK.",
    "..KRRRRRRVRDDDK.",
    "...KRRRRRRDDDK..",
    "....KRRRRDDK....",
    ".....KRRDDK.....",
    "......KRDK......",
    ".......KK.......",
]
dh = from_art(dheart, DP, 16)
dsheet2 = Image.new("RGBA", (40, 20), (0, 0, 0, 0))
for i, r in enumerate((8, 10)):
    fr = Image.new("RGBA", (20, 20), (0, 0, 0, 0))
    hd = ImageDraw.Draw(fr)
    hd.ellipse((10 - r, 10 - r, 10 + r, 10 + r), fill=(150, 60, 220, 70 + 30 * i))
    fr.alpha_composite(dh, (2, 3))
    dsheet2.paste(fr, (i * 20, 0))
save(dsheet2, "dracula_heart.png")



# ------------------------------------------------------------------ ON-SCREEN BUTTONS (touch / mouse)
def button(icon):
    img = Image.new("RGBA", (22, 22), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((1, 1, 20, 20), fill=c("1c1c28"))
    d.rectangle((2, 2, 19, 19), fill=c("5d6b77"))
    d.rectangle((2, 2, 19, 2), fill=c("d6dee3"))
    d.rectangle((2, 2, 2, 19), fill=c("d6dee3"))
    d.rectangle((19, 2, 19, 19), fill=c("3e4954"))
    d.rectangle((2, 19, 19, 19), fill=c("3e4954"))
    d.rectangle((4, 4, 17, 17), fill=c("2b303c"))
    W = c("f4f8fa")
    if icon == "left":
        d.polygon([(5, 11), (11, 6), (11, 9), (16, 9), (16, 13), (11, 13), (11, 16)], fill=W)
    elif icon == "right":
        d.polygon([(16, 11), (10, 6), (10, 9), (5, 9), (5, 13), (10, 13), (10, 16)], fill=W)
    elif icon == "jump":
        d.polygon([(11, 5), (16, 11), (13, 11), (13, 16), (9, 16), (9, 11), (6, 11)], fill=W)
    else:  # run
        d.polygon([(5, 6), (10, 11), (5, 16), (5, 13), (7, 11), (5, 9)], fill=W)
        d.polygon([(11, 6), (16, 11), (11, 16), (11, 13), (13, 11), (11, 9)], fill=W)
    return img

for n in ("left", "right", "jump", "run"):
    save(button(n), "btn_%s.png" % n)



# ================================================================== SHOP / SWORD / MAP ART
import math

# ------------------------------------------------------------------ sword slash (3 frames, faces right)
def slash_frame(a0, a1):
    img = Image.new("RGBA", (28, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = 1.0, 14.0
    def ring(r_out, r_in, col, steps=24):
        pts = []
        for i in range(steps + 1):
            a = math.radians(a0 + (a1 - a0) * i / steps)
            pts.append((cx + r_out * math.cos(a), cy + r_out * math.sin(a)))
        for i in range(steps, -1, -1):
            a = math.radians(a0 + (a1 - a0) * i / steps)
            pts.append((cx + r_in * math.cos(a), cy + r_in * math.sin(a)))
        d.polygon(pts, fill=col)
    ring(26, 12, c("9fc4d8"))
    ring(25, 15, c("dff0f8"))
    ring(24, 19, c("ffffff"))
    return img
slash_angles = [(-75, -25), (-55, 20), (-20, 60)]
ss = Image.new("RGBA", (84, 28), (0, 0, 0, 0))
for i, (a0, a1) in enumerate(slash_angles):
    ss.paste(slash_frame(a0, a1), (i * 28, 0))
save(ss, "slash.png")

# ------------------------------------------------------------------ merchant stall (44x36)
def shop_stall():
    img = Image.new("RGBA", (44, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    wood, woodD, woodL = c("6b4226"), c("442a14"), c("8a5a2a")
    red, cream = c("c0272d"), c("f0e4c8")
    d.rectangle((4, 9, 39, 30), fill=c("241628"))
    d.rectangle((2, 8, 4, 35), fill=wood, outline=woodD)
    d.rectangle((39, 8, 41, 35), fill=wood, outline=woodD)
    # merchant
    robe, robeD = c("5a3a8a"), c("3a2460")
    d.polygon([(14, 31), (17, 19), (26, 19), (29, 31)], fill=robe, outline=robeD)
    d.ellipse((17, 10, 26, 20), fill=robeD)
    d.rectangle((19, 14, 24, 18), fill=c("120a1a"))
    d.point((20, 16), fill=c("ffd23a")); d.point((23, 16), fill=c("ffd23a"))
    # awning
    for i in range(0, 44, 4):
        col = red if (i // 4) % 2 == 0 else cream
        d.rectangle((i, 2, i + 3, 8), fill=col)
        d.ellipse((i, 6, i + 3, 10), fill=col)
    d.rectangle((0, 1, 43, 1), fill=woodD)
    # counter
    d.rectangle((2, 26, 41, 35), fill=wood, outline=woodD)
    d.line((3, 30, 40, 30), fill=woodD)
    d.line((3, 27, 40, 27), fill=woodL)
    # goods
    d.rectangle((7, 22, 9, 25), fill=c("e8453c")); d.point((8, 21), fill=cream)
    d.rectangle((12, 22, 14, 25), fill=c("4fd86a")); d.point((13, 21), fill=cream)
    d.line((27, 24, 35, 21), fill=c("cfd8dc"), width=1)
    d.rectangle((25, 23, 27, 25), fill=c("ffd23a"))
    d.rectangle((36, 22, 39, 25), fill=c("ffd23a"), outline=c("a8780a"))
    return img
save(shop_stall(), "shop.png")

# ------------------------------------------------------------------ shop icons (8 x 16x16)
def icon_sword():
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.line((4, 12, 13, 3), fill=c("1c1c28"), width=4)
    d.line((4, 12, 13, 3), fill=c("dfe8ee"), width=2)
    d.line((2, 8, 8, 14), fill=c("1c1c28"), width=3)
    d.line((3, 9, 7, 13), fill=c("ffd23a"), width=1)
    d.rectangle((1, 13, 3, 15), fill=c("a8780a"))
    return im
def icon_armor():
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(3, 2), (6, 1), (10, 1), (13, 2), (14, 7), (11, 14), (5, 14), (2, 7)], fill=c("98a6b0"), outline=c("1c1c28"))
    d.polygon([(6, 3), (10, 3), (11, 8), (8, 12), (5, 8)], fill=c("d6dee3"))
    d.rectangle((7, 5, 8, 8), fill=c("c0272d"))
    return im
def icon_boots():
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(6, 3), (10, 3), (10, 9), (15, 11), (15, 14), (5, 14), (5, 9)], fill=c("8a5a2a"), outline=c("1c1c28"))
    d.rectangle((5, 12, 14, 13), fill=c("442a14"))
    for (x, y) in ((1, 4), (2, 3), (3, 4), (1, 6), (2, 5), (3, 6), (2, 7)):
        d.point((x, y), fill=c("f4f8fa"))
    return im
def icon_crystal():
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(8, 1), (13, 6), (8, 15), (3, 6)], fill=c("d8283a"), outline=c("3a0a14"))
    d.polygon([(8, 2), (11, 6), (8, 6)], fill=c("ff7a8a"))
    d.line((3, 6, 13, 6), fill=c("3a0a14"))
    return im
def icon_flask(col_main, col_light, col_dark):
    PPx = {"K": c("1c1c28"), "B": c("8a5a2a"), "G": c("cfe8f0"), "P": col_main, "L": col_light, "D": col_dark}
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    im.paste(from_art(potion, PPx, 12), (2, 0))
    return im
def icon_magnet():
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle((2, 1, 13, 14), fill=c("1c1c28"))
    d.rectangle((3, 2, 12, 13), fill=c("d8283a"))
    d.rectangle((6, 1, 9, 9), fill=(0, 0, 0, 0))
    for y in range(0, 10):
        for x in range(6, 10):
            im.putpixel((x, y + 1 if y + 1 < 16 else 15), (0, 0, 0, 0))
    d.rectangle((2, 1, 5, 4), fill=c("dfe8ee"), outline=c("1c1c28"))
    d.rectangle((10, 1, 13, 4), fill=c("dfe8ee"), outline=c("1c1c28"))
    d.rectangle((6, 11, 9, 13), fill=c("d8283a"))
    return im
def icon_repair():
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.line((3, 14, 10, 7), fill=c("1c1c28"), width=4)
    d.line((3, 14, 10, 7), fill=c("8a5a2a"), width=2)
    d.rectangle((8, 2, 14, 8), fill=c("1c1c28"))
    d.rectangle((9, 3, 13, 7), fill=c("b8c4cc"))
    d.rectangle((9, 3, 13, 3), fill=c("f4f8fa"))
    return im
icons = [icon_sword(), icon_armor(), icon_boots(), icon_crystal(),
         icon_flask(c("4fd86a"), c("b8ffc0"), c("1f8a3a")), icon_flask(c("e8453c"), c("ffb8a8"), c("9a1c2a")),
         icon_magnet(), icon_repair()]
sheet_i = Image.new("RGBA", (16 * len(icons), 16), (0, 0, 0, 0))
for i, ic in enumerate(icons):
    sheet_i.paste(ic, (i * 16, 0), ic)
save(sheet_i, "shop_icons.png")

# ------------------------------------------------------------------ armor pip (HUD)
def armor_pip(full):
    im = Image.new("RGBA", (9, 10), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    body, hi = (c("6aa0e0"), c("bfe0ff")) if full else (c("3a3f4c"), c("575d6c"))
    d.polygon([(1, 0), (7, 0), (8, 2), (7, 6), (4, 9), (1, 6), (0, 2)], fill=body, outline=c("1c1c28"))
    d.line((2, 1, 2, 4), fill=hi)
    d.line((4, 2, 4, 7), fill=hi if full else c("3a3f4c"))
    return im
ap = Image.new("RGBA", (18, 10), (0, 0, 0, 0))
ap.paste(armor_pip(True), (0, 0)); ap.paste(armor_pip(False), (9, 0))
save(ap, "armor_pip.png")

# ------------------------------------------------------------------ extra touch buttons
def btn_base():
    img = Image.new("RGBA", (22, 22), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((1, 1, 20, 20), fill=c("1c1c28"))
    d.rectangle((2, 2, 19, 19), fill=c("5d6b77"))
    d.rectangle((2, 2, 19, 2), fill=c("d6dee3")); d.rectangle((2, 2, 2, 19), fill=c("d6dee3"))
    d.rectangle((19, 2, 19, 19), fill=c("3e4954")); d.rectangle((2, 19, 19, 19), fill=c("3e4954"))
    d.rectangle((4, 4, 17, 17), fill=c("2b303c"))
    return img, d
im, d = btn_base()
W = c("f4f8fa")
d.line((6, 16, 15, 7), fill=W, width=3)
d.line((5, 11, 10, 16), fill=c("ffd23a"), width=2)
d.rectangle((4, 15, 6, 17), fill=c("ffd23a"))
save(im, "btn_attack.png")
im, d = btn_base()
for r in ((7, 6, 8, 16), (7, 6, 15, 7), (7, 10, 13, 11), (7, 15, 15, 16)):
    d.rectangle(r, fill=c("ffd23a"))
save(im, "btn_interact.png")

# ------------------------------------------------------------------ WORLD MAP (480x270)
import random
import numpy as np

PLACES_N = [(55, 150), (145, 115), (250, 150), (340, 95), (420, 55)]
ROUTES_N = [
    [(55, 150), (85, 142), (115, 125), (145, 115)],
    [(145, 115), (175, 102), (205, 120), (225, 145), (250, 150)],
    [(250, 150), (280, 160), (310, 135), (325, 110), (340, 95)],
    [(340, 95), (360, 85), (385, 87), (405, 70), (420, 55)],
]

def world_map():
    W_, H_ = 480, 270
    rnd = random.Random(5)
    yy, xx = np.mgrid[0:H_, 0:W_]
    d2 = ((xx - W_ / 2) / (W_ / 2)) ** 2 + ((yy - H_ / 2) / (H_ / 2)) ** 2
    base = np.array(c("dcca9f")[:3], dtype=float)
    arr = np.zeros((H_, W_, 3))
    for k in range(3):
        arr[..., k] = base[k] * (1 - 0.30 * d2 ** 1.2)
    noise = np.random.default_rng(3).normal(0, 4, (H_, W_))
    arr += noise[..., None]
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img)
    ink, inkD = c("6b3a1f"), c("3a2410")
    # river
    river = [(0, 175), (40, 168), (90, 172), (130, 160), (170, 168), (215, 180), (260, 188), (300, 178), (345, 182), (400, 172), (480, 176)]
    d.line(river, fill=c("4a7aa8"), width=7)
    d.line(river, fill=c("7fb0d6"), width=4)
    # lake
    d.ellipse((380, 112, 440, 140), fill=c("4a7aa8")); d.ellipse((383, 115, 437, 137), fill=c("7fb0d6"))
    # mountains
    def mountain(x, y, w, h):
        d.polygon([(x, y), (x + w // 2, y - h), (x + w, y)], fill=c("a8845a"), outline=inkD)
        d.polygon([(x + w // 2, y - h), (x + w, y), (x + w // 2 + 1, y)], fill=c("8a6a44"))
        d.polygon([(x + w // 2 - 3, y - h + 4), (x + w // 2, y - h), (x + w // 2 + 3, y - h + 4)], fill=c("f4f8fa"))
    for (x, y, w, h) in [(8, 70, 30, 24), (30, 58, 34, 30), (62, 72, 28, 20), (180, 48, 30, 24), (208, 40, 36, 30),
                         (238, 52, 26, 20), (440, 112, 30, 24), (300, 36, 28, 22), (140, 60, 24, 18)]:
        mountain(x, y, w, h)
    # forests
    def pine(x, y):
        d.polygon([(x, y), (x + 3, y - 8), (x + 6, y)], fill=c("3a6a3a"), outline=c("1f3a22"))
        d.rectangle((x + 2, y, x + 3, y + 2), fill=ink)
    for _ in range(60):
        x, y = rnd.randrange(20, 460), rnd.randrange(100, 160)
        if any(abs(x - px) < 18 and abs(y - py) < 14 for px, py in PLACES_N):
            continue
        if 160 < y or abs(y - 175) < 10:
            continue
        if 372 < x < 448 and 100 < y < 148:
            continue
        # keep off the route
        near = False
        for seg in ROUTES_N:
            for (rx, ry) in seg:
                if abs(x - rx) < 12 and abs(y - ry) < 10:
                    near = True
        if not near:
            pine(x, y)
    # dotted route
    for seg in ROUTES_N:
        for i in range(len(seg) - 1):
            (x0, y0), (x1, y1) = seg[i], seg[i + 1]
            n = int(math.hypot(x1 - x0, y1 - y0) / 3.5)
            for k in range(n + 1):
                t = k / max(n, 1)
                x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                d.rectangle((x, y, x + 1, y + 1), fill=ink)
    # place illustrations (drawn above each node)
    def icon_gate(x, y):
        d.rectangle((x - 6, y - 14, x + 6, y - 2), fill=c("8a8f98"), outline=inkD)
        d.rectangle((x - 3, y - 9, x + 3, y - 2), fill=inkD)
        for i in (-6, -2, 2, 6): d.rectangle((x + i - 1, y - 17, x + i, y - 14), fill=c("8a8f98"), outline=inkD)
    def icon_sewer(x, y):
        d.ellipse((x - 8, y - 14, x + 8, y - 2), fill=c("5a4a6a"), outline=inkD)
        d.ellipse((x - 5, y - 11, x + 5, y - 4), fill=c("241628"))
        d.rectangle((x - 5, y - 8, x + 5, y - 7), fill=c("7a8a98"))
        d.ellipse((x - 3, y - 6, x + 3, y - 2), fill=c("8a52b8"))
    def icon_tower(x, y):
        d.rectangle((x - 5, y - 18, x + 5, y - 2), fill=c("3a3a4a"), outline=inkD)
        d.polygon([(x - 6, y - 18), (x, y - 25), (x + 6, y - 18)], fill=c("241628"), outline=inkD)
        d.rectangle((x - 1, y - 14, x + 1, y - 10), fill=c("ff3030"))
    def icon_keep(x, y):
        d.rectangle((x - 9, y - 14, x + 9, y - 2), fill=c("7a5a4a"), outline=inkD)
        d.rectangle((x - 9, y - 18, x - 5, y - 14), fill=c("7a5a4a"), outline=inkD)
        d.rectangle((x + 5, y - 18, x + 9, y - 14), fill=c("7a5a4a"), outline=inkD)
        d.polygon([(x - 3, y - 14), (x, y - 22), (x + 3, y - 14)], fill=c("e8702a"), outline=c("7a2a14"))
    def icon_castle(x, y):
        d.rectangle((x - 10, y - 12, x + 10, y - 2), fill=c("aab4bc"), outline=inkD)
        for dx in (-10, -3, 4):
            d.rectangle((x + dx, y - 20, x + dx + 5, y - 12), fill=c("aab4bc"), outline=inkD)
        d.line((x, y - 20, x, y - 27), fill=inkD)
        d.polygon([(x, y - 27), (x + 7, y - 25), (x, y - 22)], fill=c("c0272d"))
    for (px, py), fn in zip(PLACES_N, (icon_gate, icon_sewer, icon_tower, icon_keep, icon_castle)):
        fn(px, py - 8)
    # compass
    cx, cy = 28, 28
    d.ellipse((cx - 11, cy - 11, cx + 11, cy + 11), outline=ink)
    d.polygon([(cx, cy - 13), (cx + 3, cy), (cx, cy + 13), (cx - 3, cy)], fill=c("c0272d"), outline=inkD)
    d.polygon([(cx - 13, cy), (cx, cy - 3), (cx + 13, cy), (cx, cy + 3)], fill=c("e8d9b0"), outline=inkD)
    # frame
    d.rectangle((2, 2, W_ - 3, H_ - 3), outline=inkD)
    d.rectangle((5, 5, W_ - 6, H_ - 6), outline=ink)
    return img

save(world_map(), "map.png")



# ================================================================== V3: ENEMY VARIANTS, HAZARDS, NPCs, FINAL BOSS
def slime_recolor(pal):
    return from_art(slime, pal, 16)

# armored slime
pal_a = {"K": c("141a28"), "G": c("6b7a9a"), "L": c("aebcd8"), "D": c("3f4b69"), "W": c("ffffff")}
img = slime_recolor(pal_a); d = ImageDraw.Draw(img)
d.polygon([(3, 8), (4, 4), (8, 1), (12, 4), (13, 8)], fill=c("98a6b0"), outline=c("1c1c28"))
d.rectangle((5, 6, 11, 7), fill=c("1c1c28"))
d.line((8, 1, 8, 4), fill=c("d6dee3"))
d.rectangle((7, 0, 9, 1), fill=c("c0272d"))
save(img, "slime_armor.png")

# spiky slime (cannot be stomped)
pal_s = {"K": c("2a0a08"), "G": c("c0392b"), "L": c("ee7a62"), "D": c("7a1f16"), "W": c("ffffff")}
img = slime_recolor(pal_s); d = ImageDraw.Draw(img)
for x in (3, 7, 11):
    d.polygon([(x, 5), (x + 2, 0), (x + 4, 5)], fill=c("fff0c8"), outline=c("2a0a08"))
d.line((3, 8, 6, 9), fill=c("2a0a08")); d.line((12, 8, 9, 9), fill=c("2a0a08"))
save(img, "slime_spike.png")

# gold slime (runs away, big reward)
pal_g = {"K": c("5a3a0a"), "G": c("e8b830"), "L": c("fff2a8"), "D": c("b87a14"), "W": c("ffffff")}
img = slime_recolor(pal_g)
img.putpixel((2, 5), c("ffffff")); img.putpixel((14, 7), c("ffffff")); img.putpixel((13, 6), c("fff2a8"))
save(img, "slime_gold.png")

# bat (2 frames)
def bat(f):
    im = Image.new("RGBA", (14, 10), (0, 0, 0, 0)); dd = ImageDraw.Draw(im)
    wing, wingD, body = c("5a3a7a"), c("2a1a3a"), c("2a1a3a")
    if f == 0:
        dd.polygon([(5, 5), (0, 0), (2, 5), (4, 7)], fill=wing, outline=wingD)
        dd.polygon([(8, 5), (13, 0), (11, 5), (9, 7)], fill=wing, outline=wingD)
    else:
        dd.polygon([(5, 5), (0, 8), (3, 9), (4, 7)], fill=wing, outline=wingD)
        dd.polygon([(8, 5), (13, 8), (10, 9), (9, 7)], fill=wing, outline=wingD)
    dd.ellipse((4, 3, 9, 8), fill=body, outline=c("120a1c"))
    dd.point((5, 2), fill=body); dd.point((8, 2), fill=body)
    dd.point((5, 5), fill=c("ff3030")); dd.point((8, 5), fill=c("ff3030"))
    return im
bs = Image.new("RGBA", (28, 10), (0, 0, 0, 0))
bs.paste(bat(0), (0, 0)); bs.paste(bat(1), (14, 0))
save(bs, "bat.png")

# purple fireball (final boss orbs)
fbp = Image.open(os.path.join(OUT, "fireball.png")).convert("RGBA")
mp = {c("e8702a"): c("a050f0"), c("ffe04a"): c("f0d8ff"), c("7a2a14"): c("3a1a5a")}
px_ = fbp.load()
for yy in range(fbp.height):
    for xx in range(fbp.width):
        if px_[xx, yy] in mp:
            px_[xx, yy] = mp[px_[xx, yy]]
save(fbp, "fireball_purple.png")

# treasure chest (closed / open)
def chest(is_open):
    im = Image.new("RGBA", (16, 14), (0, 0, 0, 0)); dd = ImageDraw.Draw(im)
    wood, woodD, gold, dark = c("8a5a2a"), c("5a3a18"), c("ffd23a"), c("1c1c28")
    dd.rectangle((1, 6, 14, 13), fill=wood, outline=dark)
    dd.line((2, 9, 13, 9), fill=woodD)
    if not is_open:
        dd.rectangle((1, 2, 14, 6), fill=woodD, outline=dark)
        dd.rectangle((2, 3, 13, 3), fill=wood)
        dd.rectangle((7, 5, 8, 8), fill=gold, outline=dark)
    else:
        dd.rectangle((1, 0, 14, 2), fill=woodD, outline=dark)
        dd.rectangle((2, 6, 13, 8), fill=c("fff2a8"))
        for (x, y) in ((3, 5), (6, 4), (9, 5), (12, 4), (5, 6), (10, 6)):
            dd.point((x, y), fill=gold)
    dd.rectangle((4, 6, 5, 13), fill=gold); dd.rectangle((10, 6, 11, 13), fill=gold)
    return im
cs_ = Image.new("RGBA", (32, 14), (0, 0, 0, 0))
cs_.paste(chest(False), (0, 0)); cs_.paste(chest(True), (16, 0))
save(cs_, "chest.png")

# wounded soldier NPC (20x20)
img = Image.new("RGBA", (20, 20), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
K_ = c("1c1c28")
d.polygon([(3, 8), (9, 6), (10, 19), (2, 19)], fill=c("7a1f26"), outline=K_)          # tattered cape
d.polygon([(7, 9), (14, 9), (15, 18), (6, 18)], fill=c("8a96a0"), outline=K_)          # torso
d.rectangle((9, 12, 12, 14), fill=c("7a1118"))                                        # blood
d.rectangle((13, 16, 19, 18), fill=c("8a96a0"), outline=K_)                           # leg
d.ellipse((6, 1, 14, 9), fill=c("98a6b0"), outline=K_)                                # helmet
d.rectangle((8, 5, 13, 6), fill=K_)
d.line((7, 3, 9, 5), fill=c("5d6b77"))                                                # dent
d.rectangle((6, 7, 14, 8), fill=c("e8e0d0"))                                          # bandage
d.polygon([(0, 10), (4, 9), (4, 17), (1, 16)], fill=c("3e4954"), outline=K_)          # dropped shield
save(img, "npc_soldier.png")

# ghost of the old king (24x32, translucent)
img = Image.new("RGBA", (24, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
d.polygon([(6, 14), (18, 14), (21, 28), (16, 25), (12, 31), (8, 25), (3, 28)], fill=(170, 205, 245, 150))
d.polygon([(8, 14), (16, 14), (17, 24), (12, 27), (7, 24)], fill=(205, 228, 255, 150))
d.ellipse((8, 5, 16, 15), fill=(215, 236, 255, 210))
d.rectangle((10, 9, 11, 11), fill=(40, 60, 100, 255)); d.rectangle((13, 9, 14, 11), fill=(40, 60, 100, 255))
d.line((10, 13, 14, 13), fill=(60, 80, 120, 255))
d.polygon([(7, 6), (7, 1), (10, 4), (12, 0), (14, 4), (17, 1), (17, 6)], fill=(255, 224, 120, 235), outline=(200, 150, 40, 255))
d.point((12, 3), fill=(220, 40, 60, 255))
for yy in range(20, 32):
    for xx in range(24):
        r, g, b, a = img.getpixel((xx, yy))
        if a:
            img.putpixel((xx, yy), (r, g, b, int(a * max(0.0, 1.0 - (yy - 20) / 12.0))))
save(img, "npc_ghost.png")

# fire column (3 frames, 14x40)
def flame(tipx, w2):
    im = Image.new("RGBA", (14, 40), (0, 0, 0, 0)); dd = ImageDraw.Draw(im)
    dd.polygon([(1, 39), (2, 28), (3, 18), (6 + tipx, 0), (10, 18), (11, 28), (12, 39)], fill=c("e8452a"))
    dd.polygon([(3, 39), (4, 28), (5, 18), (7 + tipx, 6), (9 - w2, 18), (10, 28), (10, 39)], fill=c("ff9a2a"))
    dd.polygon([(5, 39), (5, 30), (7 + tipx // 2, 16), (8, 30), (9, 39)], fill=c("ffe04a"))
    dd.polygon([(6, 39), (6, 33), (7, 26), (8, 33), (8, 39)], fill=c("ffffff"))
    return im
fs = Image.new("RGBA", (42, 40), (0, 0, 0, 0))
for i, (tx, w2) in enumerate(((0, 0), (-2, 1), (2, 0))):
    fs.paste(flame(tx, w2), (i * 14, 0))
save(fs, "fire.png")

# floor vent
img = Image.new("RGBA", (16, 6), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
d.rectangle((0, 1, 15, 5), fill=c("5d6b77"), outline=K_)
for x in (3, 6, 9, 12):
    d.rectangle((x, 2, x + 1, 4), fill=c("2b303c"))
save(img, "vent.png")

# tendril (final boss)
img = Image.new("RGBA", (12, 44), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
d.polygon([(0, 43), (3, 20), (5, 2), (6, 0), (7, 2), (9, 20), (12, 43)], fill=c("4a1e6e"), outline=c("140822"))
d.line((6, 4, 6, 40), fill=c("8a4fb5")); d.line((4, 20, 3, 38), fill=c("6a3a9a"))
for (x, y) in ((2, 30), (9, 26), (4, 14)):
    d.point((x, y), fill=c("c39be6"))
save(img, "tendril.png")

# shockwave (2 frames 20x16)
def wave_(f):
    im = Image.new("RGBA", (20, 16), (0, 0, 0, 0)); dd = ImageDraw.Draw(im)
    dd.polygon([(0, 15), (4, 8 - f), (10, 0), (15, 7 + f), (19, 15)], fill=c("7a3ab0"), outline=c("1a0a2a"))
    dd.polygon([(4, 15), (8, 9), (11, 4), (14, 10), (16, 15)], fill=c("c39be6"))
    return im
ws = Image.new("RGBA", (40, 16), (0, 0, 0, 0))
ws.paste(wave_(0), (0, 0)); ws.paste(wave_(1), (20, 0))
save(ws, "shockwave.png")

# ------------------------------------------------------------------ THE HOLLOW KING (3 frames, 64x80)
def king(frame):
    im = Image.new("RGBA", (64, 80), (0, 0, 0, 0)); dd = ImageDraw.Draw(im)
    K, robe, robeL, robeD = c("120a1c"), c("2a1a40"), c("3e2a5c"), c("1c1030")
    cape, bone, boneD = c("4a0f20"), c("e8e0d0"), c("b8ae9a")
    goo, gooD, gold, red = c("8a4fb5"), c("5b2f80"), c("ffd23a"), c("ff2030")
    dd.polygon([(10, 30), (54, 30), (63, 78), (1, 78)], fill=cape, outline=K)
    dd.polygon([(14, 30), (50, 30), (56, 79), (8, 79)], fill=robe, outline=K)
    for x in range(8, 57, 6):
        dd.polygon([(x, 79), (x + 3, 73), (x + 6, 79)], fill=K)
    for x in (20, 28, 36, 44):
        dd.line((x, 36, x + (x - 32) // 4, 76), fill=robeD)
    dd.line((24, 34, 18, 74), fill=robeL); dd.line((40, 34, 46, 74), fill=robeL)
    dd.polygon([(25, 32), (39, 32), (37, 52), (27, 52)], fill=K)
    for y in (35, 39, 43, 47):
        dd.line((27, y, 37, y), fill=bone)
    dd.line((32, 32, 32, 52), fill=boneD)
    for (x, y, r) in ((16, 40, 3), (48, 46, 4), (22, 66, 3), (42, 70, 4), (32, 60, 3)):
        dd.ellipse((x - r, y - r, x + r, y + r), fill=goo, outline=gooD)
    for x in (14, 30, 46):
        dd.polygon([(x, 74), (x + 3, 74), (x + 1, 79)], fill=goo)
    steel, steelL = c("3a3a4a"), c("5a5a6a")
    dd.polygon([(8, 28), (22, 26), (22, 36), (10, 38)], fill=steel, outline=K)
    dd.polygon([(56, 28), (42, 26), (42, 36), (54, 38)], fill=steel, outline=K)
    dd.polygon([(8, 28), (4, 19), (13, 27)], fill=steelL, outline=K)
    dd.polygon([(56, 28), (60, 19), (51, 27)], fill=steelL, outline=K)
    if frame == 2:
        dd.line((10, 32, 2, 18), fill=bone, width=3); dd.line((54, 32, 62, 18), fill=bone, width=3)
        for (x, y) in ((0, 14), (2, 13), (4, 15)):
            dd.line((x, y, x + 1, y + 5), fill=bone)
        for (x, y) in ((58, 15), (60, 13), (62, 14)):
            dd.line((x, y, x - 1, y + 5), fill=bone)
    else:
        dd.line((10, 34, 6, 58), fill=bone, width=3); dd.line((54, 34, 58, 58), fill=bone, width=3)
        for (x, y) in ((3, 58), (6, 60), (9, 58)):
            dd.line((x, y, x, y + 5), fill=bone)
        for (x, y) in ((55, 58), (58, 60), (61, 58)):
            dd.line((x, y, x, y + 5), fill=bone)
    hy = 1 if frame == 1 else 0
    dd.ellipse((21, 7 + hy, 43, 29 + hy), fill=bone, outline=K)
    dd.ellipse((23, 9 + hy, 33, 19 + hy), fill=c("f4efe4"))
    for ex in (26, 35):
        dd.ellipse((ex - 3, 14 + hy, ex + 3, 21 + hy), fill=K)
        dd.rectangle((ex - 1, 16 + hy, ex, 18 + hy), fill=red)
        dd.point((ex - 2, 15 + hy), fill=c("ff8090"))
    dd.polygon([(31, 21 + hy), (33, 21 + hy), (32, 24 + hy)], fill=K)
    if frame == 2:
        dd.rectangle((26, 25 + hy, 38, 30 + hy), fill=K)
        for x in range(27, 38, 3):
            dd.line((x, 25 + hy, x, 27 + hy), fill=bone)
    else:
        dd.rectangle((26, 25 + hy, 38, 28 + hy), fill=K)
        for x in range(27, 38, 2):
            dd.line((x, 25 + hy, x, 28 + hy), fill=bone)
    dd.polygon([(20, 9 + hy), (20, 3 + hy), (26, 7 + hy), (32, 1 + hy), (38, 7 + hy), (44, 3 + hy), (44, 9 + hy)], fill=gold, outline=c("5a3a0a"))
    dd.point((32, 5 + hy), fill=red); dd.point((24, 7 + hy), fill=c("4fd8ff")); dd.point((40, 7 + hy), fill=c("4fd8ff"))
    dd.line((28, 2 + hy, 29, 6 + hy), fill=c("5a3a0a"))
    return im
ks = Image.new("RGBA", (192, 80), (0, 0, 0, 0))
for i in range(3):
    ks.paste(king(i), (i * 64, 0))
save(ks, "boss_king.png")

# ------------------------------------------------------------------ ROYAL TOWER (end of the road)
img = Image.new("RGBA", (48, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
stone, stoneD = c("8a94a0"), c("5d6b77")
d.rectangle((6, 14, 41, 63), fill=stone, outline=K_)
for y in range(18, 63, 6):
    d.line((7, y, 40, y), fill=stoneD)
    for x in range(10 + (y // 6 % 2) * 5, 40, 10):
        d.line((x, y, x, y + 5), fill=stoneD)
for x in range(6, 42, 8):
    d.rectangle((x, 8, x + 4, 14), fill=stone, outline=K_)
d.rectangle((17, 40, 30, 63), fill=c("ffd678"), outline=K_)
d.ellipse((17, 33, 30, 47), fill=c("ffd678"), outline=K_)
d.rectangle((18, 41, 29, 63), fill=c("fff0b0"))
d.rectangle((10, 24, 12, 30), fill=c("ffd678"), outline=K_); d.rectangle((35, 24, 37, 30), fill=c("ffd678"), outline=K_)
d.line((24, 0, 24, 8), fill=K_)
d.polygon([(24, 0), (33, 2), (24, 5)], fill=c("c0272d"))
save(img, "tower.png")

# ------------------------------------------------------------------ 6-PLACE WORLD MAP (replaces the 5-place one)
PLACES_N = [(50, 150), (120, 118), (200, 150), (275, 115), (350, 85), (425, 52)]
ROUTES_N = [
    [(50, 150), (75, 143), (100, 130), (120, 118)],
    [(120, 118), (145, 106), (170, 125), (185, 142), (200, 150)],
    [(200, 150), (228, 158), (250, 135), (262, 122), (275, 115)],
    [(275, 115), (300, 105), (325, 108), (338, 96), (350, 85)],
    [(350, 85), (372, 75), (395, 78), (412, 64), (425, 52)],
]
_src = open(__file__).read()
_start = _src.index("def world_map():")
_end = _src.index('save(world_map(), "map.png")')
_fn = _src[_start:_end]
_fn = _fn.replace("    for (px, py), fn in zip(PLACES_N, (icon_gate, icon_sewer, icon_tower, icon_keep, icon_castle)):",
"""    def icon_throne(x, y):
        d.rectangle((x - 9, y - 13, x + 9, y - 2), fill=c("3a2a4a"), outline=inkD)
        d.polygon([(x - 6, y - 13), (x - 6, y - 19), (x - 3, y - 16), (x, y - 21), (x + 3, y - 16), (x + 6, y - 19), (x + 6, y - 13)], fill=c("ffd23a"), outline=inkD)
        d.rectangle((x - 2, y - 9, x + 2, y - 2), fill=c("120a1c"))
        d.point((x - 4, y - 8), fill=c("ff3030")); d.point((x + 4, y - 8), fill=c("ff3030"))
    for (px, py), fn in zip(PLACES_N, (icon_gate, icon_sewer, icon_tower, icon_keep, icon_throne, icon_castle)):""")
exec(_fn)
save(world_map(), "map.png")
print("assets written to", os.path.abspath(OUT))
