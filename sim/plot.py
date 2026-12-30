import csv
from pathlib import Path
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt


def read_csv(stem: str, ovs: int):
    for folder in ("build", "doc"):
        path = Path(folder) / f"{stem}_{ovs}.csv"
        if path.exists():
            with path.open() as f:
                rows = list(csv.reader(f))
            x = [float(r[1]) for r in rows]
            y = [float(r[2]) for r in rows]
            return x, y
    raise FileNotFoundError(f"Khong tim thay {stem}_{ovs}.csv trong build/ hoac doc/")


def plot_experiment(stem: str, title: str, out_path: str):
    plt.figure(figsize=(8, 4.5))
    for ovs, style in ((16, "-o"), (8, "--s")):
        x, y = read_csv(stem, ovs)
        plt.plot(x, y, style, markersize=4, label=f"x{ovs}")
    plt.axhline(0, color="gray", lw=0.6)
    plt.axvline(0, color="gray", lw=0.6, ls=":")
    plt.xlabel("Lệch baud bên phát (%)")
    plt.ylabel("Tỉ lệ byte sai (%)")
    plt.title(title)
    plt.ylim(-3, 105)
    plt.xticks([i * 1.0 for i in range(-6, 7)])
    plt.legend()
    plt.grid(True, alpha=0.4)
    plt.tight_layout()
    Path(out_path).parent.mkdir(parents=True, exist_ok=True)
    plt.savefig(out_path, dpi=150)
    plt.close()
    print(f"OK: da luu {out_path}")


if __name__ == "__main__":
    plot_experiment(
        "twoclock",
        "Lệch baud hai clock (uart_tx → uart_rx gửi liên tiếp, 115200 baud)",
        "doc/twoclock.png",
    )
    plot_experiment(
        "mismatch",
        "Lệch baud với bên phát lý tưởng C++ (115200 baud, byte độc lập)",
        "doc/mismatch.png",
    )
