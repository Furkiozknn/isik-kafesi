# Yayın görselleri: ekran/ham-*.png -> yayin-gorsel/ (kapak 630x500, ikon 512, afiş 1280x640, ekran-1..4 1280x720)
# Kullanım: python tools/yayin_gorsel.py   (önce: bash tools/yayin_cek.sh)
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import os

K = os.path.join(os.path.dirname(__file__), '..')
HAM = os.path.join(K, 'ekran')
OUT = os.path.join(K, 'yayin-gorsel')
ZEMIN = (7, 6, 26)
OYUNCU = (63, 243, 255)
KAFES = (123, 92, 255)
YAZI = (234, 255, 255)


def ham(n):
    return Image.open(os.path.join(HAM, 'ham-%s.png' % n)).convert('RGB')


def font(size):
    for f in ['C:/Windows/Fonts/segoeuib.ttf', 'C:/Windows/Fonts/arialbd.ttf']:
        if os.path.exists(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def glow_text(img, xy, text, size, col=YAZI, glow=OYUNCU, anchor='mm'):
    f = font(size)
    lay = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    d.text(xy, text, font=f, fill=glow + (255,), anchor=anchor)
    halo = lay.filter(ImageFilter.GaussianBlur(size * 0.18))
    img.paste(halo, (0, 0), halo)
    img.paste(halo, (0, 0), halo)
    d2 = ImageDraw.Draw(img)
    d2.text(xy, text, font=f, fill=col, anchor=anchor)


def arena_crop(img, size):
    # arena kafesi ekranda 320..960 x 40..680; kafes merkezli kesit
    return img.crop((310, 30, 970, 690)).resize(size, Image.LANCZOS)


for i, n in enumerate(['kalabalik', 'patron', 'guc', 'menu'], 1):
    ham(n).save(os.path.join(OUT, 'ekran-%d.png' % i))

# afiş 1280x640: kalabalık sahne + başlık bandı
a = ham('kalabalik2').crop((0, 40, 1280, 680))
band = Image.new('RGBA', a.size, (0, 0, 0, 0))
ImageDraw.Draw(band).rectangle((0, 250, 1280, 400), fill=ZEMIN + (200,))
a.paste(band, (0, 0), band)
glow_text(a, (640, 305), 'IŞIK KAFESİ', 92)
glow_text(a, (640, 370), 'kare bir ışık kafesinde kesik, atılma ve savuşturma', 26, col=(200, 192, 255), glow=KAFES)
a.save(os.path.join(OUT, 'afis.png'))

# kapak 630x500
k = Image.new('RGB', (630, 500), ZEMIN)
k.paste(arena_crop(ham('patron2'), (500, 500)), (65, 0))
band = Image.new('RGBA', k.size, (0, 0, 0, 0))
ImageDraw.Draw(band).rectangle((0, 360, 630, 470), fill=ZEMIN + (215,))
k.paste(band, (0, 0), band)
glow_text(k, (315, 405), 'IŞIK KAFESİ', 64)
glow_text(k, (315, 449), 'kes · atıl · savuştur', 22, col=(200, 192, 255), glow=KAFES)
k.save(os.path.join(OUT, 'kapak.png'))

# ikon 512: oyuncu simgesi, kafes çerçevesi
s = 512
ic = Image.new('RGB', (s, s), ZEMIN)
lay = Image.new('RGBA', (s, s), (0, 0, 0, 0))
d = ImageDraw.Draw(lay)
d.rectangle((60, 60, 452, 452), outline=KAFES + (255,), width=10)
d.ellipse((170, 170, 342, 342), outline=OYUNCU + (255,), width=12)
d.polygon([(312, 256), (226, 200), (250, 256), (226, 312)], outline=YAZI + (255,), fill=None, width=10)
for x, y in [(118, 140), (392, 120), (400, 380), (120, 392)]:
    d.polygon([(x, y - 22), (x + 18, y), (x, y + 22), (x - 18, y)], outline=(255, 61, 110, 255), width=6)
halo = lay.filter(ImageFilter.GaussianBlur(14))
ic.paste(halo, (0, 0), halo)
ic.paste(halo, (0, 0), halo)
ic.paste(lay, (0, 0), lay)
ic.save(os.path.join(OUT, 'ikon.png'))

for f in sorted(x for x in os.listdir(OUT) if x.endswith('.png')):
    print(f, Image.open(os.path.join(OUT, f)).size)
