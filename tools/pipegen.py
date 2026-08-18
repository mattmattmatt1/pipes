"""Path-based pipe puzzle generator.

Every cell is a pipe. Hidden in that jumble is one intended walk from
source to sink. Extra pieces are decoys: they look like they belong, but
their solution orientation never bridges the true path, so "rotate until
something connects" does not work.

1. Carve a self-avoiding walk S -> T with a minimum Manhattan gap.
2. Carve long fake walks that fork off the true path and head toward
   the drain, then die short of it. Leftovers become more walks, never
   a bush of one-tile stubs. A fake walk that touches the real path is
   not allowed to touch the sink, so it cannot become a second S-T route.
3. Count connecting orientations with a constraint solver. Reject boards
   that are adjacent, already solved, or have too many solutions.

A "kiss" is two path cells that share a grid edge but are not consecutive
on the walk. Opening both ports across a kiss is a natural shortcut.
Early levels forbid kisses (unique solution). Later levels allow a few.
"""

from __future__ import annotations

import random
N, E, S, W = 1, 2, 4, 8
OPP = {N: S, S: N, E: W, W: E}
DELTA = {N: (0, -1), E: (1, 0), S: (0, 1), W: (-1, 0)}
BASE = {0: N | S, 1: N | E, 2: N | E | S, 3: N | E | S | W, 4: E, 5: 0}
KIND_EMPTY = 5
KIND_CAP = 4


def rotate_mask(mask: int, turns: int) -> int:
    m = mask
    for _ in range(turns % 4):
        nm = 0
        if m & N:
            nm |= E
        if m & E:
            nm |= S
        if m & S:
            nm |= W
        if m & W:
            nm |= N
        m = nm
    return m


def rot_to_match(base: int, target: int) -> int:
    for r in range(4):
        if rotate_mask(base, r) == target:
            return r
    raise ValueError(f"cannot rotate {base} to {target}")


def kind_and_rot(mask: int) -> tuple[int, int]:
    bits = bin(mask).count("1")
    if bits == 0:
        return KIND_EMPTY, 0
    if bits == 1:
        return KIND_CAP, rot_to_match(BASE[4], mask)
    if bits == 2:
        if mask in (N | S, E | W):
            return 0, rot_to_match(BASE[0], mask)
        return 1, rot_to_match(BASE[1], mask)
    if bits == 3:
        return 2, rot_to_match(BASE[2], mask)
    return 3, 0


def neighbors(x: int, y: int, w: int, h: int):
    for d, (dx, dy) in DELTA.items():
        nx, ny = x + dx, y + dy
        if 0 <= nx < w and 0 <= ny < h:
            yield nx, ny, d


def dir_from(a: tuple[int, int], b: tuple[int, int]) -> int:
    dx, dy = b[0] - a[0], b[1] - a[1]
    if dx == 1 and dy == 0:
        return E
    if dx == -1 and dy == 0:
        return W
    if dx == 0 and dy == 1:
        return S
    if dx == 0 and dy == -1:
        return N
    raise ValueError(f"not adjacent: {a} {b}")


def manhattan(a: tuple[int, int], b: tuple[int, int]) -> int:
    return abs(a[0] - b[0]) + abs(a[1] - b[1])


def border_cells(w: int, h: int) -> list[tuple[int, int]]:
    cells = []
    for x in range(w):
        cells.append((x, 0))
        if h > 1:
            cells.append((x, h - 1))
    for y in range(1, h - 1):
        cells.append((0, y))
        if w > 1:
            cells.append((w - 1, y))
    return cells


def path_masks(path: list[tuple[int, int]]) -> dict[tuple[int, int], int]:
    masks: dict[tuple[int, int], int] = {}
    for i, cell in enumerate(path):
        m = 0
        if i > 0:
            m |= dir_from(cell, path[i - 1])
        if i + 1 < len(path):
            m |= dir_from(cell, path[i + 1])
        masks[cell] = m
    return masks


def kiss_count(path: list[tuple[int, int]]) -> int:
    index = {c: i for i, c in enumerate(path)}
    kisses = 0
    for i, (x, y) in enumerate(path):
        for nx, ny, _d in ((x + 1, y, E), (x, y + 1, S)):
            if (nx, ny) not in index:
                continue
            j = index[(nx, ny)]
            if abs(i - j) != 1:
                kisses += 1
    return kisses


def turn_count(path: list[tuple[int, int]]) -> int:
    turns = 0
    for i in range(1, len(path) - 1):
        ax, ay = path[i][0] - path[i - 1][0], path[i][1] - path[i - 1][1]
        bx, by = path[i + 1][0] - path[i][0], path[i + 1][1] - path[i][1]
        if (ax, ay) != (bx, by):
            turns += 1
    return turns


def extra_kisses(path: list[tuple[int, int]], nxt: tuple[int, int], w: int, h: int) -> int:
    if not path:
        return 0
    pred = path[-1]
    extra = 0
    path_set = set(path)
    for nx, ny, _d in neighbors(nxt[0], nxt[1], w, h):
        if (nx, ny) in path_set and (nx, ny) != pred:
            extra += 1
    return extra


def walk_path(
    w: int,
    h: int,
    rng: random.Random,
    min_len: int,
    max_len: int,
    min_sep: int,
    max_kisses: int,
) -> list[tuple[int, int]] | None:
    """Random self-avoiding walk. Prefers long, turning routes with a far sink."""
    starts = border_cells(w, h)
    rng.shuffle(starts)
    best: list[tuple[int, int]] | None = None
    best_score = -10**9
    attempts = 0

    def consider(path: list[tuple[int, int]]) -> None:
        nonlocal best, best_score
        if len(path) < min_len:
            return
        if manhattan(path[0], path[-1]) < min_sep:
            return
        if kiss_count(path) > max_kisses:
            return
        sep = manhattan(path[0], path[-1])
        score = len(path) * 4 + turn_count(path) * 3 + sep * 5 - kiss_count(path)
        # Prefer terminals on opposite sides of the board.
        sx, sy = path[0]
        tx, ty = path[-1]
        if (sx == 0 and tx == w - 1) or (sx == w - 1 and tx == 0):
            score += 6
        if (sy == 0 and ty == h - 1) or (sy == h - 1 and ty == 0):
            score += 6
        if score > best_score:
            best_score = score
            best = list(path)

    def dfs(path: list[tuple[int, int]], used: set[tuple[int, int]], kisses: int) -> None:
        nonlocal attempts
        attempts += 1
        if attempts > 4500:
            return
        consider(path)
        if len(path) >= max_len:
            return
        x, y = path[-1]
        opts = [(nx, ny) for nx, ny, _d in neighbors(x, y, w, h) if (nx, ny) not in used]
        rng.shuffle(opts)
        # Prefer continuing into open space, then turning.
        def key(n: tuple[int, int]) -> tuple[int, int, int]:
            add = extra_kisses(path, n, w, h)
            open_n = sum(1 for a, b, _d in neighbors(n[0], n[1], w, h) if (a, b) not in used)
            turning = 0
            if len(path) >= 2:
                px, py = path[-2]
                incoming = (x - px, y - py)
                outgoing = (n[0] - x, n[1] - y)
                turning = 1 if incoming != outgoing else 0
            return (add, -turning, -open_n)

        opts.sort(key=key)
        for n in opts:
            add = extra_kisses(path, n, w, h)
            if kisses + add > max_kisses:
                continue
            used.add(n)
            path.append(n)
            dfs(path, used, kisses + add)
            path.pop()
            used.remove(n)
            if attempts > 4500:
                return

    for start in starts[: max(4, len(starts))]:
        attempts = 0
        dfs([start], {start}, 0)
        if best is not None and len(best) >= min_len and attempts > 800:
            break
    return best


def flood(level: dict, use_r: str = "r") -> set[tuple[int, int]]:
    w, h = level["w"], level["h"]
    cells = level["cells"]
    sx, sy = level["source"]
    seen: set[tuple[int, int]] = {(sx, sy)}
    stack = [(sx, sy)]
    while stack:
        x, y = stack.pop()
        cell = cells[y * w + x]
        kind = int(cell["k"])
        mask = rotate_mask(BASE.get(kind, 0), int(cell[use_r]))
        for nx, ny, d in neighbors(x, y, w, h):
            if (nx, ny) in seen or not (mask & d):
                continue
            other = cells[ny * w + nx]
            om = rotate_mask(BASE.get(int(other["k"]), 0), int(other[use_r]))
            if om & OPP[d]:
                seen.add((nx, ny))
                stack.append((nx, ny))
    return seen


def count_solutions(
    kinds: list[int],
    w: int,
    h: int,
    src: tuple[int, int],
    sink: tuple[int, int],
    cap: int = 8,
    node_budget: int = 160_000,
) -> tuple[int, int]:
    """Count orientations that connect source to sink.

    Returns (solution_count_capped, shortest_connecting_len).
    shortest_connecting_len is 0 if none found.
    """
    n = w * h
    rot = [-1] * n
    sink_i = sink[1] * w + sink[0]
    src_i = src[1] * w + src[0]
    count = 0
    nodes = 0
    shortest = 10**9

    def ports_of(i: int, r: int) -> int:
        return rotate_mask(BASE.get(kinds[i], 0), r)

    def viable(i: int, required: int) -> list[int]:
        out = []
        seen_masks: set[int] = set()
        for r in range(4):
            p = ports_of(i, r)
            if (p & required) != required:
                continue
            if p in seen_masks:
                continue
            seen_masks.add(p)
            out.append(r)
        return out

    def flood_partial() -> tuple[set[int], dict[int, int]]:
        seen = {src_i}
        q = [src_i]
        req: dict[int, int] = {}
        while q:
            i = q.pop()
            x, y = i % w, i // w
            p = ports_of(i, rot[i])
            for d, (dx, dy) in DELTA.items():
                if not (p & d):
                    continue
                nx, ny = x + dx, y + dy
                if not (0 <= nx < w and 0 <= ny < h):
                    continue
                j = ny * w + nx
                if kinds[j] == KIND_EMPTY:
                    continue
                if rot[j] < 0:
                    req[j] = req.get(j, 0) | OPP[d]
                    continue
                if j in seen:
                    continue
                if ports_of(j, rot[j]) & OPP[d]:
                    seen.add(j)
                    q.append(j)
        return seen, req

    def rec() -> None:
        nonlocal count, nodes, shortest
        if count >= cap or nodes > node_budget:
            return
        nodes += 1
        seen, req = flood_partial()
        if sink_i in seen:
            count += 1
            shortest = min(shortest, len(seen))
            return
        if not req:
            return
        cell = min(req, key=lambda j: (len(viable(j, req[j])), j))
        options = viable(cell, req[cell])
        if not options:
            return
        for r in options:
            rot[cell] = r
            rec()
            rot[cell] = -1
            if count >= cap or nodes > node_budget:
                return

    for r in viable(src_i, 0):
        if ports_of(src_i, r) == 0:
            continue
        rot[src_i] = r
        rec()
        rot[src_i] = -1
        if count >= cap:
            break
    if shortest == 10**9:
        shortest = 0
    return count, shortest


def _adjacent_set(cell: tuple[int, int], targets: set[tuple[int, int]], w: int, h: int) -> bool:
    x, y = cell
    for nx, ny, _d in neighbors(x, y, w, h):
        if (nx, ny) in targets:
            return True
    return False


def _touches_path(cell: tuple[int, int], path_set: set[tuple[int, int]], w: int, h: int) -> bool:
    return _adjacent_set(cell, path_set, w, h)


def _apply_walk_masks(masks: dict[tuple[int, int], int], walk: list[tuple[int, int]]) -> None:
    for cell, bits in path_masks(walk).items():
        masks[cell] = bits


def _fake_opts(
    cell: tuple[int, int],
    unused_set: set[tuple[int, int]],
    used: set[tuple[int, int]],
    sink: tuple[int, int],
    w: int,
    h: int,
    avoid_sink: bool,
) -> list[tuple[int, int]]:
    sink_set = {sink}
    out: list[tuple[int, int]] = []
    for nx, ny, _d in neighbors(cell[0], cell[1], w, h):
        n = (nx, ny)
        if n not in unused_set or n in used or n == sink:
            continue
        if avoid_sink and _adjacent_set(n, sink_set, w, h):
            continue
        out.append(n)
    return out


def _grow_fake_walk(
    start: tuple[int, int],
    unused_set: set[tuple[int, int]],
    claimed: set[tuple[int, int]],
    sink: tuple[int, int],
    path_set: set[tuple[int, int]],
    rng: random.Random,
    min_len: int,
    max_len: int,
    w: int,
    h: int,
    avoid_sink: bool,
) -> list[tuple[int, int]]:
    """Backtracking corridor. Prefers long snakes toward the drain."""
    del path_set
    best: list[tuple[int, int]] = [start]
    budget = {"n": 0, "cap": 900}

    def dfs(walk: list[tuple[int, int]], used: set[tuple[int, int]]) -> None:
        if len(walk) > len(best):
            best.clear()
            best.extend(walk)
        if len(walk) >= max_len or budget["n"] > budget["cap"]:
            return
        x, y = walk[-1]
        opts = _fake_opts((x, y), unused_set, used, sink, w, h, avoid_sink)
        rng.shuffle(opts)
        opts.sort(key=lambda n: (manhattan(n, sink), rng.random()))
        for n in opts:
            budget["n"] += 1
            used.add(n)
            walk.append(n)
            dfs(walk, used)
            walk.pop()
            used.remove(n)
            if len(best) >= max_len or budget["n"] > budget["cap"]:
                return

    used = set(claimed)
    used.add(start)
    dfs([start], used)
    if len(best) < min_len:
        return []
    return best


def fill_decoy_forest(
    w: int,
    h: int,
    path: list[tuple[int, int]],
    rng: random.Random,
    fake_min: int = 3,
    fake_count: int = 1,
) -> dict[tuple[int, int], int]:
    """Long path-shaped decoys that die short of the drain, then leftover crumbs.

    A walk that forks off the true path is never allowed to touch the sink,
    so rotating into the decoy cannot invent a second source-to-drain route.
    """
    path_set = set(path)
    sink = path[-1]
    unused = [(x, y) for y in range(h) for x in range(w) if (x, y) not in path_set]
    unused_set = set(unused)
    claimed: set[tuple[int, int]] = set()
    masks: dict[tuple[int, int], int] = {}

    ranked: list[tuple[int, int, tuple[int, int]]] = []
    for cell in unused:
        if not _touches_path(cell, path_set, w, h):
            continue
        if _adjacent_set(cell, {sink}, w, h):
            continue
        touch_at = [i for i, p in enumerate(path) if manhattan(cell, p) == 1]
        if not touch_at:
            continue
        earliest = min(touch_at)
        toward = 0 if manhattan(cell, sink) <= manhattan(path[earliest], sink) else 1
        ranked.append((earliest, toward, cell))
    ranked.sort()

    fake_max = max(fake_min + 2, min(len(unused) - 1, max(int(len(path) * 1.1), int(len(unused) * 0.65))))
    fakes = 0
    for _earliest, _toward, start in ranked:
        if fakes >= fake_count or start in claimed:
            continue
        need = fake_min if w * h >= 16 else 2
        walk = _grow_fake_walk(
            start, unused_set, claimed, sink, path_set, rng,
            need, fake_max, w, h, avoid_sink=True,
        )
        if len(walk) < need:
            continue
        claimed.update(walk)
        _apply_walk_masks(masks, walk)
        fakes += 1

    leftover = [c for c in unused if c not in claimed]
    rng.shuffle(leftover)
    # Interior leftovers may form long walks that never fork off the true path.
    for start in leftover:
        if start in claimed:
            continue
        if _touches_path(start, path_set, w, h):
            continue
        walk = _grow_fake_walk(
            start, unused_set, claimed, sink, path_set, rng,
            3, max(6, fake_min), w, h, avoid_sink=False,
        )
        if len(walk) < 3:
            continue
        claimed.update(walk)
        _apply_walk_masks(masks, walk)

    # Path-adjacent leftovers stay sealed — no one-tile decoy forks.

    for cell in unused:
        if cell in masks and masks[cell] != 0:
            continue
        forbidden = {
            d
            for nx, ny, d in neighbors(cell[0], cell[1], w, h)
            if (nx, ny) in path_set or (nx, ny) == sink
        }
        choices = [d for d in (N, E, S, W) if d not in forbidden] or [N, E, S, W]
        masks[cell] = rng.choice(choices)
    return masks


def scramble_cells(cells: list[dict], rng: random.Random, n_wrong: int | None) -> None:
    playable = [c for c in cells if int(c["k"]) != KIND_EMPTY]
    if not playable:
        return
    if n_wrong is None:
        for c in playable:
            extra = rng.choice([1, 2, 3])
            c["r"] = (int(c["sr"]) + extra) % 4
        return
    for c in playable:
        c["r"] = int(c["sr"])
    n_wrong = min(max(1, n_wrong), len(playable))
    for c in rng.sample(playable, n_wrong):
        c["r"] = (int(c["sr"]) + rng.choice([1, 2, 3])) % 4


def par_moves(cells: list[dict], w: int, path: list[tuple[int, int]]) -> int:
    total = 0
    for x, y in path:
        c = cells[y * w + x]
        d = (int(c["r"]) - int(c["sr"])) % 4
        total += min(d, 4 - d)
    return total


def spec_for(index: int, total: int) -> dict:
    """Monotone difficulty. index is 0-based."""
    t = index / max(1, total - 1)
    if index < 3:
        return {
            "w": 3,
            "h": 3,
            "min_len": 4,
            "max_len": 5,
            "min_sep": 3,
            "max_kisses": 0,
            "max_sols": 1,
            "min_sol_frac": 1.0,
            "n_wrong": 2 + index,
            "fake_min": 2,
            "fake_count": 1,
        }
    if index < 8:
        return {
            "w": 4,
            "h": 4,
            "min_len": 6,
            "max_len": 8,
            "min_sep": 3,
            "max_kisses": 0,
            "max_sols": 1,
            "min_sol_frac": 1.0,
            "n_wrong": None,
            "fake_min": 4,
            "fake_count": 1,
        }
    if index < 16:
        return {
            "w": 5,
            "h": 5,
            "min_len": 8,
            "max_len": 12,
            "min_sep": 4,
            "max_kisses": 1 if index >= 12 else 0,
            "max_sols": 2 if index >= 12 else 1,
            "min_sol_frac": 0.85,
            "n_wrong": None,
            "fake_min": 6,
            "fake_count": 1,
        }
    if index < 28:
        return {
            "w": 6,
            "h": 6,
            "min_len": 12,
            "max_len": 18,
            "min_sep": 5,
            "max_kisses": 2,
            "max_sols": 2,
            "min_sol_frac": 0.75,
            "n_wrong": None,
            "fake_min": 8,
            "fake_count": 2,
        }
    if index < 42:
        return {
            "w": 7,
            "h": 7,
            "min_len": 16,
            "max_len": 24,
            "min_sep": 6,
            "max_kisses": 3,
            "max_sols": 3,
            "min_sol_frac": 0.7,
            "n_wrong": None,
            "fake_min": 11,
            "fake_count": 2,
        }
    return {
        "w": 8,
        "h": 8,
        "min_len": 18,
        "max_len": 26,
        "min_sep": 7,
        "max_kisses": 4,
        "max_sols": 3,
        "min_sol_frac": 0.65,
        "n_wrong": None,
        "fake_min": 13,
        "fake_count": 2,
    }


def build_level(
    path: list[tuple[int, int]],
    w: int,
    h: int,
    rng: random.Random,
    n_wrong: int | None,
    fake_min: int = 3,
    fake_count: int = 1,
) -> dict:
    masks = path_masks(path)
    decoy_masks = fill_decoy_forest(w, h, path, rng, fake_min=fake_min, fake_count=fake_count)
    cells = []
    for y in range(h):
        for x in range(w):
            if (x, y) in masks:
                k, sr = kind_and_rot(masks[(x, y)])
            else:
                k, sr = kind_and_rot(decoy_masks[(x, y)])
            cells.append({"k": k, "r": sr, "sr": sr, "p": 1 if (x, y) in masks else 0})
    scramble_cells(cells, rng, n_wrong)
    src, sink = path[0], path[-1]
    return {
        "w": w,
        "h": h,
        "source": [src[0], src[1]],
        "sink": [sink[0], sink[1]],
        "cells": cells,
        "par": par_moves(cells, w, path),
        "path_len": len(path),
        "kisses": kiss_count(path),
        "sep": manhattan(src, sink),
    }


def make_level(spec: dict, seed: int) -> dict | None:
    rng = random.Random(seed)
    w, h = spec["w"], spec["h"]
    path = walk_path(w, h, rng, spec["min_len"], spec["max_len"], spec["min_sep"], spec["max_kisses"])
    if path is None:
        return None
    src, sink = path[0], path[-1]
    if manhattan(src, sink) < spec["min_sep"]:
        return None
    if manhattan(src, sink) < 2:
        return None
    level = build_level(
        path, w, h, rng, spec["n_wrong"],
        fake_min=int(spec.get("fake_min", 3)),
        fake_count=int(spec.get("fake_count", 1)),
    )
    if tuple(sink) not in flood(level, "sr"):
        return None
    if tuple(sink) in flood(level, "r"):
        return None
    if level["par"] < 1:
        return None
    kinds = [int(c["k"]) for c in level["cells"]]
    sols, shortest = count_solutions(kinds, w, h, src, sink, cap=spec["max_sols"] + 1)
    if sols < 1 or sols > spec["max_sols"]:
        return None
    if shortest < max(2, int(len(path) * spec["min_sol_frac"])):
        return None
    level["solutions"] = sols
    level["shortest"] = shortest
    return level


def _flip_path_tiles(level: dict, path: list[tuple[int, int]], rng: random.Random, wrong_n: int) -> None:
    w = level["w"]
    path_cells = []
    for x, y in path:
        c = level["cells"][y * w + x]
        c["r"] = c["sr"]
        path_cells.append(c)
    rng.shuffle(path_cells)
    flipped = 0
    for c in path_cells:
        if flipped >= wrong_n:
            break
        base = BASE.get(int(c["k"]), 0)
        goal = rotate_mask(base, int(c["sr"]))
        extras = [1, 2, 3]
        rng.shuffle(extras)
        for extra in extras:
            new_r = (int(c["sr"]) + extra) % 4
            if rotate_mask(base, new_r) != goal:
                c["r"] = new_r
                flipped += 1
                break
    level["par"] = par_moves(level["cells"], w, path)


def tutorial_levels() -> list[dict]:
    """Hand-authored openers: one rotate, then a turn, then decoys in the way."""
    specs = [
        {"w": 3, "h": 3, "path": [(0, 1), (1, 1), (2, 1)], "wrong": 1, "seed": 11},
        {"w": 3, "h": 3, "path": [(0, 2), (0, 1), (0, 0), (1, 0), (2, 0)], "wrong": 2, "seed": 22},
        {"w": 3, "h": 3, "path": [(2, 2), (1, 2), (1, 1), (1, 0), (0, 0)], "wrong": 3, "seed": 33},
    ]
    out: list[dict] = []
    for i, spec in enumerate(specs):
        rng = random.Random(spec["seed"])
        path = spec["path"]
        level = build_level(path, spec["w"], spec["h"], rng, n_wrong=None)
        _flip_path_tiles(level, path, rng, spec["wrong"])
        src, sink = path[0], path[-1]
        if tuple(sink) not in flood(level, "sr"):
            raise RuntimeError(f"tutorial {i + 1} broken")
        if tuple(sink) in flood(level, "r"):
            _flip_path_tiles(level, path, random.Random(spec["seed"] + 7), spec["wrong"] + 1)
        if tuple(sink) in flood(level, "r"):
            raise RuntimeError(f"tutorial {i + 1} still solved after scramble")
        level["id"] = i + 1
        level["solutions"] = 1
        level["shortest"] = len(path)
        out.append(level)
    return out


def generate_levels(n: int = 60, seed0: int = 20260818) -> list[dict]:
    levels: list[dict] = tutorial_levels()
    for i in range(len(levels), n):
        spec = spec_for(i, n)
        found = None
        for attempt in range(160):
            found = make_level(spec, seed0 + i * 1009 + attempt)
            if found is not None:
                break
        if found is None:
            # Relax kisses / solution cap slightly rather than failing the pack.
            relaxed = dict(spec)
            relaxed["max_kisses"] = spec["max_kisses"] + 1
            relaxed["max_sols"] = spec["max_sols"] + 1
            relaxed["min_sol_frac"] = max(0.55, spec["min_sol_frac"] - 0.1)
            for attempt in range(80):
                found = make_level(relaxed, seed0 + 17 + i * 1009 + attempt)
                if found is not None:
                    break
        if found is None:
            raise RuntimeError(f"failed to generate level {i + 1} {spec}")
        found["id"] = i + 1
        levels.append(found)
    return levels


def ascii_level(level: dict) -> str:
    w, h = level["w"], level["h"]
    src = tuple(level["source"])
    sink = tuple(level["sink"])
    glyphs = {
        0: {N | S: "│", E | W: "─"},
        1: {N | E: "└", E | S: "┌", S | W: "┐", W | N: "┘"},
        4: {N: "┴", E: "├", S: "┬", W: "┤"},
        5: {0: "·"},
    }
    lines = []
    for y in range(h):
        row = []
        for x in range(w):
            c = level["cells"][y * w + x]
            k = int(c["k"])
            p = rotate_mask(BASE.get(k, 0), int(c["sr"]))
            ch = glyphs.get(k, {}).get(p, "?")
            if (x, y) == src:
                ch = "S"
            elif (x, y) == sink:
                ch = "K"
            row.append(ch)
        lines.append("".join(row))
    return "\n".join(lines)
