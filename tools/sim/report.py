#!/usr/bin/env python3
"""Reads play diaries (game/scripts/diary.gd, tests only) and says how somebody plays. For the data of playtesters, and to
compare both, use tools/telemetry/report.py --players, which takes diaries too.
   tools/sim/report.py file.jsonl ...            one line per mission, and one row per diary
   tools/sim/report.py --menus file.jsonl        where the time outside missions went, presses on nothing, notes"""
import json, statistics as st, sys, os, collections

def read(path):
    out = []
    for line in open(path, encoding="utf-8"):
        try: out.append(json.loads(line))
        except ValueError: pass          # the last line of a crash
    return out

def med(xs): return st.median(xs) if xs else float("nan")

def missions(rows):
    now = None
    for r in rows:
        t, what, d = r[0], r[1], r[2:]
        if what == "mission":
            if now: yield now
            now = {"info": d[0], "from": t, "to": t, "won": None, "rows": []}
        elif now:
            now["to"] = t
            now["rows"].append(r)
            if what == "over":
                now["won"] = d[0]; now["tally"] = d[1]
                yield now; now = None
    if now: yield now

def judge(m):
    by = collections.defaultdict(list)
    for r in m["rows"]: by[r[1]].append(r)
    secs = max(m["to"] - m["from"], 1)
    at = [r for r in by["at"] if r[7 - 0] is not None]
    fight = [r for r in by["at"] if r[6] and r[7] >= 0 and r[7] < 12]      # somebody within twelve metres
    mins = max(len(fight) * 0.25 / 60, 0.01)
    marks = [r[2:] for r in by["mark"]]
    react = [x[2] for x in marks if x[2] >= 0 and x[4] != "hit"]
    ends = collections.Counter(x[4] for x in marks)
    press = collections.Counter(r[2] for r in by["press"])
    hp = max([r[4] for r in by["hurt"]] or [1])
    return {"secs": secs, "won": m["won"], "fight_min": mins, "hurt_min": sum(r[2] for r in by["hurt"]) / hp * 100 / mins, "downs": len(by["down"]),
        "react": med(react), "marks": len(marks), "escaped": (ends["left"] + ends["rolled"]) / max(len(marks), 1), "dist": med([r[7] for r in fight]),
        "att_s": press["attack"] / mins / 60, "roll_min": press["dodge"] / mins, "gad_min": (press["ability_1"] + press["ability_2"]) / mins,
        "ult_wait": med([r[2] for r in by["ult_waited"]]), "still": sum(1 for r in fight if r[9] < 0.5) / max(len(fight), 1),
        "belt": sum(press["belt_%d" % i] for i in range(1, 5)), "stuck": len(by["helped_on"]), "react_all": react, "ends": ends}

HEAD = "%-26s %4s %4s %6s %8s %5s %6s %5s %7s %5s %6s %6s %6s %8s %6s"
def table(rows):
    print(HEAD % ("who", "runs", "won", "secs", "hurt/min", "downs", "react", "marks", "escaped", "dist", "att/s", "roll/m", "gad/m", "ult_wait", "still"))
    for name, js in rows:
        a = lambda k: st.mean([j[k] for j in js if j[k] == j[k]] or [float("nan")])
        print("%-26s %4d %3d%% %6.0f %7.0f%% %5.1f %6.2f %5.0f %6.0f%% %5.1f %6.1f %6.1f %6.1f %8.1f %5.0f%%" % (name[:26], len(js), 100 * sum(bool(j["won"]) for j in js) / len(js),
            a("secs"), a("hurt_min"), a("downs"), med([x for j in js for x in j["react_all"]]), a("marks"), 100 * a("escaped"), a("dist"), a("att_s"), a("roll_min"), a("gad_min"), a("ult_wait"), 100 * a("still")))

def menus(rows):
    spent, last, where = collections.Counter(), 0, ""
    for r in rows:
        if r[1] == "screen":
            spent[where] += r[0] - last; last, where = r[0], r[2]
    spent[where] += rows[-1][0] - last
    print("Seconds per screen:", dict((k or "start", round(v)) for k, v in spent.most_common(12)))
    nothing = collections.Counter(r[3] for r in rows if r[1] == "click" and (r[2] == "" or r[4:5] == [True]))
    print("Presses on nothing or on something switched off:", dict(nothing.most_common(10)))
    print("Buttons pressed:", collections.Counter(r[2] for r in rows if r[1] == "click" and r[2]).most_common(25))
    for r in rows:
        if r[1] == "note": print("NOTE at %.0f s:" % r[0], r[2:])
    slow = [r for r in rows if r[1] == "pace" and r[3] > 50]
    pace = [r[2] for r in rows if r[1] == "pace"]
    print("Frames: %.1f ms in the middle, %d of %d stretches had one over 50 ms, worst %.0f" % (med(pace), len(slow), len(pace), max([r[3] for r in slow] or [0])))

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--menus" in sys.argv:
        for f in args: print("==", os.path.basename(f)); menus(read(f))
    else:
        groups = collections.OrderedDict()
        for f in args:
            rows = read(f)
            for m in missions(rows):
                name = os.path.basename(f)[:-6]
                if "--by" in sys.argv: name = "_".join(name.split("_")[:2])
                groups.setdefault(name, []).append(judge(m))
        table(groups.items())
