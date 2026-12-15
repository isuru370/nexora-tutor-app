# Phone mockups for the Play Store: python3 screenshots/mockup.py screenshots/out screenshots/play
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SRC = sys.argv[1]; OUT = sys.argv[2]
F = '/opt/flutter/bin/cache/artifacts/material_fonts/'
W, H = 1080, 1920
NAVY_DEEP, NAVY, TEAL, CYAN = (11, 34, 54), (19, 51, 76), (27, 86, 114), (54, 195, 215)

shots = [
    ('1-dashboard', 'Your classes at a glance', "Students, today's classes and income"),
    ('3-attendance', 'Scan the card. Done.', 'Attendance and fee status at once'),
    ('4-class-fees', 'Collect fees in seconds', 'Many classes, one receipt'),
    ('2-dashboard-money', 'See who came but did not pay', 'Attendance and fees due, every day'),
    ('5-report', 'Monthly class reports', 'Share as PDF or Excel'),
    ('6-students', 'All your students', "Search by name, card or parent's number"),
    ('7-student', 'Every detail in one place', 'Add to class, pay fees, admission'),
    ('8-schedule', 'Your week of classes', 'Add extra days or cancel a class'),
]

def font(w, size): return ImageFont.truetype(F + f'Roboto-{w}.ttf', size)

def background():
    bg = Image.new('RGB', (W, H))
    d = ImageDraw.Draw(bg)
    for y in range(H):
        t = y / H
        c = tuple(int(NAVY_DEEP[i] * (1 - t) + TEAL[i] * t) for i in range(3))
        d.line([(0, y), (W, y)], fill=c)
    # soft cyan glow, drawn small and scaled up
    g = Image.new('L', (W // 4, H // 4), 0)
    ImageDraw.Draw(g).ellipse([150, 60, 330, 240], fill=120)
    g = g.filter(ImageFilter.GaussianBlur(40)).resize((W, H))
    bg = Image.composite(Image.new('RGB', (W, H), CYAN), bg, g.point(lambda v: v * 0.45))
    return bg

def rounded_mask(size, r, ss=4):
    m = Image.new('L', (size[0] * ss, size[1] * ss), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] * ss - 1, size[1] * ss - 1], r * ss, fill=255)
    return m.resize(size, Image.LANCZOS)

def status_bar(screen):
    # The status bar sits above the app (the bottom 64 px go off the screen)
    full = Image.new('RGB', (1080, 1920), NAVY)
    full.paste(screen.crop((0, 0, 1080, 1920 - 64)), (0, 64))
    screen = full
    d = ImageDraw.Draw(screen)
    d.rectangle([0, 0, 1080, 64], fill=NAVY)
    d.text((48, 14), '9:41', font=font('Medium', 36), fill='white')
    # wifi, signal, battery
    x = 1080 - 60
    d.rounded_rectangle([x - 52, 22, x, 46], 6, outline='white', width=3)
    d.rectangle([x - 47, 27, x - 12, 41], fill='white')
    d.rectangle([x + 2, 29, x + 6, 39], fill='white')
    x -= 80
    for i, h in enumerate([10, 16, 22, 28]):
        d.rectangle([x + i * 9, 48 - h, x + i * 9 + 5, 48], fill='white')
    x -= 60
    d.pieslice([x - 26, 16, x + 26, 68], 225, 315, fill='white')
    return screen

def camera(screen):
    # The camera preview is empty in tests: a dark preview with a card in the frame
    d = ImageDraw.Draw(screen)
    d.rectangle([0, 154, 1080, 868], fill=(16, 24, 32))
    card = Image.new('RGB', (420, 270), (245, 248, 250))
    cd = ImageDraw.Draw(card)
    cd.rectangle([0, 0, 420, 60], fill=NAVY)
    cd.text((20, 14), 'SUCCESS ACADEMY', font=font('Bold', 28), fill='white')
    cd.rounded_rectangle([20, 80, 110, 190], 10, fill=(207, 244, 249))
    cd.text((130, 90), 'H. Abeysekara', font=font('Bold', 26), fill=NAVY)
    cd.text((130, 128), 'SA016', font=font('Medium', 24), fill=(91, 116, 137))
    import random
    random.seed(4)
    q = 9
    for i in range(10):
        for j in range(10):
            if random.random() < 0.5 or (i < 3 and j < 3) or (i < 3 and j > 6) or (i > 6 and j < 3):
                cd.rectangle([300 + i * q, 150 + j * q, 300 + i * q + q - 1, 150 + j * q + q - 1], fill=NAVY_DEEP)
    card = card.rotate(-6, resample=Image.BICUBIC, expand=True, fillcolor=(16, 24, 32))
    screen.paste(card, (540 - card.width // 2, 512 - card.height // 2))
    ss = 3
    fr = Image.new('L', (560 * ss, 560 * ss), 0)
    ImageDraw.Draw(fr).rounded_rectangle([0, 0, 560 * ss - 1, 560 * ss - 1], 44 * ss, outline=255, width=9 * ss)
    fr = fr.resize((560, 560), Image.LANCZOS)
    screen.paste(Image.new('RGB', (560, 560), CYAN), (260, 232), fr)
    return screen

def phone(screen):
    sw, sh = 800, int(800 * 1920 / 1080)          # screen on the canvas
    bez = 22
    pw, ph = sw + bez * 2, sh + bez * 2
    body = Image.new('RGBA', (pw, ph), (0, 0, 0, 0))
    body.paste(Image.new('RGBA', (pw, ph), (18, 20, 24, 255)), (0, 0), rounded_mask((pw, ph), 86))
    inner = screen.resize((sw, sh), Image.LANCZOS).convert('RGBA')
    body.paste(inner, (bez, bez), rounded_mask((sw, sh), 66))
    d = ImageDraw.Draw(body)
    cx = pw // 2
    d.ellipse([cx - 13, bez + 14, cx + 13, bez + 40], fill=(8, 8, 10))
    # side buttons
    return body, pw, ph

def main():
    bg0 = background()
    for i, (name, title, sub) in enumerate(shots, 1):
        bg = bg0.copy()
        screen = Image.open(f'{SRC}/{name}.png').convert('RGB')
        if name == '3-attendance':
            screen = camera(screen)
        screen = status_bar(screen)
        body, pw, ph = phone(screen)
        # shadow
        sh = Image.new('L', (W // 4, H // 4), 0)
        x0, y0 = (W - pw) // 2, 420
        ImageDraw.Draw(sh).rounded_rectangle([x0 // 4, (y0 + 30) // 4, (x0 + pw) // 4, (y0 + ph) // 4], 20, fill=150)
        sh = sh.filter(ImageFilter.GaussianBlur(12)).resize((W, H))
        bg = Image.composite(Image.new('RGB', (W, H), (5, 15, 25)), bg, sh)
        bg.paste(body, (x0, y0), body)
        d = ImageDraw.Draw(bg)
        tf, sf = font('Bold', 72), font('Medium', 40)
        d.text((W // 2, 170), title, font=tf, fill='white', anchor='mm')
        d.text((W // 2, 262), sub, font=sf, fill=CYAN, anchor='mm')
        bg.save(f'{OUT}/nexora-tutor-{i}.png')
        print('saved', i, name)

main()
