"""把官方 4bit 调色板 PNG 统一转成 RGBA，并切分 underline 三态。

用法: python png_tool.py <输入目录>

纯标准库实现（zlib + struct），不依赖 PIL。
支持 color type 3（调色板）与 6（RGBA），bit depth 4/8。
"""
import io
import os
import struct
import sys
import zlib


def _paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    if pb <= pc:
        return b
    return c


def read_png(path):
    d = io.open(path, 'rb').read()
    pos = 8
    idat = b''
    plte = None
    trns = None
    w = h = bd = ct = None
    while pos < len(d):
        ln = struct.unpack('>I', d[pos:pos + 4])[0]
        typ = d[pos + 4:pos + 8]
        data = d[pos + 8:pos + 8 + ln]
        pos += 12 + ln
        if typ == b'IHDR':
            w, h, bd, ct = struct.unpack('>IIBB', data[:10])
        elif typ == b'PLTE':
            plte = data
        elif typ == b'tRNS':
            trns = data
        elif typ == b'IDAT':
            idat += data
        elif typ == b'IEND':
            break

    raw = zlib.decompress(idat)
    # 滤波用的 bpp 是「每像素字节数」：调色板图按位深向上取整，
    # 真彩色按通道数 × 位深/8。搞错会让 PNG 解出花屏。
    _ch = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ct]
    bpp = max(1, (_ch * bd + 7) // 8)
    # stride 是每行字节数：调色板/灰度按位深算，真彩色按通道 × 位深/8 算。
    # 只按位深算会在 RGBA 图上取到 1/4 行，解出上下错位的花屏。
    if ct in (3, 0, 4):
        stride = (w * bd + 7) // 8
    else:
        stride = w * bpp
    out = bytearray()
    prev = bytearray(stride)
    p = 0
    for _ in range(h):
        f = raw[p]
        p += 1
        line = bytearray(raw[p:p + stride])
        p += stride
        if f == 1:
            for i in range(bpp, stride):
                line[i] = (line[i] + line[i - bpp]) & 255
        elif f == 2:
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 255
        elif f == 3:
            for i in range(stride):
                a = line[i - bpp] if i >= bpp else 0
                line[i] = (line[i] + ((a + prev[i]) >> 1)) & 255
        elif f == 4:
            for i in range(stride):
                a = line[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                line[i] = (line[i] + _paeth(a, b, c)) & 255
        out += line
        prev = line
    return w, h, bd, ct, plte, trns, bytes(out)


def to_rgba(w, h, bd, ct, plte, trns, px):
    """返回 RGBA 字节串。"""
    rgba = bytearray()
    if ct == 3:
        n = len(plte) // 3
        palette = [(plte[i * 3], plte[i * 3 + 1], plte[i * 3 + 2]) for i in range(n)]
        alphas = list(trns) if trns else []
        per = 8 // bd           # 每字节像素数
        mask = (1 << bd) - 1
        for y in range(h):
            row = px[y * ((w * bd + 7) // 8):]
            for x in range(w):
                byte = row[x // per]
                shift = 8 - bd * (x % per + 1)
                idx = (byte >> shift) & mask
                r, g, b = palette[idx] if idx < len(palette) else (0, 0, 0)
                a = alphas[idx] if idx < len(alphas) else 255
                rgba += bytes((r, g, b, a))
    elif ct == 6:
        return bytearray(px)
    elif ct == 2:
        for i in range(w * h):
            r, g, b = px[i * 3:i * 3 + 3]
            rgba += bytes((r, g, b, 255))
    else:
        raise ValueError(f'unsupported color type {ct}')
    return rgba


def write_png(path, w, h, rgba):
    raw = b''.join(b'\x00' + rgba[y * w * 4:(y + 1) * w * 4] for y in range(h))

    def chunk(t, d):
        return (struct.pack('>I', len(d)) + t + d
                + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff))

    png = b'\x89PNG\r\n\x1a\n'
    png += chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
    png += chunk(b'IDAT', zlib.compress(raw, 9))
    png += chunk(b'IEND', b'')
    io.open(path, 'wb').write(png)


def main():
    src = sys.argv[1]
    for name in ['menu_bg.png', 'btn_bg.png', 'main_bg.png']:
        path = os.path.join(src, name)
        w, h, bd, ct, plte, trns, px = read_png(path)
        rgba = to_rgba(w, h, bd, ct, plte, trns, px)
        write_png(path, w, h, rgba)
        print(f'{name}: {w}x{h} bd={bd} ct={ct} -> RGBA')

    # underline.png 是 43x84 的三态精灵条。
    # 官网 CSS 的定位是 `0 / -27px / -56px`，所以步长是 27px 不是 28px
    # （84 = 3*27 + 3px 余量）。按 28 切会把相邻态的一行像素带进来，
    # 表现为下划条上有脏点。
    path = os.path.join(src, 'underline.png')
    w, h, bd, ct, plte, trns, px = read_png(path)
    rgba = to_rgba(w, h, bd, ct, plte, trns, px)
    step = 27
    for i, label in enumerate(['normal', 'hover', 'active']):
        y0 = i * step
        hh = min(step, h - y0)
        buf = bytearray()
        for y in range(y0, y0 + hh):
            buf += rgba[y * w * 4:(y + 1) * w * 4]
        write_png(os.path.join(src, f'underline_{label}.png'), w, hh, bytes(buf))
        print(f'underline_{label}.png: {w}x{hh}')

        # 下划条：只取每态最底 6px 的锯齿段。
        # 菜单项不能整块平铺 43px 的贴图（会在文字四周形成杂色框），
        # 拆成「纯色块 + 底部锯齿条」才干净。
        strip_h = min(6, hh)
        strip = bytearray()
        for y in range(y0 + hh - strip_h, y0 + hh):
            strip += rgba[y * w * 4:(y + 1) * w * 4]
        write_png(
            os.path.join(src, f'underline_{label}_strip.png'), w, strip_h, bytes(strip)
        )
        print(f'underline_{label}_strip.png: {w}x{strip_h}')


if __name__ == '__main__':
    main()
