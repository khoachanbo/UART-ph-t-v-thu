# Dem so bit dao trung binh moi chu ky tu file VCD (moi tin hieu tinh 1 lan)
import sys
last, toggles, times, skip = {}, 0, 0, set()
with open(sys.argv[1]) as f:
    for line in f:
        line = line.strip()
        if line.startswith("$var"):
            p = line.split()
            if p[4] == "clk" or "[31:0]" in line: skip.add(p[3])   # bo clock va tham so
        elif line.startswith("#"): times += 1
        elif line and line[0] in "01b":
            val, key = (line[1:].split() if line[0] == "b" else (line[0], line[1:]))
            if key in skip: continue
            v = int(val, 2)
            if key in last: toggles += bin(v ^ last[key]).count("1")
            last[key] = v
print(f"{toggles / (times / 2):.4f}")
