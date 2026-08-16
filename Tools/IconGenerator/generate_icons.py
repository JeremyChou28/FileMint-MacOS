from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[2]
APPICON = ROOT / "FileMintApp" / "Resources" / "Assets.xcassets" / "AppIcon.appiconset"
SIZES = [16, 32, 64, 128, 256, 512, 1024]


def rounded_rectangle(draw, box, radius, fill):
    draw.rounded_rectangle(box, radius=radius, fill=fill)


def generate(size):
    scale = size / 1024
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)

    shadow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    shadow_draw = ImageDraw.Draw(shadow)
    shadow_box = tuple(int(v * scale) for v in (184, 96, 840, 924))
    rounded_rectangle(shadow_draw, shadow_box, int(84 * scale), (15, 23, 42, 74))
    shadow = shadow.filter(ImageFilter.GaussianBlur(max(1, int(24 * scale))))
    image.alpha_composite(shadow)

    doc_box = tuple(int(v * scale) for v in (174, 76, 826, 900))
    rounded_rectangle(draw, doc_box, int(78 * scale), (248, 250, 252, 255))

    fold = [
        (int(662 * scale), int(76 * scale)),
        (int(826 * scale), int(242 * scale)),
        (int(662 * scale), int(242 * scale)),
    ]
    draw.polygon(fold, fill=(220, 252, 231, 255))
    draw.line(
        [
            (int(662 * scale), int(76 * scale)),
            (int(662 * scale), int(242 * scale)),
            (int(826 * scale), int(242 * scale)),
        ],
        fill=(148, 163, 184, 180),
        width=max(1, int(5 * scale)),
    )

    mint_box = tuple(int(v * scale) for v in (280, 330, 744, 708))
    rounded_rectangle(draw, mint_box, int(80 * scale), (16, 185, 129, 255))

    inner_box = tuple(int(v * scale) for v in (338, 392, 686, 646))
    rounded_rectangle(draw, inner_box, int(42 * scale), (236, 253, 245, 255))

    plus_width = max(2, int(54 * scale))
    plus_color = (5, 150, 105, 255)
    cx, cy = int(512 * scale), int(520 * scale)
    draw.rounded_rectangle(
        (cx - int(34 * scale), int(430 * scale), cx + int(34 * scale), int(610 * scale)),
        radius=int(18 * scale),
        fill=plus_color,
    )
    draw.rounded_rectangle(
        (int(422 * scale), cy - int(34 * scale), int(602 * scale), cy + int(34 * scale)),
        radius=int(18 * scale),
        fill=plus_color,
    )

    for y in (266, 770):
        draw.rounded_rectangle(
            (
                int(292 * scale),
                int(y * scale),
                int(732 * scale),
                int((y + 28) * scale),
            ),
            radius=int(14 * scale),
            fill=(148, 163, 184, 180),
        )

    return image


def main():
    APPICON.mkdir(parents=True, exist_ok=True)
    for size in SIZES:
        generate(size).save(APPICON / f"FileMintIcon-{size}.png")


if __name__ == "__main__":
    main()
