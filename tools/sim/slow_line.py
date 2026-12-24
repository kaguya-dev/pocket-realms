#!/usr/bin/env python3
"""A slow connection on this PC, for tests: passes UDP on, every packet later.
   slow_line.py <port guests use> <port of the host> <milliseconds one way> [seconds to run]"""
import heapq, select, socket, sys, time
front, back, late = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]) / 1000
end = time.time() + float(sys.argv[4]) if len(sys.argv) > 4 else float("inf")
door = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); door.bind(("127.0.0.1", front))
ways, whose, queue, n = {}, {}, [], 0      # guest address -> its own socket to the host, and back
while time.time() < end:
    wait = max(0.0, queue[0][0] - time.time()) if queue else 0.2
    for s in select.select([door, *whose], [], [], min(wait, 0.2))[0]:
        try: data, who = s.recvfrom(65535)
        except ConnectionError: continue
        n += 1
        if s is door:
            if who not in ways:
                ways[who] = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); ways[who].bind(("127.0.0.1", 0)); whose[ways[who]] = who
            heapq.heappush(queue, (time.time() + late, n, ways[who], data, ("127.0.0.1", back)))
        else:
            heapq.heappush(queue, (time.time() + late, n, door, data, whose[s]))
    while queue and queue[0][0] <= time.time():
        _, _, s, data, to = heapq.heappop(queue)
        try: s.sendto(data, to)
        except OSError: pass
