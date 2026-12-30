"""What tools/sim/ladder and tools/sim/goals share: runs test players on this PC and, through tools/far, on the other
one, keeps each run's words in a file and never plays a finished run again. The folder is named after the game's own
files (scripts, data, scenes, dev), so runs of a game that has changed since are never mixed in."""
import argparse, hashlib, json, math, os, random, subprocess, sys, threading, time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.realpath(__file__))))
GAME = os.path.join(ROOT, "game")
# The first port and how many: SIM_PORTS=46500,400 keeps to a range of your own.
PORT, PORTS = [int(x) for x in os.environ.get("SIM_PORTS", "53000,1000").split(",")]
DIFFICULTIES = ["Cosy", "Lively", "Tricky", "Fierce", "Overwound"]

def arguments(doc, **own):
    p = argparse.ArgumentParser(description=doc, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--quick", action="store_true", help="a first answer in a few minutes")
    p.add_argument("--worlds", help="ids, with commas")
    p.add_argument("--party", default=None, help="sizes, with commas")
    p.add_argument("--seeds", type=int)
    p.add_argument("--who", default="average")
    p.add_argument("--class", dest="cls", default="guard")
    p.add_argument("--gear", type=int, default=1, help="rarity of the gear worn, 0 to 3")
    p.add_argument("--fit", action="store_true")
    p.add_argument("--hard", action="store_true", help="Hardcore")
    p.add_argument("--normal", action="store_true", help="60 steps a second instead of lean runs (parties always run by the clock)")
    p.add_argument("--far", type=int, default=3, help="at once on the other PC (0: none there); a party counts as its size")
    p.add_argument("--here", type=int, default=1, help="at once on this PC")
    p.add_argument("--out", help="folder for the runs; build/measure/<tool>-<game> when nothing is said")
    p.add_argument("--report", action="store_true", help="only the table, of what is there")
    for name, kind in own.items():
        p.add_argument("--" + name, **kind)
    return p.parse_args()

def road():
    """data/progress.json, and whether the game already plays by it."""
    with open(os.path.join(GAME, "data/progress.json")) as f: data = json.load(f)
    with open(os.path.join(GAME, "scripts/progress.gd")) as f: in_force = "func foe_level" in f.read()
    return data, in_force

def stamp():
    h = hashlib.md5()
    for part in ("scripts", "data", "scenes", "dev"):
        for folder, dirs, files in os.walk(os.path.join(GAME, part)):
            dirs.sort()
            for name in sorted(files):
                if name.endswith((".gd", ".json", ".tscn")):
                    with open(os.path.join(folder, name), "rb") as f: h.update(name.encode() + f.read())
    return h.hexdigest()[:8]

def folder(args, tool):
    out = args.out or os.path.join(ROOT, "build/measure", "%s-%s%s" % (tool, stamp(), "-normal" if args.normal else ""))
    os.makedirs(out, exist_ok=True)
    return out

def heal(path):
    """The HEAL line of a finished run, or None."""
    try:
        with open(path, errors="replace") as f:
            for line in f:
                if line.startswith("HEAL {"): return json.loads(line[5:])
    except (OSError, ValueError): pass
    return None

def crawled(path):
    """Whether the run says it was stuck in slow motion."""
    with open(path, errors="replace") as f: return any(line.startswith("FAIL  the game ran in slow motion") for line in f)

def play(args, out, jobs):
    """jobs: [(name, party size, [arguments of sim_player_check])]. Returns {name: HEAL} of everything finished."""
    todo = [j for j in jobs if heal(os.path.join(out, j[0] + ".log")) is None]
    if todo and not args.report:
        free = {"far": args.far, "here": args.here}
        if args.far and subprocess.call(["tools/far", "true"], cwd=ROOT) != 0:
            sys.exit("The other PC can't be reached: --far=0 runs everything here.")
        print("%d of %d runs to play, logs in %s" % (len(todo), len(jobs), out), flush=True)
        ready, running, done, began, port = threading.Condition(), [0], [0], time.time(), [random.randrange(PORTS)]

        def where(size):
            for host in ("far", "here"):
                top = args.far if host == "far" else args.here
                need = min(size, top)
                if size > 1 and top < size and (args.far if host == "here" else 0) >= size: continue   # parties go where they fit
                if top and free[host] >= need: return host, need
            return None

        def one(job, host, need, number):
            name, size, extra = job
            old = str(number)
            log = os.path.join(out, name + ".log")
            env = dict(os.environ, LIMIT=os.environ.get("LIMIT", "900"))
            if size > 1:
                command = ["tools/sim/together", str(size), str(number)] + extra
            else:
                rate = ["--fixed-fps", "60" if args.normal else "30"]
                command = ["tools/run", "--headless"] + rate + ["res://dev/sim_player_check.tscn", "--", "--autopilot=", "--port=%d" % number] + ([] if args.normal else ["--hz=30"]) + extra
            if host == "far":
                command, env = ["tools/far"] + command, dict(env, SYNCED="1")
            for again in range(4):
                with open(log, "w") as f:
                    subprocess.call(command, cwd=ROOT, env=env, stdout=f, stderr=subprocess.STDOUT)
                with open(log, errors="replace") as f:
                    if "Couldn't create an ENet host" not in f.read(): break
                number = PORT + (number - PORT + 137) % PORTS      # somebody else's test sits on that port
                command = [str(number) if c == old else c.replace("--port=" + old, "--port=%d" % number) for c in command]
                old = str(number)
            with ready:
                free[host] += need; running[0] -= 1; done[0] += 1
                print("  %d/%d %s %s on %s%s" % (done[0], len(todo), time.strftime("%H:%M:%S"), name, host, "  NO END, see the log" if not heal(log) else "  IN SLOW MOTION, see the log" if crawled(log) else ""), flush=True)
                ready.notify_all()

        threads = []
        for job in todo:
            with ready:
                while not (spot := where(job[1])):
                    if not running[0]: sys.exit("A party of %d fits nowhere: raise --far or --here." % job[1])
                    ready.wait()
                host, need = spot
                free[host] -= need; running[0] += 1; port[0] = (port[0] + 1) % PORTS
                t = threading.Thread(target=one, args=(job, host, need, PORT + port[0]), daemon=True)
                t.start(); threads.append(t)
        for t in threads: t.join()
        print("Played in %d s." % (time.time() - began))
    got = {j[0]: heal(os.path.join(out, j[0] + ".log")) for j in jobs}
    missing = [n for n, m in got.items() if m is None]
    if missing: print("%d runs have no end yet (start again to play them): %s" % (len(missing), ", ".join(missing[:5])))
    return {n: m for n, m in got.items() if m is not None}

def median(xs):
    xs = sorted(xs)
    return float("nan") if not xs else (xs[(len(xs) - 1) // 2] + xs[len(xs) // 2]) / 2

def mean_margin(xs):
    """The mean and the half width of its 95 % interval."""
    if not xs: return float("nan"), float("nan")
    m = sum(xs) / len(xs)
    if len(xs) < 2: return m, float("nan")
    return m, 1.96 * math.sqrt(sum((x - m) ** 2 for x in xs) / (len(xs) - 1) / len(xs))

def exact(won, n, error=0.05):
    """The exact (Clopper-Pearson) interval of a share of wins, in percent: wrong in at most `error` of all cases."""
    def tail(p, ks): return sum(math.comb(n, k) * p ** k * (1 - p) ** (n - k) for k in ks)
    def solve(rises, ks):      # where the tail holds half the error
        low, high = 0.0, 1.0
        for _ in range(50):
            mid = (low + high) / 2
            if (tail(mid, ks) < error / 2) == rises: low = mid
            else: high = mid
        return 100 * low
    if not n: return 0.0, 100.0
    return 0.0 if won == 0 else solve(True, range(won, n + 1)), 100.0 if won == n else solve(False, range(0, won + 1))

def wilson(won, n):
    """95 % interval of a share of wins, in percent."""
    if not n: return 0.0, 100.0
    p, z = won / n, 1.96
    mid = (p + z * z / 2 / n) / (1 + z * z / n)
    half = z * math.sqrt(p * (1 - p) / n + z * z / 4 / n / n) / (1 + z * z / n)
    return 100 * max(mid - half, 0), 100 * min(mid + half, 1)
