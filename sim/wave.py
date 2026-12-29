# Ve dang song gui byte 0x48 tu du lieu mo phong (build/wave.csv)
import csv, matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
r = [list(map(int, x)) for x in csv.reader(open("build/wave.csv"))]
t = [x[0] * 0.02 for x in r]                      # 20 ns moi chu ky -> us
fig, ax = plt.subplots(3, 1, sharex=True, figsize=(11, 4))
for a, i, name in zip(ax, (1, 2, 3), ("tx", "tx_busy", "rx_valid")):
    a.step(t, [x[i] for x in r], where="post"); a.set_ylabel(name); a.set_ylim(-0.2, 1.6)
start = next(x[0] for x in r if x[2]) * 0.02
for k, lab in enumerate(["start"] + [f"D{n}={(0x48 >> n) & 1}" for n in range(8)] + ["stop"]):
    x = start + k * 432 * 0.02
    ax[0].axvline(x, color="gray", lw=0.5); ax[0].text(x + 1, 1.2, lab, fontsize=8)
ax[2].set_xlabel("Thoi gian (us)")
ax[0].set_title("Gui byte 0x48 ('H') o 115200 baud, x16, LSB truoc")
plt.tight_layout(); plt.savefig("doc/waveform.png", dpi=150)
