"""Regenerate the packaged sign atlas, road grain and launcher icon. Pillow with RAQM."""
from pathlib import Path
import random
from PIL import Image, ImageDraw, ImageFont, features

assert features.check("raqm"), "Install a Pillow build with Bengali text shaping"
art = Path(__file__).resolve().parents[1] / "game/art"
tiles = [
    ("মেঘচূড়া", "MEGHCHURA     •     DHAKA", "#06665f", "#ffce51"),
    ("রূপসী ঢেউ", "RUPOSHI DHEU     •     DHAKA", "#32216e", "#f97784"),
    ("রোদতরী", "RODTORI     •     DHAKA", "#8c231b", "#ffba32"),
    ("মিরপুর ১০ – যাত্রাবাড়ী", "MIRPUR    •    FARMGATE    •    JATRABARI", "#092738", "#ffe9a0"),
    ("চা ও নাশতা", "TONG    /    TEA   &   SNACKS", "#ab3020", "#ffcc42"),
    ("নদী ফার্মেসি", "+     NODI PHARMACY     +", "#00735f", "#aeefdb"),
    ("ঢাকা বস্ত্রালয়", "DHAKA TEXTILES", "#254794", "#f7d290"),
    ("বইঘর", "BOOKS     &     STATIONERY", "#b83755", "#ffd86a"),
    ("মিষ্টির দোকান", "MITHAI    •    SWEETS", "#732466", "#ffd985"),
    ("ভাতের হোটেল", "RICE    •    FISH    •    CURRY", "#a53221", "#ffb74d"),
    ("বাস থামবে", "BUS STOP", "#09615c", "#ffd14f"),
    ("ফিলিং স্টেশন", "CNG   /   PETROL", "#135b9c", "#ffdf70"),
    ("যাত্রাবাড়ী", "JATRABARI      ^", "#0c6356", "#ffeabe"),
    ("মতিঝিল", "MOTIJHEEL      ^", "#0c6356", "#ffeabe"),
    ("ফার্মগেট", "FARMGATE      ^", "#0c6356", "#ffeabe"),
    ("নিরাপদ দূরত্ব", "KEEP    DISTANCE", "#ffbd3e", "#142835"),
]
atlas = Image.new("RGB", (1024, 1024))
d = ImageDraw.Draw(atlas)
for i, (bn, en, bg, accent) in enumerate(tiles):
    x, y = i % 2 * 512, i // 2 * 128
    d.rectangle((x, y, x+511, y+127), bg)
    d.rounded_rectangle((x+6, y+6, x+505, y+121), 10, outline=accent, width=3)
    for text, name, size, pos, ink in [(bn, "bangla", 56, 49, "white" if i != 15 else accent),
                                      (en, "display", 22, 96, accent)]:
        font = ImageFont.truetype(str(art / (name + ".ttf")), size)
        while font.getlength(text)>476:
            size-=1
            font=ImageFont.truetype(str(art/(name+".ttf")),size)
        d.text((x+256, y+pos), text, font=font, fill=ink, anchor="mm")
atlas.save(art / "signs.png")
random.seed(23)
grain = Image.new("L", (256, 256))
grain.putdata([random.randint(185, 252) for _ in range(65536)])
grain.save(art / "road.png")
icon = Image.new("RGB", (512, 512), "#0a2939")
d = ImageDraw.Draw(icon)
d.ellipse((64, 60, 448, 444), "#ffbd42")
for x in [145, 308]:
    d.rounded_rectangle((x, 334, x+59, 407), 15, "#082533")
d.rounded_rectangle((118, 94, 394, 372), 44, "#f5f5df")
d.rounded_rectangle((128, 109, 384, 303), 35, "#092939")
d.rounded_rectangle((147, 168, 365, 283), 16, "#219f9d")
d.polygon([(151, 265), (236, 168), (286, 168), (187, 282), (151, 282)], "#78c8b7")
d.rounded_rectangle((194, 129, 318, 149), 8, "#ffbf52")
d.polygon([(119, 294), (256, 334), (393, 294), (393, 346), (256, 368), (119, 346)], "#008776")
for x in [141, 310]:
    d.rounded_rectangle((x, 317, x+61, 344), 10, "white")
icon.resize((192, 192), Image.Resampling.LANCZOS).save(art / "icon.png")
