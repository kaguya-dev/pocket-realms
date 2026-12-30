#!/bin/bash
# Cuts the moments of tools/trailer/bot08.py out of the filmed missions (build/short/raw/o_1 ... o_10, t_7, t_8, 30 pictures a second),
# doubles their pictures to 60 and notes the health at each one.   tools/trailer/bot_clips.sh
cd "$(dirname "$0")/../../build/short" || exit 1
CLIPS="open:2:387.35:2.2 mode1:3:350.5:2.2 mode2:4:81.4:2.2 p1:1:338.6:1.2 p2:2:355.0:1.2 p3:3:610.4:1.2 p4:4:123.4:1.2 p5:5:332.4:1.2 p6:6:400.4:1.2
 p7:7:468.2:4.2 p8:8:394.6:4.2 p9:9:349.7:1.2 p10:10:325.4:1.2 score:3:584.0:3.2 bot:4:480.0:2.2 end1:6:317.0:1.9 end2:10:105.0:1.9 end3:5:140.0:1.9"
film() { case $1 in 7|8) echo t_$1;; *) echo o_$1;; esac; }      # the two defeats end in a film from above (--above=SECONDS): the same mission up to the fall
export -f film
for c in $CLIPS; do echo "${c//:/ }"; done | xargs -P 5 -L1 bash -c 'ffmpeg -nostdin -v error -y -ss $2 -t $3 -i raw/$(film $1).mkv -r 60 -c:v libx264 -preset ultrafast -qp 10 -pix_fmt yuv420p raw/b_$0.mkv'
python3 - $CLIPS <<'P'
import json, sys
out = {}
for c in sys.argv[1:]:
    name, game, at, long = c.split(":"); a = round(float(at) * 30); film = ("t_" if game in "78" else "o_") + game; rows = [r.split(",") for r in open(f"raw/{film}.csv")]
    try: spots = [[float(v) for v in r.split(",")[1:]] for r in open(f"raw/{film}.spots") if r.count(",") == 2]      # where its head is, 0 to 1
    except OSError: spots = []
    out["b_" + name + "_at"] = spots[a:a + round(float(long) * 30)]
    out["b_" + name] = [float(r[1]) for r in rows[a:a + round(float(long) * 30)] if len(r) == 9]
json.dump(out, open("bot_health.json", "w"))
P
