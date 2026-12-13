from std.logger import Logger
from std.pathlib import Path

comptime TILE_CRYSTAL = UInt8(ord("#"))
comptime TILE_ROBOT = UInt8(ord("@"))
comptime TILE_SHELTER = UInt8(ord("S"))
comptime INF = Int.MAX


@fieldwise_init
struct Region(Copyable, Movable):
    var rows: Int
    var cols: Int
    var tiles: List[UInt8]
    var robots: List[Int]
    var shelters: List[Int]


def _parse_region(lines: List[String]) raises -> Region:
    var rows = len(lines)
    var cols = len(lines[0].as_bytes())
    var tiles = List[UInt8](capacity=rows * cols)
    var robots = List[Int]()
    var shelters = List[Int]()

    for r in range(rows):
        var row_bytes = lines[r].as_bytes()
        if len(row_bytes) != cols:
            raise Error("Non-rectangular region row")
        for c in range(cols):
            var b = row_bytes[c]
            var idx = r * cols + c
            tiles.append(b)
            if b == TILE_ROBOT:
                robots.append(idx)
            elif b == TILE_SHELTER:
                shelters.append(idx)

    return Region(rows, cols, tiles^, robots^, shelters^)


def load_data(path: Path) raises -> List[Region]:
    """Load blank-line-separated regions from `path`."""
    var regions = List[Region]()
    var block = List[String]()

    for line in path.read_text().splitlines():
        var trimmed = line.strip()
        if not trimmed:
            if len(block) > 0:
                regions.append(_parse_region(block))
                block.clear()
        else:
            block.append(String(trimmed))

    if len(block) > 0:
        regions.append(_parse_region(block))
    if len(regions) == 0:
        raise Error("Empty input")
    return regions^


def bfs_distances(region: Region, start: Int) -> List[Int]:
    """Shortest-path distances from `start` to every cell in `region`."""
    var total = region.rows * region.cols
    var dist = List[Int](length=total, fill=INF)
    var queue = List[Int](capacity=total)
    dist[start] = 0
    queue.append(start)

    var head = 0
    while head < len(queue):
        var u = queue[head]
        head += 1
        var d = dist[u] + 1
        var r = u // region.cols
        var c = u % region.cols

        var neighbors = [
            (r - 1, c),
            (r + 1, c),
            (r, c - 1),
            (r, c + 1),
        ]
        for k in range(4):
            var nr = neighbors[k][0]
            var nc = neighbors[k][1]
            if nr < 0 or nr >= region.rows or nc < 0 or nc >= region.cols:
                continue
            var v = nr * region.cols + nc
            if region.tiles[v] != TILE_CRYSTAL and dist[v] == INF:
                dist[v] = d
                queue.append(v)

    return dist^


def min_assignment(cost: List[Int], n: Int, m: Int) raises -> Int:
    """Minimum-weight matching of `n` rows to `m` columns (`n <= m`)."""
    var u = List[Int](length=n + 1, fill=0)
    var v = List[Int](length=m + 1, fill=0)
    var p = List[Int](length=m + 1, fill=0)
    var way = List[Int](length=m + 1, fill=0)

    for i in range(1, n + 1):
        p[0] = i
        var j0 = 0
        var minv = List[Int](length=m + 1, fill=INF)
        var used = List[Bool](length=m + 1, fill=False)

        while True:
            used[j0] = True
            var i0 = p[j0]
            var delta = INF
            var j1 = 0
            for j in range(1, m + 1):
                if not used[j]:
                    var cur = cost[(i0 - 1) * m + (j - 1)] - u[i0] - v[j]
                    if cur < minv[j]:
                        minv[j] = cur
                        way[j] = j0
                    if minv[j] < delta:
                        delta = minv[j]
                        j1 = j
            for j in range(m + 1):
                if used[j]:
                    u[p[j]] += delta
                    v[j] -= delta
                else:
                    minv[j] -= delta
            j0 = j1
            if p[j0] == 0:
                break

        while True:
            var j1 = way[j0]
            p[j0] = p[j1]
            j0 = j1
            if j0 == 0:
                break

    var total = 0
    for j in range(1, m + 1):
        if p[j] > 0:
            var c = cost[(p[j] - 1) * m + (j - 1)]
            if c >= INF:
                raise Error("No valid robot-to-shelter assignment")
            total += c
    return total


def min_region_instructions(region: Region) raises -> Int:
    """Fewest instructions to move every robot into its own shelter."""
    # Unlabeled robots moving one step at a time never need to detour:
    # the optimal min-cost flow is a DAG, so moving the latest occupied
    # node with an outgoing edge always steps onto an empty tile.
    var n = len(region.robots)
    var m = len(region.shelters)
    if n == 0:
        return 0
    if n > m:
        raise Error("More robots than shelters")

    var cost = List[Int](capacity=n * m)
    for i in range(n):
        var dist = bfs_distances(region, region.robots[i])
        for j in range(m):
            cost.append(dist[region.shelters[j]])

    return min_assignment(cost, n, m)


def solve_part_1(data: List[Region], logger: Logger) raises -> Int:
    """Return the product of minimum instructions across all regions."""
    var product = 1
    for i in range(len(data)):
        var steps = min_region_instructions(data[i])
        logger.debug("Region", i, "min instructions:", steps)
        product *= steps
    return product


@fieldwise_init
struct RobotGraph(Copyable, Movable):
    var num_nodes: Int
    var goal: Int
    var trans: List[Int]
    var dist1: List[Int]


def _build_robot_graph(region: Region, robot_idx: Int) raises -> RobotGraph:
    var total = region.rows * region.cols
    var start = region.robots[robot_idx]
    var cell_to_id = List[Int](length=total, fill=-1)
    var order = List[Int]()
    cell_to_id[start] = 0
    order.append(start)

    var goal = -1
    var head = 0
    while head < len(order):
        var u = order[head]
        head += 1
        var tile = region.tiles[u]
        if tile == TILE_ROBOT and u != start:
            raise Error("Multiple robots in the same connected component")
        if tile == TILE_SHELTER:
            if goal != -1:
                raise Error("Multiple shelters in the same connected component")
            goal = head - 1

        var r = u // region.cols
        var c = u % region.cols
        var neighbors = [(r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)]
        for d in range(4):
            var nr = neighbors[d][0]
            var nc = neighbors[d][1]
            if nr < 0 or nr >= region.rows or nc < 0 or nc >= region.cols:
                continue
            var v = nr * region.cols + nc
            if region.tiles[v] != TILE_CRYSTAL and cell_to_id[v] == -1:
                cell_to_id[v] = len(order)
                order.append(v)

    if goal == -1:
        raise Error("Robot cannot reach any shelter")

    var num_nodes = len(order)
    var trans = List[Int](length=num_nodes * 4, fill=0)
    for id in range(num_nodes):
        var u = order[id]
        var r = u // region.cols
        var c = u % region.cols
        var neighbors = [(r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)]
        for d in range(4):
            var nr = neighbors[d][0]
            var nc = neighbors[d][1]
            var next_id = id
            if 0 <= nr < region.rows and 0 <= nc < region.cols:
                var nid = cell_to_id[nr * region.cols + nc]
                if nid != -1:
                    next_id = nid
            trans[id * 4 + d] = next_id

    var dist1 = List[Int](length=num_nodes, fill=INF)
    var queue = List[Int](capacity=num_nodes)
    dist1[goal] = 0
    queue.append(goal)
    var qh = 0
    while qh < len(queue):
        var u = queue[qh]
        qh += 1
        var nd = dist1[u] + 1
        for d in range(4):
            var v = trans[u * 4 + d]
            if dist1[v] == INF:
                dist1[v] = nd
                queue.append(v)

    return RobotGraph(num_nodes, goal, trans^, dist1^)


def _build_reverse_adj(g: RobotGraph) -> List[List[Int]]:
    var rev = List[List[Int]](capacity=g.num_nodes * 4)
    for _ in range(g.num_nodes * 4):
        rev.append(List[Int]())
    for u in range(g.num_nodes):
        for d in range(4):
            var v = g.trans[u * 4 + d]
            rev[d * g.num_nodes + v].append(u)
    return rev^


def _build_pair_table(
    a: RobotGraph,
    rev_a: List[List[Int]],
    b: RobotGraph,
    rev_b: List[List[Int]],
) -> List[Int]:
    """Exact 2-robot broadcast distance to `(a.goal, b.goal)` via reverse BFS."""
    var va = a.num_nodes
    var vb = b.num_nodes
    var total = va * vb
    var dist = List[Int](length=total, fill=INF)
    var queue = List[Int](capacity=total)
    var end_state = a.goal * vb + b.goal
    dist[end_state] = 0
    queue.append(end_state)

    var head = 0
    while head < len(queue):
        var st = queue[head]
        head += 1
        var ui = st // vb
        var uj = st % vb
        var nd = dist[st] + 1
        for d in range(4):
            ref prev_a = rev_a[d * va + ui]
            ref prev_b = rev_b[d * vb + uj]
            for ia in range(len(prev_a)):
                var base = prev_a[ia] * vb
                for ib in range(len(prev_b)):
                    var ns = base + prev_b[ib]
                    if dist[ns] == INF:
                        dist[ns] = nd
                        queue.append(ns)
    return dist^


def _broadcast_heuristic(
    state: UInt64,
    graphs: List[RobotGraph],
    pair_tables: List[List[Int]],
    bits: UInt64,
    mask: UInt64,
    mut pos: List[Int],
) -> Int:
    var k = len(graphs)
    var h = 0
    for i in range(k):
        var p = Int((state >> (UInt64(i) * bits)) & mask)
        pos[i] = p
        var d = graphs[i].dist1[p]
        if d > h:
            h = d

    if len(pair_tables) > 0:
        var pidx = 0
        for i in range(k):
            var pi = pos[i]
            for j in range(i + 1, k):
                var d = pair_tables[pidx][pi * graphs[j].num_nodes + pos[j]]
                if d > h:
                    h = d
                pidx += 1
    return h


def min_broadcast_instructions(region: Region) raises -> Int:
    """Fewest broadcast instructions to put every robot in a shelter at once."""
    # shortcut: assumes each robot is in its own isolated component with one
    # shelter and all robot positions pack into a UInt64 (k * bits <= 64);
    # upgrade to shared-component collision handling / wider key if violated.
    var k = len(region.robots)
    if k == 0:
        return 0

    var graphs = List[RobotGraph](capacity=k)
    var max_nodes = 1
    for i in range(k):
        var g = _build_robot_graph(region, i)
        if g.num_nodes > max_nodes:
            max_nodes = g.num_nodes
        graphs.append(g^)

    var bits = UInt64(1)
    while (UInt64(1) << bits) < UInt64(max_nodes):
        bits += 1
    if UInt64(k) * bits > 64:
        raise Error("Region state exceeds 64-bit packed key")
    var mask = (UInt64(1) << bits) - 1

    var goal_state = UInt64(0)
    for i in range(k):
        goal_state |= UInt64(graphs[i].goal) << (UInt64(i) * bits)

    var pair_tables = List[List[Int]]()
    if k >= 3:
        var revs = List[List[List[Int]]](capacity=k)
        for i in range(k):
            revs.append(_build_reverse_adj(graphs[i]))
        for i in range(k):
            for j in range(i + 1, k):
                pair_tables.append(
                    _build_pair_table(graphs[i], revs[i], graphs[j], revs[j])
                )

    var pos = List[Int](length=k, fill=0)
    var start_state = UInt64(0)
    var h0 = _broadcast_heuristic(
        start_state, graphs, pair_tables, bits, mask, pos
    )
    if h0 == INF:
        raise Error("No broadcast solution exists")

    var best = Dict[UInt64, Int]()
    best[start_state] = 0
    var buckets = List[List[UInt64]]()
    for _ in range(h0 + 1):
        buckets.append(List[UInt64]())
    buckets[h0].append(start_state)

    var cur_f = h0
    while cur_f < len(buckets):
        while len(buckets[cur_f]) > 0:
            var s = buckets[cur_f].pop()
            var g = best.get(s, INF)
            if s == goal_state:
                return g
            var cur_h = _broadcast_heuristic(
                s, graphs, pair_tables, bits, mask, pos
            )
            if g + cur_h != cur_f:
                continue

            var ng = g + 1
            for d in range(4):
                var ns = UInt64(0)
                for i in range(k):
                    var p = Int((s >> (UInt64(i) * bits)) & mask)
                    var np = graphs[i].trans[p * 4 + d]
                    ns |= UInt64(np) << (UInt64(i) * bits)
                if ng < best.get(ns, INF):
                    var nh = _broadcast_heuristic(
                        ns, graphs, pair_tables, bits, mask, pos
                    )
                    if nh == INF:
                        continue
                    best[ns] = ng
                    var nf = ng + nh
                    while len(buckets) <= nf:
                        buckets.append(List[UInt64]())
                    buckets[nf].append(ns)
        cur_f += 1

    raise Error("No broadcast solution exists")


def solve_part_2(data: List[Region], logger: Logger) raises -> Int:
    """Return the product of minimum broadcast instructions across regions."""
    var product = 1
    for i in range(len(data)):
        var steps = min_broadcast_instructions(data[i])
        logger.debug("Region", i, "min broadcast instructions:", steps)
        product *= steps
    return product


def main() raises:
    var logger = Logger()
    var data = load_data(Path("src/day_10/input.txt"))
    print("Part 1 Result:", solve_part_1(data, logger))
    print("Part 2 Result:", solve_part_2(data, logger))
