import csv, matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
for ovs in (16, 8):
    r = list(csv.reader(open(f"build/mismatch_{ovs}.csv")))
    plt.plot([float(x[1]) for x in r], [float(x[2]) for x in r], marker="o", label=f"x{ovs}")
plt.xlabel("Lech baud ben phat (%)"); plt.ylabel("Ti le byte sai (%)")
plt.legend(); plt.grid(True); plt.savefig("build/mismatch.png", dpi=150)
