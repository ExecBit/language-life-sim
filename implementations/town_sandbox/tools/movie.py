"""Mux the *actual* viewport samples using engine timestamps, with no speed-up.
Run after tools/walk route movie. Only the viewport and Godot master bus.
"""
from pathlib import Path
import subprocess
import sys
import tempfile

directory = Path(__file__).resolve().parents[1] / ".local/review" / (sys.argv[1] if len(sys.argv)>1 else "walk")
frames = sorted(directory.glob("motion-*.jpg"))
if len(frames) < 2:
    raise SystemExit("Need at least two frames")
times = [int(f.stem.split("-")[1]) for f in frames]
with tempfile.NamedTemporaryFile(mode="w", dir=directory, suffix=".ffconcat") as stream:
    print("ffconcat version 1.0",file=stream)
    for i,f in enumerate(frames):
        print("file",f.name,file=stream)
        if i+1<len(times):
            print("duration",(times[i+1]-times[i])/1000,file=stream)
    stream.flush()
    bus=directory/"bus.wav"
    audio=["-i",str(bus),"-c:a","aac","-b:a","144k","-af","apad","-shortest"] if bus.exists() else ["-an"]
    subprocess.run(["ffmpeg","-v","error","-nostdin","-y","-f","concat","-safe","1",
                    "-i",stream.name,*audio,"-vf","fps=25,format=yuv420p","-threads","2",
                    "-c:v","libx264","-preset","veryfast","-crf","20","-movflags","+faststart",
                    str(directory/"walk.mp4")],check=True)
print(len(times),"samples,", (times[-1]-times[0])/1000, "seconds")
