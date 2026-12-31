import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent

def run(message, *command):
    print(message)
    subprocess.run(command, cwd=ROOT, check=True)

verilog = [str(f.relative_to(ROOT)) for f in sorted(ROOT.glob("rtl/*.v"))]

run("Exporting hex files", sys.executable, "-m", "rtl_interface.export_hex")
run("Compiling RTL", "iverilog", "-g2012", "-o", "rtl/sim.out", *verilog)
run("Running RTL sim", "vvp", "rtl/sim.out")
run("Displaying frame", sys.executable, "-m", "rtl_interface.frame_disp")