#!/usr/bin/env python3
"""Reads the play data that playtesters send (pocketrealms-playtest-*.prdata, or pocketrealms-alpha-* of private test versions, see FORMAT.md) and says what it shows.
   tools/telemetry/report.py file ...                 a short summary of all of them together
   tools/telemetry/report.py --players file ...       one row per file (or test player): how they fight. Also
                                                      takes play diaries of tests (.jsonl), to compare
   ... --json=out.json      everything that was read       ... --csv=folder    missions, falls and sessions as tables
   ... --heat=folder        maps of where people were and fell, one picture per world (needs Pillow)
   ... --pictures=folder    the pictures of private test versions: folder/AB12-session/m01-0123s-fall.webp
                            (mission, second, reason; m00 is outside missions)
   ... --world=desert --class=guard --version=0.7.0        only these missions
Files come from strangers: sizes are checked before anything is unpacked, nothing in them is ever run, and texts
lose everything but plain letters before they are shown."""
import collections, csv, hashlib, importlib.util, json, math, os, re, struct, sys

MAGIC, MARK, HEAD, BLOCK = b"PRDATA1\n", b"\xf5PRB", 16, 24
SUMS, DETAIL, PICTURE = 1, 2, 3
MOST_FILE, MOST_BLOCK, MOST_WORDS = 16_000_000, 1 << 18, 10_000
SCHEMA = {1: ["path", "n", "*+x", "*+z", "*+hp", "*foes", "*attacks", "*keys"], 16: ["screen", "@name"], 17: ["room", "@name"], 18: ["roll", "row", "outcome"],
          19: ["hurt", "amount", "hp", "@source"], 20: ["down", "x", "z", "@source"], 21: ["did", "@what"], 22: ["over", "won"],
          2: ["fight", "n", "*+x", "*+z", "*+hp", "*far", "*@foe", "*+aim"], 3: ["gave", "amount", "far", "flags", "@foe", "@source", "force"], 4: ["took", "amount", "hp", "far", "@seen", "@source", "@foe", "force"],
          5: ["healed", "amount", "hp", "@source"], 6: ["warned", "@shape", "@owner", "moved", "@how"], 7: ["arrow", "draw", "perfect", "row", "far", "hits", "@foe"]}
DIFFICULTIES = ["Cosy", "Lively", "Tricky", "Fierce", "Overwound"]

# --- Unpacking ------------------------------------------------------------------------

try:
    from compression import zstd as _zstd                      # Python 3.14 and later
    def unzstd(data, size): return _zstd.ZstdDecompressor().decompress(data, max_length=size)
except ImportError:
    try:
        import zstandard
        def unzstd(data, size): return zstandard.ZstdDecompressor().stream_reader(data).read(size)
    except ImportError:
        import subprocess
        def unzstd(data, size):
            p = subprocess.Popen(["zstd", "-dcq"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
            try: return p.communicate(data, timeout=10)[0][:size]
            finally: p.kill()

def blocks(data):
    """(kind, flags, session, raw) of every whole block, or None for a broken spot."""
    at = HEAD
    while at < len(data):
        head = data[at:at + BLOCK]
        good = len(head) == BLOCK and head[:4] == MARK
        if good:
            kind, flags, _, session, packed, size = struct.unpack("<BBHIII", head[4:20])
            body = data[at + BLOCK:at + BLOCK + packed]
            good = packed <= MOST_BLOCK and size <= MOST_BLOCK and len(body) == packed and hashlib.md5(head[4:20] + body).digest()[:4] == head[20:]
        if good:
            try: raw = unzstd(body, size) if size else b""
            except Exception: raw = b""
            if len(raw) == size: yield kind, flags, session, raw
            else: yield None
            at += BLOCK + packed
        else:
            yield None
            at = data.find(MARK, at + 1)
            if at == -1: return

def take(raw, at):
    out = shift = 0
    while at < len(raw) and shift < 63:
        byte = raw[at]; at += 1
        out |= (byte & 127) << shift; shift += 7
        if byte < 128: break
    return (out >> 1) ^ -(out & 1), at

def varints(raw, at, end):
    out, value, shift = [], 0, 0
    for byte in raw[at:end]:
        value |= (byte & 127) << shift
        if byte > 127:
            shift += 7
            if shift > 63: return out
        else: out.append((value >> 1) ^ -(value & 1)); value = shift = 0
    return out

def records(raw, schema, only=""):
    """Every record in a detail block as {name, t, run, fields...}. Unknown kinds and fields that a file lacks are left out."""
    at = 0
    while at < len(raw):
        size, at = take(raw, at)
        end = at + size
        if size <= 0 or end > len(raw): return
        since, at = take(raw, at); run, at = take(raw, at); many, at = take(raw, at)
        words = []
        for _ in range(min(max(many, 0), MOST_WORDS)):
            n, at = take(raw, at)
            if n < 0 or at + n > end: break
            words.append(plain(raw[at:at + n].decode("utf-8", "replace"))); at += n
        while at < end:
            kind, at = take(raw, at); when, at = take(raw, at); n, at = take(raw, at)
            stop = at + n
            if n < 0 or stop > end: break
            fields = schema.get(kind)
            if fields and only in ("", fields[0]):
                numbers = varints(raw, at, stop)
                out = {"name": fields[0], "t": since + when / 10, "run": run}
                i, rows = 0, 0
                for f in fields[1:]:
                    if i >= len(numbers): break
                    if f[0] == "*":
                        col = numbers[i:i + rows]; i += rows
                        if f[1] == "+":
                            last = 0
                            for j, v in enumerate(col): last += v; col[j] = last
                        if f[1] == "@": col = [words[v] if 0 <= v < len(words) else "?" for v in col]
                        out[f.lstrip("*+@")] = col
                        continue
                    v = numbers[i]; i += 1
                    if f == "n": rows = min(max(v, 0), len(numbers))
                    out[f.lstrip("@")] = (words[v] if 0 <= v < len(words) else "?") if f[0] == "@" else v
                yield out
            at = stop
        at = end

# --- Believing nothing ----------------------------------------------------------------

def plain(text, most=200):
    text = str(text)[:most]
    return text if text.isprintable() else "".join(c if c.isprintable() else " " for c in text)
def num(v, other=0.0): return float(v) if isinstance(v, (int, float)) and not isinstance(v, bool) and math.isfinite(v) and abs(v) < 1e12 else other
def dic(v): return v if isinstance(v, dict) else {}
def lis(v): return v if isinstance(v, list) else []
def numbers(d): return {k: num(v) for k, v in dic(d).items()}

def tame(v, deep=0):
    """What JSON gave us, without control letters, bottomless nesting or endless lists."""
    if deep > 8: return None
    if isinstance(v, dict): return {plain(k, 120): tame(x, deep + 1) for k, x in list(v.items())[:2000]}
    if isinstance(v, list): return [tame(x, deep + 1) for x in v[:2000]]
    if isinstance(v, str): return plain(v)
    return num(v) if isinstance(v, (int, float)) and not isinstance(v, bool) else v

def add(into, part, facts=False):
    for k, new in part.items():
        old = into.get(k)
        if isinstance(new, dict):
            if not isinstance(old, dict): old = into[k] = {}
            add(old, new, facts or k == "is")
        elif facts or old is None or isinstance(old, (str, bool)) or isinstance(new, str): into[k] = new
        elif isinstance(new, list) and isinstance(old, list): old.extend(new[:max(0, 2000 - len(old))])
        elif isinstance(new, (int, float)) and isinstance(old, (int, float)): into[k] = max(old, new) if k.startswith("max_") else old + new

def schema_of(session):
    out = dict(SCHEMA)
    for k, v in dic(dic(session.get("is")).get("schema")).items():
        if re.fullmatch(r"\d{1,3}", k) and lis(v) and all(isinstance(f, str) and re.fullmatch(r"[*+@]{0,2}\w{1,20}", f) for f in v): out[int(k)] = v
    return out

def read(path):
    """[{id, session, file, last, sums, detail}] in the order they were played, and how many spots were broken."""
    if os.path.getsize(path) > MOST_FILE: raise ValueError("too big for play data")
    with open(path, "rb") as f: data = f.read(MOST_FILE)
    if data[:8] != MAGIC: raise ValueError("not a play data file")
    number, out, broken = re.sub(r"[^A-Z0-9]", "?", data[8:16].decode("latin-1")), collections.OrderedDict(), 0
    for b in blocks(data):
        if b is None: broken += 1; continue
        kind, flags, session, raw = b
        s = out.setdefault(session, {"id": number, "session": session, "file": os.path.basename(path), "sums": {}, "detail": [], "pictures": [], "last": False})
        if kind == SUMS:
            try: part = tame(json.loads(raw))
            except (ValueError, RecursionError): broken += 1; continue
            if isinstance(part, dict): add(s["sums"], part)
        elif kind == DETAIL: s["detail"].append(raw)
        elif kind == PICTURE:
            size, at = take(raw, 0)
            try: about = tame(json.loads(raw[at:at + size])) if 0 < size < 2000 else None
            except (ValueError, RecursionError): about = None
            webp = raw[at + max(size, 0):]
            if isinstance(about, dict) and webp[:4] == b"RIFF" and webp[8:12] == b"WEBP" and len(s["pictures"]) < 5000: s["pictures"].append((about, webp))
            else: broken += 1
    if out: next(reversed(out.values()))["last"] = True
    return list(out.values()), broken

# --- Counting -------------------------------------------------------------------------

def med(xs):
    xs = sorted(xs)
    return float("nan") if not xs else xs[len(xs) // 2] if len(xs) % 2 else (xs[len(xs) // 2 - 1] + xs[len(xs) // 2]) / 2
def mean(xs): xs = [x for x in xs if x == x]; return sum(xs) / len(xs) if xs else float("nan")
def pct(a, b): return "%d%%" % round(100 * a / b) if b else "-"
def of(hist, part):
    """The value below which `part` of a {value: how often} lies."""
    left = part * sum(hist.values())
    for v in sorted(hist):
        left -= hist[v]
        if left <= 0: return v
    return float("nan")
def hist(d):
    out = collections.Counter()
    for k, v in numbers(d).items():
        try: out[float(k)] += v
        except ValueError: pass
    return out

def runs_of(sessions, only):
    out = []
    for s in sessions:
        device = dic(s["sums"].get("is"))
        for n, r in sorted(dic(s["sums"].get("runs")).items(), key=lambda kv: num(int(kv[0]) if kv[0].isdigit() else 0)):
            r = dic(r); info = dic(r.get("is"))
            if any(str({"version": device.get("v")}.get(k, info.get(k))) != v for k, v in only.items()): continue
            end = r.get("end") if r.get("end") in ("won", "lost", "left") else "open" if s["last"] else "cut"      # cut: the game was gone all of a sudden
            out.append({"s": s, "n": n, "r": r, "is": info, "world": str(info.get("world", "?")), "end": end, "secs": num(r.get("secs")),
                        "difficulty": int(num(info.get("difficulty"))), "class": str(info.get("class", "?"))})
    return out

def table(title, head, rows, most=12):
    if not rows: return
    print("\n" + title)
    rows = [[plain(c, 60) for c in r] for r in rows]
    wide = [max(len(str(r[i])) for r in [head] + rows[:most]) for i in range(len(head))]
    for r in [head] + rows[:most]: print("  " + "  ".join(str(c).ljust(w) if i == 0 else str(c).rjust(w) for i, (c, w) in enumerate(zip(r, wide))).rstrip())
    if len(rows) > most: print("  ... and %d more" % (len(rows) - most))

def groups(runs, key):
    out = collections.defaultdict(list)
    for r in runs: out[key(r)].append(r)
    return out

def lost_of(rs):
    """Health lost in a minute of fighting, in % of all they have. A last blow counts only for what was left."""
    part = mins = 0
    for r in rs:
        q = r["r"]; mins += num(q.get("fight_s")) / 60
        lost = sum(num(dic(v).get("hp")) for v in dic(q.get("hurt")).values()) - sum(max(num(dic(d).get("hit")) - num(dic(d).get("hp")), 0) for d in lis(q.get("deaths")))
        part += 100 * max(lost, 0) / max(num(q.get("max_hp")), 1)
    return "%.0f%%" % (part / mins) if mins else "-"

def outcome(name, rs):
    ends = collections.Counter(r["end"] for r in rs)
    return [name, len(rs), len({r["s"]["id"] for r in rs}), pct(ends["won"], ends["won"] + ends["lost"]), ends["left"], ends["cut"], "%.1f" % (med([r["secs"] for r in rs]) / 60), "%.1f" % mean([num(r["r"].get("downs")) for r in rs]), lost_of(rs)]
OUTCOME = ["runs", "people", "won", "left", "cut", "min", "falls", "lost/min"]

EDGES = [4, 6, 8, 10, 12, 14, 17, 20, 25, 30, 34, 40, 50, 67, 100, 150, 250, 500, 1000]
def frames(parts):
    h, worst = collections.Counter(), 0
    for p in parts:
        worst = max(worst, num(dic(p).get("max_ms")))
        for k, v in numbers(p).items():
            if k == "more": h[2000.0] += v
            elif re.fullmatch(r"<\d{1,4}", k): h[float(k[1:])] += v
    middle = lambda e: (e + ([0] + EDGES)[EDGES.index(int(e))]) / 2 if int(e) in EDGES else 1500
    n = sum(h.values())
    return n, sum(middle(e) * c for e, c in h.items()) / n if n else 0, of(h, 0.95), worst

def named(d): return DIFFICULTIES[d] if 0 <= d < len(DIFFICULTIES) else str(d)
def faller(d, exact):
    """The enemy and the code where the host wrote them down, or else the guess."""
    guess = plain(d.get("by", "?"), 60)
    return "%s, %s" % (plain(d.get("foe") or "nobody", 24), plain(d["code"], 40)) if d.get("code") else ("guess: " + guess if exact else guess)

def summary(sessions, runs, broken):
    people = {s["id"] for s in sessions}
    secs = sum(num(s["sums"].get("secs")) for s in sessions)
    facts = [dic(s["sums"].get("is")) for s in sessions]
    print("%d people, %d sessions, %.1f hours, %d missions. Versions %s." % (len(people), len(sessions), secs / 3600, len(runs), ", ".join(plain(v) for v in sorted({str(f.get("v", "?")) for f in facts}))))
    cut = [s for s in sessions if s["sums"].get("end") not in ("quit", "off", "paused") and not s["last"]]
    print("%d sessions ended without a goodbye (crash, power, or closed by force)%s." % (len(cut), "; %d broken spots in the files were skipped" % broken if broken else ""))
    order = sorted(groups(runs, lambda r: (r["world"], r["difficulty"])).items())
    table("Missions", ["world"] + OUTCOME, [outcome("%s, %s" % (k[0], named(k[1])), rs) for k, rs in order], 40)
    new = [r for r in runs if "rung" in r["is"]]      # 0.8.0 and later
    table("By boss of the world", ["world, boss"] + OUTCOME, [outcome("%s, %d %s%s" % (k[0], k[1] + 1, k[2], ", Hardcore" if k[3] else ""), rs) for k, rs in sorted(groups(new, lambda r: (r["world"], int(num(r["is"].get("rung"))), str(r["is"].get("boss", "?")), bool(r["is"].get("hard")))).items())], 40)
    def road(rs):
        roads = [dic(r["r"].get("road")) for r in rs]; glass = [dic(r["r"].get("shield")) for r in rs]; sold = collections.Counter()
        for q in roads: sold.update({str(k): num(v) for k, v in dic(q.get("stall")).items()})
        return [len(rs), "%.0f" % mean([num(q.get("coins")) for q in roads if q]), "%.0f" % mean([num(q.get("spent")) for q in roads if q]), "%.2f" % mean([num(q.get("masterworks")) for q in roads if q]), int(sum(num(q.get("springs")) for q in roads)),
                "%.1f" % mean([num(g.get("broke")) for g in glass if g]), pct(sum(num(g.get("gone_s")) for g in glass), sum(num(g.get("fight_s")) for g in glass)), " ".join("%s %d" % (plain(k), v) for k, v in sold.most_common(5)) or "-"]
    table("Coins, stall and own shield", ["difficulty", "runs", "coins", "spent", "masterworks", "springs", "shield broke", "without it", "sold"], [[named(k)] + road(rs) for k, rs in sorted(groups(new, lambda r: r["difficulty"]).items())])
    table("By class", ["class"] + OUTCOME, [outcome(k, rs) for k, rs in sorted(groups(runs, lambda r: r["class"]).items())])
    table("By party", ["size"] + OUTCOME, [outcome(k, rs) for k, rs in sorted(groups(runs, lambda r: int(num(r["is"].get("party")))).items())])
    table("By level", ["level"] + OUTCOME, [outcome("%d-%d" % (k * 5 + 1, k * 5 + 5), rs) for k, rs in sorted(groups(runs, lambda r: int(num(r["is"].get("level"), 1) - 1) // 5).items())])
    table("By body", ["body"] + OUTCOME, [outcome(k, rs) for k, rs in sorted(groups(runs, lambda r: " ".join(str(v) for v in dic(r["is"].get("body")).values())).items(), key=lambda kv: -len(kv[1]))], 6)
    falls = [(r, dic(d)) for r in runs for d in lis(r["r"].get("deaths"))]
    exact = any(d.get("code") for _, d in falls)
    rows = [["%s: %s" % k, len(ds), len({r["s"]["id"] for r, _ in ds}), "%.0f" % med([num(d.get("hit")) for _, d in ds]), "%.0f" % med([num(d.get("hp")) for _, d in ds]), "%.0f" % med([num(d.get("lost5")) for _, d in ds]), "%.0f" % med([num(d.get("foes")) for _, d in ds])]
            for k, ds in groups2(falls, lambda f: (f[0]["world"], faller(f[1], exact)))]
    table("What fells people", ["world: enemy/attack", "falls", "people", "last blow", "health before", "lost in 5 s", "foes"], rows)
    table("Where they fall", ["world, room", "falls", "people"], [["%s, %s" % k, len(ds), len({r["s"]["id"] for r, _ in ds})] for k, ds in groups2(falls, lambda f: (f[0]["world"], plain(f[1].get("room", "?"), 60)))], 8)
    gone = [r for r in runs if r["end"] in ("left", "cut")]
    last = lambda r: (list(dic(r["r"].get("rooms"))) or ["?"])[-1]
    table("Where they leave a mission", ["world, last room", "times", "after min"], [["%s, %s" % k, len(rs), "%.1f" % (med([r["secs"] for r in rs]) / 60)] for k, rs in groups2(gone, lambda r: (r["world"], last(r)))], 8)
    stuck = [(r["world"], plain(dic(d).get("room", "?"), 60)) for r in runs for d in lis(r["r"].get("stuck"))]
    table("Standing around for 45 s with nothing to fight", ["world, room", "times"], [["%s, %s" % k, n] for k, n in collections.Counter(stuck).most_common()], 8)
    fight = sum(num(r["r"].get("fight_s")) for r in runs) / 60 or 1
    hurt = collections.defaultdict(lambda: [0, 0, 0])
    for r in runs:
        for k, v in dic(r["r"].get("hurt")).items():
            v = numbers(v); h = hurt[k]; h[0] += v.get("n", 0); h[1] += v.get("hp", 0); h[2] = max(h[2], v.get("max_hit", 0))
    every = sum(h[1] for h in hurt.values())
    table("Health lost to", ["enemy/attack", "share", "blows", "middle", "biggest"], [[k, pct(h[1], every), "%d" % h[0], "%.0f" % (h[1] / max(h[0], 1)), "%.0f" % h[2]] for k, h in sorted(hurt.items(), key=lambda kv: -kv[1][1])])
    rolls = collections.Counter()
    for r in runs: rolls.update(numbers(r["r"].get("rolls")))
    n = rolls["n"]
    if n:
        print("\nRolls: %.1f a minute of fighting. Out of a warning %s, into a close call %s, with foes near %s, for nothing %s, hit all the same %s. %s were short (4th in a row or later)."
              % (n / fight, *(pct(rolls[k], n) for k in ("warned", "close", "near", "calm", "hit", "short"))))
    marks = collections.Counter()
    for r in runs:
        for v in dic(r["r"].get("marks")).values(): marks.update(numbers(v))
    react = collections.Counter()
    for r in runs: react.update(hist(r["r"].get("react")))
    if marks: print("Warnings stood on: %d. Walked off %s, rolled %s, hit %s, stayed unhurt %s. They begin to move after %.2f s (middle)." % (sum(marks.values()), *(pct(marks[k], sum(marks.values())) for k in ("left", "rolled", "hit", "stayed")), of(react, 0.5)))
    used, with_, by = collections.Counter(), collections.defaultdict(list), collections.defaultdict(lambda: [0, 0])
    for r in runs:
        used.update(numbers(r["r"].get("did")))
        for g in lis(r["is"].get("gadgets")) + [r["is"].get("ult")]: with_[str(g)].append(r)
        for k, v in dic(r["r"].get("by")).items(): by[k][0] += num(dic(v).get("n")); by[k][1] += num(dic(v).get("hp"))
    table("Gadgets, ultimates, belt", ["what", "used", "a mission", "runs with it", "won"], [[k, "%d" % c, "%.1f" % (c / max(len(with_[k]) or len(runs), 1)), len(with_[k]) or "-", pct(sum(r["end"] == "won" for r in with_[k]), len(with_[k]))] for k, c in used.most_common()], 30)
    waits = [num(x) for r in runs for x in lis(r["r"].get("ult_wait"))]
    if waits: print("  A ready ultimate waits %.0f s (middle)." % med(waits))
    table("Damage dealt with (heavy blows just after a gadget or ultimate count as theirs; the full force, also beyond what the enemy had left)", ["source", "share", "blows"], [[k, pct(v[1], sum(x[1] for x in by.values())), "%d" % v[0]] for k, v in sorted(by.items(), key=lambda kv: -kv[1][1])])
    for title, get in [("Perks", lambda r: dic(r["is"].get("perks"))), ("Gear", lambda r: [lis(v)[0] for v in dic(r["is"].get("gear")).values() if lis(v)])]:
        has = collections.defaultdict(list)
        for r in runs:
            for k in get(r): has[str(k)].append(r)
        table(title, ["what", "runs", "people", "won"], [[k, len(rs), len({r["s"]["id"] for r in rs}), pct(sum(r["end"] == "won" for r in rs), sum(r["end"] in ("won", "lost") for r in rs))] for k, rs in sorted(has.items(), key=lambda kv: -len(kv[1]))], 10)
    screens, dead, clicks, sets = collections.defaultdict(lambda: [0, 0]), collections.Counter(), collections.Counter(), collections.Counter()
    ended, failed, wrong, notes = collections.Counter(), collections.Counter(), collections.Counter(), []
    for s in sessions:
        q = s["sums"]
        for k, v in dic(q.get("screens")).items(): screens[k][0] += num(dic(v).get("n")); screens[k][1] += num(dic(v).get("s"))
        dead.update(numbers(q.get("dead"))); clicks.update(numbers(q.get("clicks")))
        sets.update("%s = %s" % (dic(c).get("key"), dic(c).get("to")) for c in lis(q.get("set")))
        ended.update(numbers(dic(q.get("net")).get("ended"))); failed.update(numbers(dic(q.get("net")).get("failed")))
        wrong.update(str(e) for e in lis(q.get("errors"))); notes += [(s, dic(n)) for n in lis(q.get("notes"))]
    table("Screens", ["screen", "minutes", "times", "s each"], [[k, "%.1f" % (v[1] / 60), "%d" % v[0], "%.0f" % (v[1] / max(v[0], 1))] for k, v in sorted(screens.items(), key=lambda kv: -kv[1][1])], 15)
    table("Clicks that did nothing", ["screen|what (places in tenths of the screen)", "times"], [[k, "%d" % c] for k, c in dead.most_common()])
    table("Buttons", ["screen|button", "times"], [[k, "%d" % c] for k, c in clicks.most_common()], 15)
    table("Settings changed to", ["setting", "times"], sorted(sets.items(), key=lambda kv: -kv[1]))
    ms = collections.defaultdict(list); machine = collections.defaultdict(list)
    for s in sessions:
        f = dic(s["sums"].get("is"))
        for k, v in dic(s["sums"].get("ms")).items():
            ms[k].append(v)
            if k not in ("menus", "loading", "results"): machine["%s, %s, %s" % (f.get("model") or f.get("os"), f.get("gpu"), dic(f.get("settings")).get("preset"))].append(v)
    for title, d in (("Milliseconds a frame, by place", ms), ("The same in missions, by device, graphics and quality", machine)):
        table(title, ["", "average", "95%", "worst", "frames"], [[k, "%.1f" % a, "%.0f" % p, "%.0f" % w, "%d" % n] for k, (n, a, p, w) in sorted(((k, frames(v)) for k, v in d.items()), key=lambda kv: -kv[1][1])], 15)
    load = [num(r["is"].get("load_s")) for r in runs]
    if load: print("\nLoading: a mission %.1f s (middle), %.1f s at worst; the start %.1f s (middle)." % (med(load), max(load), med([num(f.get("start_s")) for f in facts if "start_s" in f])))
    table("Parties ended", ["how", "times"], [[k, "%d" % c] for k, c in ended.most_common()])
    table("Couldn't join", ["why", "times"], [[k, "%d" % c] for k, c in failed.most_common()])
    table("Errors", ["what", "sessions"], [[k, c] for k, c in wrong.most_common()], 15)
    for s, n in notes[:40]: print("%s F8 note by %s, session %d at %d s: %s" % ("\n" if n is notes[0][1] else "", s["id"][:4], s["session"], num(n.get("t")), ", ".join("%s %s" % (k, plain(v)) for k, v in n.items() if k != "t")))

def rooms(sessions, runs):
    """How hard every room was: health lost there and the lowest it went, in % of all they have."""
    at = {(id(r["s"]), r["n"]): r for r in runs}; seen = collections.defaultdict(list)
    for s in {id(r["s"]): r["s"] for r in runs}.values():
        schema = schema_of(s["sums"]); stays, blows, health = (collections.defaultdict(list) for _ in range(3))
        for raw in s["detail"]:
            for x in records(raw, schema, "room"): stays[str(x["run"])].append((x["t"], str(x["name"])))
            for x in records(raw, schema, "hurt"): blows[str(x["run"])].append((x["t"], num(x.get("amount")), num(x.get("hp"))))
            for x in records(raw, schema, "path"):
                hp = lis(x.get("hp")); health[str(x["run"])] += [(x["t"] - len(hp) + 1 + i, v) for i, v in enumerate(hp)]
        for n, came in stays.items():
            r = at.get((id(s), n))
            if r is None: continue
            came.sort(); most = max(num(r["r"].get("max_hp")), 1); here = {}
            def room(t):
                name = next((k for when, k in reversed(came) if when <= t + 0.05), came[0][1])
                return here.setdefault(name, [0, 100])
            for t, hit, hp in blows[n]:
                h = room(t); left = max(hp - hit, 0); h[0] += 100 * (hp - left) / most; h[1] = min(h[1], 100 * left / most)
            for t, part in health[n]: h = room(t); h[1] = min(h[1], part)
            for name, v in dic(r["r"].get("rooms")).items():
                lost, low = here.get(name, (0, 100)); seen[(r["world"], plain(name, 40))].append((num(dic(v).get("s")), lost, low))
    place = lambda kv: (kv[0][0], int((re.match(r"\d{1,3}", kv[0][1]) or ["0"])[0]), kv[0][1])
    table("Rooms (health in % of all they have; middle values)", ["world, room", "missions", "seconds", "health lost", "lowest", "lowest of all"],
        [["%s, %s" % k, len(v), "%.0f" % med([x[0] for x in v]), "%.0f%%" % med([x[1] for x in v]), "%.0f%%" % med([x[2] for x in v]), "%.0f%%" % min(x[2] for x in v)] for k, v in sorted(seen.items(), key=place)], 80)

def finer(sessions, runs):
    """What only private test versions write down."""
    # Only the host of a private version knows these, so nobody else's fighting time may be counted in.
    known = [r for r in runs if dic(r["s"]["sums"].get("is")).get("alpha") and r["is"].get("host")]
    fight = sum(num(r["r"].get("fight_s")) for r in known) / 60 or 1
    if known: print("\nHealing, blows by their code and shots: from %d missions. %d left out (guests and ordinary versions, which can't know)." % (len(known), len(runs) - len(known)))
    def added(key):
        out = collections.defaultdict(lambda: [0, 0])
        for r in known:
            for k, v in dic(r["r"].get(key)).items(): out[k][0] += num(dic(v).get("n")); out[k][1] += num(dic(v).get("hp"))
        return sorted(out.items(), key=lambda kv: -kv[1][1])
    for title, key in (("Healing by source", "heals"), ("Damage given, by the code that dealt it", "given"), ("Damage taken, by the code that dealt it", "taken")):
        rows = added(key); every = sum(v[1] for _, v in rows)
        table(title, ["source", "share", "health", "times", "a fighting minute"], [[k, pct(v[1], every), "%.0f" % v[1], "%d" % v[0], "%.1f" % (v[1] / fight)] for k, v in rows], 20)
    arrows, far = collections.Counter(), collections.defaultdict(lambda: [0, 0])
    for r in known:
        a = dic(r["r"].get("arrows")); arrows.update(numbers(a))
        for k, v in dic(a.get("far")).items():
            if re.fullmatch(r"\d{1,3}", k): far[int(k)][0] += num(dic(v).get("n")); far[int(k)][1] += num(dic(v).get("hit"))
    n = arrows["n"]
    if n:
        print("\nArcher: %d shots, %s hit. Perfect: %s of all, and %s of those hit. Drawn for %.2f s on average, longest row of perfect shots %d." % (n, pct(arrows["hit"], n), pct(arrows["perfect"], n),
              pct(arrows["perfect_hit"], arrows["perfect"]), arrows["draw_s"] / n, max(num(dic(r["r"].get("arrows")).get("max_row")) for r in known)))
        table("Shots by distance", ["metres", "shots", "hit"], [["%d-%d" % (k, k + 3), "%d" % v[0], pct(v[1], v[0])] for k, v in sorted(far.items())])
    def answers(rs):
        said = collections.defaultdict(collections.Counter)
        for r in rs:
            for k, v in dic(r["r"].get("answers")).items(): said[plain(k, 20)][plain(v, 20)] += 1
        return [", ".join("%s %d" % x for x in said[k].most_common(4)) or "-" for k in ("hard", "fun", "annoyed")]
    def answered(title, key):
        table(title, ["", "missions", "won", "falls", "lost/min", "hard", "fun", "annoyed"], [[k, len(rs), *[outcome(k, rs)[i] for i in (3, 7, 8)], *answers(rs)] for k, rs in sorted(groups(runs, key).items())], 40)
    if any(dic(r["r"].get("answers")) for r in runs):
        answered("Answers after a mission, by world and difficulty (lost/min: health lost in a minute of fighting)", lambda r: "%s, %d %s" % (r["world"], r["difficulty"], named(r["difficulty"])))
        answered("Answers by class", lambda r: r["class"])
        answered("Answers by level", lambda r: "%03d-%03d" % ((int(num(r["is"].get("level"), 1)) - 1) // 5 * 5 + 1, (int(num(r["is"].get("level"), 1)) - 1) // 5 * 5 + 5))
    if any(lis(r["r"].get("bots")) for r in runs):
        helped = lambda r: "with bots" if lis(r["r"].get("bots")) else "without bots"
        answered("With and without bots", helped)
        answered("The same by world and difficulty", lambda r: "%s, %d %s, %s" % (r["world"], r["difficulty"], named(r["difficulty"]), helped(r)))
    rooms(sessions, runs)
    bots = [dict({"who": "%s %d" % (r["s"]["id"][:4], r["s"]["session"]), "mission": r["n"]}, **dic(b)) for r in runs for b in lis(r["r"].get("bots"))[:8]]
    if bots:
        keys = list(dict.fromkeys(k for b in bots for k in b))[:16]
        table("Bots", keys, [["%g" % b[k] if isinstance(b.get(k), float) else b.get(k, "-") for k in keys] for b in bots], 24)
    whys = collections.Counter(re.sub(r"\d+", "", plain(a.get("why", "?"), 30)) for s in sessions for a, _ in s["pictures"])
    if whys: print("\nPictures: %d, %.1f MB (--pictures=folder writes them out). %s" % (sum(whys.values()), sum(len(w) for s in sessions for _, w in s["pictures"]) / 1e6, ", ".join("%s %d" % x for x in whys.most_common(20))))

def write_pictures(folder, sessions):
    """The bytes as they are; nothing here opens them. Names are made of numbers and plain letters only."""
    n = 0
    for s in sessions:
        if not s["pictures"]: continue
        to = os.path.join(folder, "%s-%d" % (re.sub(r"[^A-Z0-9]", "x", s["id"][:4]), s["session"])); os.makedirs(to, exist_ok=True); used = set()
        for about, webp in s["pictures"]:
            name = base = "m%02d-%04ds-%s" % (min(max(int(num(about.get("run"))), 0), 999), min(max(int(num(about.get("t"))), 0), 999999), re.sub(r"[^a-z0-9-]", "", str(about.get("why", "")).lower())[:30] or "picture")
            i = 1
            while name in used: i += 1; name = "%s-%d" % (base, i)
            used.add(name); n += 1
            with open(os.path.join(to, name + ".webp"), "wb") as f: f.write(webp)
    print("\n%d pictures in %s" % (n, folder))

def groups2(items, key):
    out = collections.defaultdict(list)
    for i in items: out[key(i)].append(i)
    return sorted(out.items(), key=lambda kv: -len(kv[1]))

# --- How somebody fights: people beside test players ----------------------------------

def judge(r):
    """The same numbers tools/sim/report.py gets out of a diary."""
    q = r["r"]; mins = max(num(q.get("fight_s")) / 60, 0.01); press = collections.Counter(numbers(q.get("press")))
    ends = collections.Counter()
    for v in dic(q.get("marks")).values(): ends.update(numbers(v))
    marks, react = sum(ends.values()), hist(q.get("react"))
    return {"secs": max(r["secs"], 1), "won": r["end"] == "won", "fight_min": mins, "hurt_min": sum(num(dic(v).get("hp")) for v in dic(q.get("hurt")).values()) / max(num(q.get("max_hp"), 1), 1) * 100 / mins,
        "downs": num(q.get("downs")), "react": of(react, 0.5), "react_all": [v for v, c in react.items() for _ in range(min(int(c), 1000))], "marks": marks, "escaped": (ends["left"] + ends["rolled"]) / max(marks, 1),
        "dist": of(hist(q.get("dist")), 0.5) + 0.5, "att_s": press["attack"] / mins / 60, "roll_min": press["dodge"] / mins, "gad_min": (press["ability_1"] + press["ability_2"]) / mins,
        "ult_wait": med([num(x) for x in lis(q.get("ult_wait"))]), "still": num(q.get("still_s")) / max(num(q.get("fight_s")), 1), "ends": ends}

def players(runs, diaries):
    spec = importlib.util.spec_from_file_location("sim_report", os.path.join(os.path.dirname(os.path.realpath(__file__)), "..", "sim", "report.py"))
    sim = importlib.util.module_from_spec(spec); spec.loader.exec_module(sim)
    rows = collections.OrderedDict()
    for r in runs:
        test = lis(dic(r["s"]["sums"].get("is")).get("test"))
        rows.setdefault(" ".join(plain(x, 12) for x in test[:2]) if test else r["s"]["id"][:4] + " " + r["class"], []).append(judge(r))
    for f in diaries:
        for m in sim.missions(sim.read(f)): rows.setdefault(os.path.basename(f)[:-6], []).append(sim.judge(m))
    sim.table(rows.items())

# --- Tables and maps ------------------------------------------------------------------

def cell(v):
    v = json.dumps(v, ensure_ascii=False) if isinstance(v, (dict, list)) else v
    return "'" + v if isinstance(v, str) and v[:1] in "=+-@\t" else v      # a spreadsheet must not take it for a formula

def write_csv(folder, sessions, runs):
    os.makedirs(folder, exist_ok=True)
    def save(name, rows):
        keys = list(dict.fromkeys(k for r in rows for k in r))
        with open(os.path.join(folder, name), "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f); w.writerow(keys); w.writerows([cell(r.get(k, "")) for k in keys] for r in rows)
    save("missions.csv", [{"person": r["s"]["id"], "session": r["s"]["session"], "mission": r["n"], "end": r["end"], **r["is"], **{k: v for k, v in r["r"].items() if k not in ("is", "end", "deaths")}} for r in runs])
    save("falls.csv", [{"person": r["s"]["id"], "session": r["s"]["session"], "mission": r["n"], "world": r["world"], "difficulty": r["difficulty"], "class": r["class"], "level": r["is"].get("level"), **dic(d)} for r in runs for d in lis(r["r"].get("deaths"))])
    save("sessions.csv", [{"person": s["id"], "session": s["session"], "end": s["sums"].get("end", ""), "secs": s["sums"].get("secs"), **{k: v for k, v in dic(s["sums"].get("is")).items() if k != "schema"}} for s in sessions])

def heat(folder, runs):
    """Every level is laid out anew, so places are measured from the middle of their room: one square per room."""
    from PIL import Image, ImageDraw
    os.makedirs(folder, exist_ok=True)
    paths = collections.defaultdict(collections.Counter)
    for s in {id(r["s"]): r["s"] for r in runs}.values():
        for raw in s["detail"]:
            for rec in records(raw, schema_of(s["sums"]), "path"):
                if "z" in rec: paths[(id(s), str(rec["run"]))].update(zip(rec["x"], rec["z"]))
    middle = lambda r: [(k, *(num(dic(dic(v).get("is")).get(f)) for f in "xzr")) for k, v in list(dic(r["r"].get("rooms")).items())[:30]]
    for world, rs in groups(runs, lambda r: r["world"]).items():
        sizes = {}
        for r in rs: sizes.update({k: m for k, _, _, m in middle(r)})
        SIDE = int(min(max(max(sizes.values(), default=0) + 5, 12), 40)); PX = 400 // (2 * SIDE + 1)      # metres to each side, pixels a metre
        wide = (2 * SIDE + 1) * PX
        seen, falls = collections.defaultdict(collections.Counter), collections.defaultdict(list)
        for r in rs:
            rooms = middle(r)
            for (x, z), c in paths[(id(r["s"]), r["n"])].items():
                near = min(rooms, key=lambda m: (m[1] - x) ** 2 + (m[2] - z) ** 2 - m[3] ** 2, default=None)
                if near and abs(x - near[1]) <= SIDE and abs(z - near[2]) <= SIDE: seen[near[0]][(int(x - near[1]), int(z - near[2]))] += c
            for d in lis(r["r"].get("deaths")):
                for k, x, z, _ in rooms:
                    if k == dic(d).get("room"): falls[k].append((num(d.get("x")) - x, num(d.get("z")) - z))
        names = sorted(set(seen) | set(falls), key=lambda k: (int(re.match(r"\d*", k)[0] or 0), k))[:24]
        if not names: continue
        cols = min(4, len(names)); lines = -(-len(names) // cols)
        img = Image.new("RGB", (cols * (wide + 12) + 12, lines * (wide + 34) + 52), (250, 248, 244)); d = ImageDraw.Draw(img)
        d.text((12, 8), "%s: %d missions, %d people. Darker: more seconds spent there. Red crosses: falls. Circle: the room. A square is one metre, a panel %d; x to the right, z down." % (plain(world, 30), len(rs), len({r["s"]["id"] for r in rs}), 2 * SIDE + 1), fill=(40, 34, 48))
        for i, k in enumerate(names):
            left, top = 12 + i % cols * (wide + 12), 46 + i // cols * (wide + 34)
            most = math.log1p(max(seen[k].values(), default=1))
            d.text((left, top - 14), "%s: %d s, %d falls" % (plain(k, 30), sum(seen[k].values()), len(falls[k])), fill=(40, 34, 48))
            d.rectangle((left, top, left + wide, top + wide), fill=(255, 255, 255), outline=(200, 194, 186))
            m, c = sizes.get(k, 0) * PX, (left + wide / 2, top + wide / 2)
            if 0 < m <= wide: d.ellipse((c[0] - m, c[1] - m, c[0] + m, c[1] + m), outline=(214, 206, 196), width=2)
            for (x, z), c in seen[k].items():
                part = 0.12 + 0.88 * math.log1p(c) / most
                x, y = left + (x + SIDE) * PX, top + (z + SIDE) * PX
                d.rectangle((x, y, x + PX - 1, y + PX - 1), fill=tuple(int(a + (b - a) * part) for a, b in zip((226, 238, 250), (16, 50, 110))))
            for x, z in falls[k]:
                if abs(x) <= SIDE and abs(z) <= SIDE:
                    x, y = left + (x + SIDE + 0.5) * PX, top + (z + SIDE + 0.5) * PX
                    for a in (-5, 5): d.line((x - 5, y - a, x + 5, y + a), fill=(214, 40, 40), width=3)
        img.save(os.path.join(folder, "heat-%s.png" % (re.sub(r"[^a-z0-9_]", "", world.lower())[:20] or "world")))

if __name__ == "__main__":
    files, want, only = [], {}, {}
    for a in sys.argv[1:]:
        k, _, v = a[2:].partition("=")
        if not a.startswith("--"): files.append(a)
        elif k in ("world", "class", "version"): only[k] = v
        elif k in ("json", "csv", "heat", "players", "pictures"): want[k] = v
        else: sys.exit("Unknown: " + a + "\n" + __doc__)
    if not files: sys.exit(__doc__)
    best, broken = collections.OrderedDict(), 0
    for f in files:
        if f.endswith(".jsonl"): continue
        try: got, bad = read(f)
        except (OSError, ValueError) as e: print("%s: %s" % (plain(f), e), file=sys.stderr); continue
        broken += bad
        for s in got:      # somebody may send the same sessions again later
            old = best.get((s["id"], s["session"]))
            if old is None or num(s["sums"].get("secs")) >= num(old["sums"].get("secs")): best[(s["id"], s["session"])] = s
    sessions = list(best.values()); runs = runs_of(sessions, only)
    if "players" in want: players(runs, [f for f in files if f.endswith(".jsonl")])
    else: summary(sessions, runs, broken); finer(sessions, runs)
    if "json" in want:
        with open(want["json"], "w", encoding="utf-8") as f: json.dump([{k: s[k] for k in ("id", "session", "file", "sums")} | {"records": [x for raw in s["detail"] for x in records(raw, schema_of(s["sums"]))]} for s in sessions], f, ensure_ascii=False)
    if "pictures" in want: write_pictures(want["pictures"], sessions)
    if "csv" in want: write_csv(want["csv"], sessions, runs)
    if "heat" in want: heat(want["heat"], runs)
