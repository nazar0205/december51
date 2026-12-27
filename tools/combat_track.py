"""Mix only effects emitted by the recorded take, using the game's own samples."""
import wave
from pathlib import Path
from array import array
out = Path("out")
track = array("i", [0]) * (14 * 22050)
for line in (out / "render9.log").read_text().splitlines():
    if not line.startswith("EFFECT "):
        continue
    _, frame, index = line.split()
    start = int(frame) * 22050 // 16
    with wave.open(str(out / f"sfx{index}.wav"), "rb") as src:
        assert (src.getframerate(),src.getnchannels(),src.getsampwidth()) == (22050,1,2)
        samples = array("h", src.readframes(src.getnframes()))
    for i, sample in enumerate(samples[:len(track)-start]):
        track[start+i] += int(sample*.57)
with wave.open(str(out / "combat.wav"), "wb") as dst:
    dst.setparams((1,2,22050,0,"NONE",""))
    dst.writeframes(array("h", (max(-32768,min(32767,x)) for x in track)).tobytes())
