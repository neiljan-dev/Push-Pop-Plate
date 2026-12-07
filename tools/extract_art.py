"""Export the supplied PSD composites, furniture silhouettes and tagged Aseprite atlases."""
from pathlib import Path
import struct
import zlib
from PIL import Image

SOURCE = Path("Game Assets New")
OUT = Path("assets")
ROOM_LAYERS = {
    "DinerDesign": {6: "table_l1", 7: "table_r1", 8: "table_l2", 9: "table_r2", 10: "cashier"},
    "KitchenDesign": {5: "lower_left", 6: "right_counter", 7: "lower_right", 9: "top_counter",
                      10: "grill", 12: "oven", 13: "fryer"},
}


def psd_layers(data):
    pos = 26
    for _ in range(2):
        pos += 4 + struct.unpack_from(">I", data, pos)[0]
    pos += 8
    count = abs(struct.unpack_from(">h", data, pos)[0])
    pos += 2
    records = []
    for _ in range(count):
        top, left, bottom, right, n = struct.unpack_from(">4iH", data, pos)
        pos += 18
        channels = [struct.unpack_from(">hI", data, pos + j * 6) for j in range(n)]
        pos += n * 6 + 12
        pos += 4 + struct.unpack_from(">I", data, pos)[0]
        records.append(((left, top, right, bottom), channels))
    for box, channels in records:
        alpha = None
        for channel, length in channels:
            if channel == -1:
                alpha = data[pos:pos + length]
            pos += length
        yield box, alpha


def alpha_image(raw, size):
    mode = int.from_bytes(raw[:2], "big")
    if mode == 0:
        return Image.frombytes("L", size, raw[2:])
    assert mode == 1
    # Each PackBits row ends at a byte boundary.
    return Image.frombytes("L", size, raw[2 + size[1] * 2:], "packbits", "L")


def export_screen(path):
    out = OUT / "screens"
    out.mkdir(parents=True, exist_ok=True)
    composite = Image.open(path).convert("RGB")
    composite.save(out / (path.stem + ".png"))
    objects = ROOM_LAYERS.get(path.stem, {})
    for index, (box, raw) in enumerate(psd_layers(path.read_bytes())):
        if index not in objects:
            continue
        x, y, r, b = box
        mask = alpha_image(raw, (r-x, b-y)).point(lambda a: 255 if a > 60 else 0)
        # Reuse the flattened pixels so Photoshop's layer effects match the background.
        part = composite.crop(box).convert("RGBA")
        part.putalpha(mask)
        area = mask.getbbox()
        part = part.crop(area)
        name = objects[index]
        folder = OUT / "furniture"
        folder.mkdir(exist_ok=True)
        part.save(folder / (name + ".png"))
        print(name, (x+area[0], y+area[1]), part.size)


def export_character(path):
    data = path.read_bytes()
    _, _, count, w, h, depth = struct.unpack_from("<I5H", data)
    assert depth == 32
    side = 128
    atlas = Image.new("RGBA", (8*side, ((count+7)//8)*side))
    tags, durations, linked = [], [], {}
    pos = 128
    for frame in range(count):
        length, _, chunks, duration = struct.unpack_from("<I3H", data, pos)
        end = pos + length
        durations.append(duration)
        canvas = Image.new("RGBA", (w,h))
        pos += 16
        for _ in range(chunks):
            length, kind = struct.unpack_from("<IH", data, pos)
            d = data[pos+6:pos+length]
            if kind == 0x2005:
                layer, x, y, opacity, cel_type = struct.unpack_from("<HhhBH", d)
                assert opacity == 255
                if cel_type == 1:
                    pixels = linked[(struct.unpack_from("<H", d, 16)[0], layer)]
                else:
                    assert cel_type == 2
                    pixels = Image.frombytes("RGBA", struct.unpack_from("<HH",d,16), zlib.decompress(d[20:]))
                linked[frame, layer] = pixels
                canvas.alpha_composite(pixels,(x,y))
            elif kind == 0x2018:
                t = 10
                for _ in range(struct.unpack_from("<H",d)[0]):
                    start, stop, direction = struct.unpack_from("<HHB",d,t)
                    assert direction == 0
                    n = struct.unpack_from("<H",d,t+17)[0]
                    tag = d[t+19:t+19+n].decode().strip().lower().replace(" ","_")
                    tags.append((tag, start, stop))
                    t += 19+n
            pos += length
        assert pos == end
        atlas.paste(canvas.resize((side,side), Image.Resampling.NEAREST), ((frame%8)*side,(frame//8)*side))
    folder = OUT / "characters"
    folder.mkdir(parents=True, exist_ok=True)
    atlas.save(folder / (path.stem+".png"))
    lines = ['[gd_resource type="SpriteFrames" format=3]', '',
             f'[ext_resource type="Texture2D" path="res://assets/characters/{path.stem}.png" id="atlas"]']
    for i in range(count):
        lines.extend(["", f'[sub_resource type="AtlasTexture" id="frame{i}"]', 'atlas = ExtResource("atlas")',
                      f'region = Rect2({(i%8)*side}, {(i//8)*side}, {side}, {side})'])
    animations = []
    for name,start,end in tags:
        frames = [f'{{"duration": {durations[i]/1000.0}, "texture": SubResource("frame{i}")}}' for i in range(start,end+1)]
        animations.append('{"frames": ['+', '.join(frames)+f'], "loop": true, "name": &"{name}", "speed": 1.0}}')
    lines += ["","[resource]","animations = ["+",\n".join(animations)+"]"]
    (folder / (path.stem+".tres")).write_text("\n".join(lines)+"\n",encoding="utf-8")


if __name__ == "__main__":
    for source in SOURCE.glob("*.psd"):
        export_screen(source)
    door = Image.open(SOURCE / "diner/door/door1.png").convert("RGBA")
    half = door.crop((door.width//2, 0, door.width, door.height))
    half = half.crop(half.getchannel("A").point(lambda a: 255 if a > 128 else 0).getbbox())
    opened = Image.new("RGBA", half.size, (29, 23, 23, 255))
    opened.alpha_composite(half)
    opened.resize((250,234),Image.Resampling.NEAREST).save(OUT / "furniture/door_open.png")
    for source in (SOURCE / "char").glob("*.aseprite"):
        export_character(source)
