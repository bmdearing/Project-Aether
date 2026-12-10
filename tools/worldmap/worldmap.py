"""Concept world map generator: reads settings.toml, renders one seed or a sheet of seeds, checks the results.

  python worldmap.py                         render the seed in settings.toml at full size
  python worldmap.py --seeds 1-8             preview sheet of seeds 1..8 (half size, in parallel)
  python worldmap.py --seeds 3,9,14 --size 1 full-size renders of several seeds
  python worldmap.py --set land=0.4 mountains=1.3 "landmarks.churn="
                                             override settings for this run only
Each run gets its own dated folder under out/ (next to this file unless --out is given),
so a rerun never replaces an earlier one.
"""
import argparse, json, os, subprocess, sys, tomllib, zlib, struct, time
from concurrent.futures import ThreadPoolExecutor

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
GEN = os.path.join(HERE, "gen.py")


def parse_seeds(text):
    seeds = []
    for part in text.split(","):
        part = part.strip()
        if "-" in part:
            a, b = part.split("-")
            seeds += list(range(int(a), int(b) + 1))
        elif part:
            seeds.append(int(part))
    return seeds


def apply_override(settings, item):
    key, _, raw = item.partition("=")
    if not _:
        sys.exit(f"--set needs key=value, got '{item}'")
    try:
        value = tomllib.loads(f"v = {raw}")["v"]
    except tomllib.TOMLDecodeError:
        value = raw            # bare text, e.g. a landmark name
    node = settings
    parts = key.strip().split(".")
    for p in parts[:-1]:
        node = node.setdefault(p, {})
    if parts[-1] not in node:
        sys.exit(f"unknown setting '{key}'")
    node[parts[-1]] = value


def validate(s):
    problems = []
    if not 0.1 <= s["land"] <= 0.7:
        problems.append("land should be between 0.1 and 0.7")
    if not s["continents"] or any(c <= 0 for c in s["continents"]):
        problems.append("continents needs at least one positive size")
    if sum(s["continents"]) > 0.75:
        problems.append("continents sizes add up to more than 0.75 of the map")
    if s["plates"] < len(s["continents"]) + 4:
        problems.append("plates must be at least the number of continents + 4")
    if not 0.25 <= s["size"] <= 2:
        problems.append("size should be between 0.25 and 2")
    for k in ("mountains", "uplands"):
        if not 0 <= s[k] <= 3:
            problems.append(f"{k} should be between 0 and 3")
    if problems:
        sys.exit("settings problem:\n  " + "\n  ".join(problems))


def run_seed(settings, seed, outdir):
    os.makedirs(outdir, exist_ok=True)
    cfg = dict(settings, seed=seed)
    cfg_path = os.path.join(outdir, "settings_used.json")
    json.dump(cfg, open(cfg_path, "w", encoding="utf-8"), indent=1)
    t0 = time.time()
    proc = subprocess.run([sys.executable, GEN, cfg_path, outdir], capture_output=True, text=True)
    rep_path = os.path.join(outdir, "report.json")
    if proc.returncode != 0 or not os.path.exists(rep_path):
        tail = (proc.stderr or proc.stdout).strip().splitlines()[-6:]
        return {"seed": seed, "errors": ["generator crashed: " + " | ".join(tail)], "warnings": [], "time": time.time() - t0}
    rep = json.load(open(rep_path))
    rep["time"] = time.time() - t0
    return rep


DIGITS = {"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111",
          "4": "101101111001001", "5": "111100111001111", "6": "111100111101111", "7": "111001010010010",
          "8": "111101111101111", "9": "111101111001111"}


def stamp(img, text, k=4):
    x = 10
    for ch in text:
        bits = DIGITS[ch]
        for i, b in enumerate(bits):
            if b == "1":
                r, c = divmod(i, 3)
                img[10 + r * k:10 + (r + 1) * k, x + c * k:x + (c + 1) * k] = 255
        x += 4 * k
    return img


def write_png(path, arr):
    raw = b"".join(b"\x00" + arr[r].tobytes() for r in range(arr.shape[0]))
    ch = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", arr.shape[1], arr.shape[0], 8, 2, 0, 0, 0))
                + ch(b"IDAT", zlib.compress(raw, 6)) + ch(b"IEND", b""))


def make_sheet(path, dirs_seeds):
    ims = []
    for d, seed in dirs_seeds:
        t = os.path.join(d, "thumb.npy")
        if os.path.exists(t):
            im = np.load(t).copy()
            im[6:36, 6:12 + 16 * len(str(seed))] //= 3
            ims.append(stamp(im, str(seed)))
    if not ims:
        return None
    h, w, _ = ims[0].shape
    rows = (len(ims) + 1) // 2
    sheet = np.full((rows * (h + 6), 2 * (w + 6), 3), 30, np.uint8)
    for i, im in enumerate(ims):
        r, c = divmod(i, 2)
        sheet[r * (h + 6):r * (h + 6) + im.shape[0], c * (w + 6):c * (w + 6) + im.shape[1]] = im[:h, :w]
    write_png(path, sheet)
    return path


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--settings", default=os.path.join(HERE, "settings.toml"))
    ap.add_argument("--seed", type=int, help="render this seed instead of the one in settings")
    ap.add_argument("--seeds", help="several seeds, e.g. 1-8 or 3,9,14; makes a contact sheet")
    ap.add_argument("--size", type=float, help="picture scale (1.0 = 2000x1000)")
    ap.add_argument("--set", nargs="*", default=[], metavar="KEY=VALUE", help="override settings for this run")
    ap.add_argument("--out", default=os.path.join(HERE, "out"))
    ap.add_argument("--jobs", type=int, default=max(1, min(8, (os.cpu_count() or 2) // 2)))
    a = ap.parse_args()

    settings = tomllib.load(open(a.settings, "rb"))
    for item in a.set:
        apply_override(settings, item)
    seeds = parse_seeds(a.seeds) if a.seeds else [a.seed if a.seed is not None else settings["seed"]]
    if a.size is not None:
        settings["size"] = a.size
    elif len(seeds) > 1:
        settings["size"] = 0.5
    validate(settings)

    print(f"rendering {len(seeds)} seed(s) at size {settings['size']} ...", flush=True)
    what = f"seed_{seeds[0]}" if len(seeds) == 1 else f"seeds_{a.seeds.replace(',', '_')}"
    run_dir = os.path.join(a.out, time.strftime("%Y-%m-%d_%H%M%S") + f"_{what}" + ("" if settings["size"] >= 1 else "_preview"))
    base, n = run_dir, 2
    while True:                      # two runs started in the same second get -2, -3 ...
        try:
            os.makedirs(run_dir)
            break
        except FileExistsError:
            run_dir = f"{base}-{n}"; n += 1
    print(f"writing to: {run_dir}", flush=True)
    dirs = {sd: os.path.join(run_dir, f"seed_{sd}") for sd in seeds}
    with ThreadPoolExecutor(max_workers=a.jobs) as ex:
        reports = list(ex.map(lambda sd: run_seed(settings, sd, dirs[sd]), seeds))

    bad = 0
    for rep in reports:
        sd = rep["seed"]
        status = "FAILED" if rep["errors"] else ("ok, with notes" if rep["warnings"] else "ok")
        land = f"land {rep['land']}%" if "land" in rep else ""
        print(f"seed {sd}: {status}  {land}  ({rep['time']:.0f}s)")
        for e in rep["errors"]:
            print(f"   error: {e}")
        for w in rep["warnings"]:
            print(f"   note: {w}")
        bad += bool(rep["errors"])
    if len(seeds) > 1:
        sheet = make_sheet(os.path.join(run_dir, "sheet.png"), [(dirs[s], s) for s in seeds])
        if sheet:
            print(f"sheet: {sheet}")
    print(f"saved to: {run_dir}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
