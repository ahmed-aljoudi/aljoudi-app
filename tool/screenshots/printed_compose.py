"""يحط صورة صفحة المصحف المطبوع بمكانها بصور المعاينة (الاختبار ما يرسم الصور).
نفس اللي يسويه التطبيق: الصفحة كاملة (BoxFit.contain) بنص المكان، وبالليلي
تنعكس الألوان ويندار لونها نص دورة (نفس مصفوفة PrintedPage.nightMatrix).
الاستعمال: python3 tool/screenshots/printed_compose.py <مجلد الصفحات>"""
import sys
from PIL import Image

pages = sys.argv[1]
TOP, BOTTOM = 270, 1979
M = [0.574, -1.43, -0.144, 255, -0.426, -0.43, -0.144, 255, -0.426, -1.43, 0.856, 255]


def night(im):
    r, g, b = im.split()
    out = []
    for i in range(3):
        a, bb, c, off = M[i * 4:i * 4 + 4]
        out.append(Image.eval(Image.merge('RGB', (r, g, b)).convert('RGB').split()[0], lambda v: v))
    px = im.load()
    w, h = im.size
    res = Image.new('RGB', (w, h))
    rp = res.load()
    for y in range(h):
        for x in range(w):
            R, G, B = px[x, y]
            v = []
            for i in range(3):
                a, bb, c, off = M[i * 4:i * 4 + 4]
                v.append(max(0, min(255, int(a * R + bb * G + c * B + off))))
            rp[x, y] = tuple(v)
    return res


for name, dark in (('129_printed_page', False), ('130_printed_night', True)):
    shot = Image.open(f'tool/screenshots/preview_private/{name}.png').convert('RGB')
    w = shot.width
    page = Image.open(f'{pages}/p003.webp').convert('RGB')
    box_h = BOTTOM - TOP + 1
    k = min(w / page.width, box_h / page.height)
    page = page.resize((int(page.width * k), int(page.height * k)), Image.LANCZOS)
    if dark:
        page = night(page)
    bg = (0, 0, 0) if dark else (255, 255, 255)
    shot.paste(Image.new('RGB', (w, box_h), bg), (0, TOP))
    shot.paste(page, ((w - page.width) // 2, TOP + (box_h - page.height) // 2))
    shot.save(f'tool/screenshots/preview_private/{name}.png')
    print(name, 'ok')
