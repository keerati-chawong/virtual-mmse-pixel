"""สร้างฟอนต์อีโมจิชุดย่อยใหม่จากอีโมจิที่ใช้จริงในเกม (เว็บไม่มีฟอนต์ระบบให้ยืม ถ้าขาดจะเห็นเป็นสี่เหลี่ยม)

ใช้: python tools/emoji_subset.py      (ต้องมี fonttools และฟอนต์ Noto Color Emoji ในเครื่อง)
"""
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = "/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf"
OUT = ROOT / "assets/fonts/NotoColorEmoji-Subset.ttf"

files = [*ROOT.glob("scripts/**/*.gd"), *ROOT.glob("data/*.json")]
used = {ord(c) for f in files for c in f.read_text(encoding="utf-8") if ord(c) >= 0x2190 or ord(c) == 0x200D}
subprocess.run([sys.executable, "-m", "fontTools.subset", SRC, f"--output-file={OUT}",
                "--unicodes=" + ",".join(f"{c:X}" for c in sorted(used))], check=True)
print(f"{OUT.name}: {len(used)} codepoints, {OUT.stat().st_size // 1024} KB")
