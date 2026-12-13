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


def main() raises:
    var logger = Logger()
    var data = load_data(Path("src/day_10/input.txt"))
    print("Part 1 Result:", solve_part_1(data, logger))
