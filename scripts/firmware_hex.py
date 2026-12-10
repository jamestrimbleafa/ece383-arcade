from pathlib import Path
root = Path(__file__).resolve().parents[1]
data = (root / "firmware/firmware.bin").read_bytes()
assert len(data) < 112 * 1024
data = data.ljust(128 * 1024, b"\0")
words = [int.from_bytes(data[i:i+4], "little") for i in range(0, len(data), 4)]
(root / "rtl/firmware.hex").write_text("".join(f"{word:08x}\n" for word in words))
