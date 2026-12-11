"""Rebuild the original pixel-art app icon using only Python's standard library."""
from pathlib import Path
import struct
import zlib

size = 128
pixels = [["EBDCB8" for _ in range(size)] for _ in range(size)]
def rect(x,y,w,h,color):
    for row in range(max(0,y),min(size,y+h)):
        for col in range(max(0,x),min(size,x+w)):
            pixels[row][col]=color
rect(8,8,112,112,"8A9C77")
rect(13,13,102,102,"F4E4BE")
rect(13,91,102,24,"D2AC7A")
for x in range(15,114,17): rect(x,92,1,23,"BE986B")
rect(23,95,81,6,"AC875D")
rect(26,35,15,30,"70563E"); rect(80,35,15,30,"70563E")
rect(30,40,10,15,"D49F89");rect(81,40,10,15,"D49F89")
rect(34,47,54,41,"70563E"); rect(26,55,70,24,"70563E")
rect(36,50,50,34,"D49D62"); rect(29,58,64,18,"D49D62")
rect(41,61,6,8,"574839");rect(75,61,6,8,"574839")
rect(58,72,7,5,"A26659");rect(51,79,20,3,"F2D8AA")
rect(29,74,15,2,"E6C08A");rect(80,74,15,2,"E6C08A")
rect(44,85,36,11,"8A9C77");rect(56,93,12,9,"8A9C77")
rect(80,83,18,17,"FFF2D6");rect(96,87,7,9,"FFF2D6");rect(98,89,3,5,"D2AC7A")
rect(83,85,12,3,"936B48")
rect(100,80,9,18,"BD8059");rect(103,64,3,17,"708A5B");rect(96,66,9,5,"8A9D68");rect(105,60,9,6,"8A9D68")
# Upscale with nearest-neighbour pixels, retaining a crisp pixel grid.
scale = 8
raw = b"".join(b"\0" + b"".join(bytes.fromhex(c)*scale for c in row) for row in pixels for _ in range(scale))
def chunk(kind,data):
    return struct.pack(">I",len(data))+kind+data+struct.pack(">I",zlib.crc32(kind+data)&0xffffffff)
output=Path(__file__).resolve().parents[1]/"LittlePaws/Resources/Assets.xcassets/AppIcon.appiconset/Icon.png"
output.parent.mkdir(parents=True,exist_ok=True)
output.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",1024,1024,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(raw))+chunk(b"IEND",b""))
