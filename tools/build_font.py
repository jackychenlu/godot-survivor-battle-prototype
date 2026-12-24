"""Rebuild the font embedded in scripts/game_font.gd.

    pip install fonttools brotli
    python tools/build_font.py NotoSansTC[wght].ttf

The font file is in https://github.com/google/fonts/tree/main/ofl/notosanstc.
Keeps every character already embedded and adds the ones used in scripts/;
run it when tests/test_game.gd reports a missing character.
"""
import base64
import io
import re
import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

SCRIPTS = Path(__file__).resolve().parent.parent / "scripts"
TARGET = SCRIPTS / "game_font.gd"
WEIGHT = 500

code = TARGET.read_text(encoding="utf-8")
head, data = re.fullmatch(r"(.*const _DATA: Array\[String\] = \[\n)(.*)\]\n*", code, re.S).groups()
embedded = TTFont(io.BytesIO(base64.b64decode("".join(re.findall(r'"([^"]*)"', data)))))
chars = set(embedded.getBestCmap())
for path in SCRIPTS.glob("*.gd"):
    if path != TARGET:
        chars |= {ord(c) for c in path.read_text(encoding="utf-8") if c.isprintable()}

font = instancer.instantiateVariableFont(TTFont(sys.argv[1]), {"wght": WEIGHT}, updateFontNames=True)
chars &= set(font.getBestCmap())
options = subset.Options(flavor="woff2", layout_features=["kern"])
subsetter = subset.Subsetter(options)
subsetter.populate(unicodes=chars)
subsetter.subset(font)
font.flavor = "woff2"
out = io.BytesIO()
font.save(out)
text = base64.b64encode(out.getvalue()).decode()
lines = "".join(f'\t"{text[i:i + 100]}",\n' for i in range(0, len(text), 100))
TARGET.write_text(head + lines + "]\n", encoding="utf-8", newline="\n")
print(f"{len(chars)} characters, {len(out.getvalue()):,} bytes")
