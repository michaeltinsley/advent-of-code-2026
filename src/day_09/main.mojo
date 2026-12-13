from std.logger import Logger
from std.pathlib import Path

comptime TILE_OBSTRUCTION = UInt8(ord("#"))
comptime TILE_DAMAGED = UInt8(ord("."))
comptime TILE_VERTICAL = UInt8(ord("|"))
comptime TILE_HORIZONTAL = UInt8(ord("-"))
comptime TILE_F = UInt8(ord("F"))
comptime TILE_7 = UInt8(ord("7"))
comptime TILE_L = UInt8(ord("L"))
comptime TILE_J = UInt8(ord("J"))

# Directions: 0 = North, 1 = East, 2 = South, 3 = West
comptime DIR_N = 0
comptime DIR_E = 1
comptime DIR_S = 2
comptime DIR_W = 3

comptime EDGE_UNKNOWN: Int8 = -1
comptime EDGE_NO: Int8 = 0
comptime EDGE_YES: Int8 = 1


@fieldwise_init
struct Mainboard(Copyable, Movable):
    var rows: Int
    var cols: Int
    var tiles: List[UInt8]


def load_data(path: Path) raises -> Mainboard:
    """Load the Day 09 mainboard grid from `path`."""
    var rows = 0
    var cols = -1
    var tiles = List[UInt8]()

    for line in path.read_text().splitlines():
        var trimmed = line.strip()
        if not trimmed:
            continue
        var line_bytes = trimmed.as_bytes()
        var width = len(line_bytes)
        if cols == -1:
            cols = width
        elif width != cols:
            raise Error("Non-rectangular mainboard row")
        for b in line_bytes:
            tiles.append(b)
        rows += 1

    if rows == 0 or cols <= 0:
        raise Error("Empty input")

    return Mainboard(rows, cols, tiles^)


def tile_to_mask(tile: UInt8) -> Int:
    """Return the 4-bit N/E/S/W connection mask for a known trace, or -1."""
    if tile == TILE_VERTICAL:
        return (1 << DIR_N) | (1 << DIR_S)
    if tile == TILE_HORIZONTAL:
        return (1 << DIR_E) | (1 << DIR_W)
    if tile == TILE_F:
        return (1 << DIR_E) | (1 << DIR_S)
    if tile == TILE_7:
        return (1 << DIR_S) | (1 << DIR_W)
    if tile == TILE_L:
        return (1 << DIR_N) | (1 << DIR_E)
    if tile == TILE_J:
        return (1 << DIR_N) | (1 << DIR_W)
    return -1


def mask_to_tile(mask: Int) raises -> UInt8:
    """Convert a 2-bit-set N/E/S/W connection mask back to its tile byte."""
    if mask == ((1 << DIR_N) | (1 << DIR_S)):
        return TILE_VERTICAL
    if mask == ((1 << DIR_E) | (1 << DIR_W)):
        return TILE_HORIZONTAL
    if mask == ((1 << DIR_E) | (1 << DIR_S)):
        return TILE_F
    if mask == ((1 << DIR_S) | (1 << DIR_W)):
        return TILE_7
    if mask == ((1 << DIR_N) | (1 << DIR_E)):
        return TILE_L
    if mask == ((1 << DIR_N) | (1 << DIR_W)):
        return TILE_J
    raise Error("Invalid trace connection mask: ", mask)


def base_print_time(tile: UInt8) -> Int:
    """Return the base print time in microseconds for a known trace tile."""
    if tile == TILE_VERTICAL:
        return 2
    if tile == TILE_HORIZONTAL:
        return 3
    if tile == TILE_F:
        return 5
    if tile == TILE_7:
        return 7
    if tile == TILE_L:
        return 11
    if tile == TILE_J:
        return 13
    return 0


def neighbor_pos(r: Int, c: Int, d: Int) -> Tuple[Int, Int]:
    if d == DIR_N:
        return (r - 1, c)
    if d == DIR_E:
        return (r, c + 1)
    if d == DIR_S:
        return (r + 1, c)
    return (r, c - 1)


def set_edge(
    board: Mainboard,
    mut edges: List[Int8],
    mut queue: List[Int],
    mut in_queue: List[Bool],
    r: Int,
    c: Int,
    d: Int,
    val: Int8,
) raises:
    """Set edge `(r, c, d)` and its opposite side, enqueuing affected cells."""
    var idx = r * board.cols + c
    var edge_idx = idx * 4 + d
    if edges[edge_idx] == EDGE_UNKNOWN:
        edges[edge_idx] = val
        if board.tiles[idx] != TILE_OBSTRUCTION and not in_queue[idx]:
            in_queue[idx] = True
            queue.append(idx)
    elif edges[edge_idx] != val:
        raise Error("Contradictory trace constraint at (", r, ", ", c, ")")

    var nr: Int
    var nc: Int
    (nr, nc) = neighbor_pos(r, c, d)
    if 0 <= nr < board.rows and 0 <= nc < board.cols:
        var n_idx = nr * board.cols + nc
        var opp = (d + 2) & 3
        var n_edge_idx = n_idx * 4 + opp
        if edges[n_edge_idx] == EDGE_UNKNOWN:
            edges[n_edge_idx] = val
            if board.tiles[n_idx] != TILE_OBSTRUCTION and not in_queue[n_idx]:
                in_queue[n_idx] = True
                queue.append(n_idx)
        elif edges[n_edge_idx] != val:
            raise Error(
                "Contradictory trace constraint at (", nr, ", ", nc, ")"
            )


def deduce_mainboard(board: Mainboard) raises -> Mainboard:
    """Deduce as many damaged trace shapes as possible via local propagation.

    Every non-obstruction cell must connect to exactly 2 of its 4 orthogonal
    neighbors. Propagating known edges (`EDGE_YES` / `EDGE_NO`) via a worklist
    reaches a fixed point in O(rows * cols) time.
    """
    var total_cells = board.rows * board.cols
    var edges = List[Int8](length=total_cells * 4, fill=EDGE_UNKNOWN)
    var queue = List[Int]()
    var in_queue = List[Bool](length=total_cells, fill=False)

    # Seed boundary, obstruction, and known-trace edge constraints.
    for r in range(board.rows):
        for c in range(board.cols):
            var tile = board.tiles[r * board.cols + c]
            if tile == TILE_OBSTRUCTION:
                for d in range(4):
                    set_edge(board, edges, queue, in_queue, r, c, d, EDGE_NO)
                continue

            for d in range(4):
                var nr: Int
                var nc: Int
                (nr, nc) = neighbor_pos(r, c, d)
                if (
                    nr < 0
                    or nr >= board.rows
                    or nc < 0
                    or nc >= board.cols
                    or board.tiles[nr * board.cols + nc] == TILE_OBSTRUCTION
                ):
                    set_edge(board, edges, queue, in_queue, r, c, d, EDGE_NO)

            var mask = tile_to_mask(tile)
            if mask != -1:
                for d in range(4):
                    var val = EDGE_YES if ((mask >> d) & 1) == 1 else EDGE_NO
                    set_edge(board, edges, queue, in_queue, r, c, d, val)

    # Propagate degree-2 constraints until fixed point.
    var head = 0
    while head < len(queue):
        var idx = queue[head]
        head += 1
        in_queue[idx] = False

        var r = idx // board.cols
        var c = idx % board.cols
        var base = idx * 4

        var ones = 0
        var zeros = 0
        for d in range(4):
            var e = edges[base + d]
            if e == EDGE_YES:
                ones += 1
            elif e == EDGE_NO:
                zeros += 1

        if ones == 2 and zeros < 2:
            for d in range(4):
                if edges[base + d] == EDGE_UNKNOWN:
                    set_edge(board, edges, queue, in_queue, r, c, d, EDGE_NO)
        elif zeros == 2 and ones < 2:
            for d in range(4):
                if edges[base + d] == EDGE_UNKNOWN:
                    set_edge(board, edges, queue, in_queue, r, c, d, EDGE_YES)

    # Reconstruct deduced tiles.
    var result_tiles = List[UInt8](capacity=total_cells)
    for idx in range(total_cells):
        var orig = board.tiles[idx]
        if orig == TILE_OBSTRUCTION:
            result_tiles.append(TILE_OBSTRUCTION)
            continue

        var base = idx * 4
        var mask = 0
        var known = True
        for d in range(4):
            var e = edges[base + d]
            if e == EDGE_UNKNOWN:
                known = False
                break
            if e == EDGE_YES:
                mask |= 1 << d

        if known:
            result_tiles.append(mask_to_tile(mask))
        else:
            result_tiles.append(TILE_DAMAGED)

    return Mainboard(board.rows, board.cols, result_tiles^)


def format_mainboard(board: Mainboard) -> String:
    """Format a `Mainboard` back into newline-separated rows."""
    var out = String("")
    for r in range(board.rows):
        if r > 0:
            out += "\n"
        for c in range(board.cols):
            out += chr(Int(board.tiles[r * board.cols + c]))
    return out^


def compute_print_time(board: Mainboard) -> Int:
    """Sum `base_print_time * (1 + r + 1000 * c)` over all known traces."""
    var total = 0
    for r in range(board.rows):
        for c in range(board.cols):
            var base_time = base_print_time(board.tiles[r * board.cols + c])
            if base_time > 0:
                total += base_time * (1 + r + 1000 * c)
    return total


@fieldwise_init
struct ChainMerge(Copyable, ImplicitlyCopyable, Movable):
    var is_loop: Bool
    var eu: Int
    var old_other_eu: Int
    var old_len_eu: Int
    var ev: Int
    var old_other_ev: Int
    var old_len_ev: Int


struct LoopSolver:
    var rows: Int
    var cols: Int
    var trace_cells: Int
    var tiles: List[UInt8]
    var edges: List[Int8]
    var other_end: List[Int]
    var chain_len: List[Int]
    var edge_trail: List[Int]
    var chain_trail: List[ChainMerge]
    var closed_loops: Int

    def __init__(out self, board: Mainboard):
        var total_cells = board.rows * board.cols
        var trace_cells = 0
        for i in range(total_cells):
            if board.tiles[i] != TILE_OBSTRUCTION:
                trace_cells += 1

        self.rows = board.rows
        self.cols = board.cols
        self.trace_cells = trace_cells
        self.tiles = board.tiles.copy()
        self.edges = List[Int8](length=total_cells * 4, fill=EDGE_UNKNOWN)
        self.other_end = List[Int](capacity=total_cells)
        for i in range(total_cells):
            self.other_end.append(i)
        self.chain_len = List[Int](length=total_cells, fill=1)
        self.edge_trail = List[Int]()
        self.chain_trail = List[ChainMerge]()
        self.closed_loops = 0

    def set_edge(
        mut self, u: Int, d: Int, val: Int8, mut queue: List[Int]
    ) -> Bool:
        var e_idx = u * 4 + d
        var cur = self.edges[e_idx]
        if cur != EDGE_UNKNOWN:
            return cur == val

        self.edges[e_idx] = val
        self.edge_trail.append(e_idx)
        if self.tiles[u] != TILE_OBSTRUCTION:
            queue.append(u)

        var r = u // self.cols
        var c = u % self.cols
        var nr: Int
        var nc: Int
        (nr, nc) = neighbor_pos(r, c, d)
        if 0 <= nr < self.rows and 0 <= nc < self.cols:
            var v = nr * self.cols + nc
            var opp = (d + 2) & 3
            var ve_idx = v * 4 + opp
            if self.edges[ve_idx] != EDGE_UNKNOWN:
                if self.edges[ve_idx] != val:
                    return False
            else:
                self.edges[ve_idx] = val
                self.edge_trail.append(ve_idx)
                if self.tiles[v] != TILE_OBSTRUCTION:
                    queue.append(v)

            if val == EDGE_YES:
                var eu = self.other_end[u]
                var ev = self.other_end[v]
                if eu == v:
                    if self.chain_len[u] < self.trace_cells:
                        return False
                    self.closed_loops += 1
                    self.chain_trail.append(ChainMerge(True, 0, 0, 0, 0, 0, 0))
                else:
                    var new_len = self.chain_len[u] + self.chain_len[v]
                    self.chain_trail.append(
                        ChainMerge(
                            False,
                            eu,
                            self.other_end[eu],
                            self.chain_len[eu],
                            ev,
                            self.other_end[ev],
                            self.chain_len[ev],
                        )
                    )
                    self.other_end[eu] = ev
                    self.other_end[ev] = eu
                    self.chain_len[eu] = new_len
                    self.chain_len[ev] = new_len

                    # Prevent closing a premature sub-loop if endpoints touch.
                    if 2 < new_len < self.trace_cells:
                        var er1 = eu // self.cols
                        var ec1 = eu % self.cols
                        var er2 = ev // self.cols
                        var ec2 = ev % self.cols
                        var dr = er2 - er1
                        var dc = ec2 - ec1
                        if dr == -1 and dc == 0:
                            if not self.set_edge(eu, DIR_N, EDGE_NO, queue):
                                return False
                        elif dr == 0 and dc == 1:
                            if not self.set_edge(eu, DIR_E, EDGE_NO, queue):
                                return False
                        elif dr == 1 and dc == 0:
                            if not self.set_edge(eu, DIR_S, EDGE_NO, queue):
                                return False
                        elif dr == 0 and dc == -1:
                            if not self.set_edge(eu, DIR_W, EDGE_NO, queue):
                                return False

        return True

    def undo(mut self, edge_mark: Int, chain_mark: Int):
        while len(self.edge_trail) > edge_mark:
            var idx = self.edge_trail.pop()
            self.edges[idx] = EDGE_UNKNOWN
        while len(self.chain_trail) > chain_mark:
            var rec = self.chain_trail.pop()
            if rec.is_loop:
                self.closed_loops -= 1
            else:
                self.other_end[rec.eu] = rec.old_other_eu
                self.chain_len[rec.eu] = rec.old_len_eu
                self.other_end[rec.ev] = rec.old_other_ev
                self.chain_len[rec.ev] = rec.old_len_ev

    def propagate(mut self, mut queue: List[Int]) -> Bool:
        var head = 0
        while head < len(queue):
            var u = queue[head]
            head += 1
            var base = u * 4
            var ones = 0
            var zeros = 0
            for d in range(4):
                var e = self.edges[base + d]
                if e == EDGE_YES:
                    ones += 1
                elif e == EDGE_NO:
                    zeros += 1
            if ones > 2 or zeros > 2:
                return False
            if ones == 2 and zeros < 2:
                for d in range(4):
                    if self.edges[base + d] == EDGE_UNKNOWN:
                        if not self.set_edge(u, d, EDGE_NO, queue):
                            return False
            elif zeros == 2 and ones < 2:
                for d in range(4):
                    if self.edges[base + d] == EDGE_UNKNOWN:
                        if not self.set_edge(u, d, EDGE_YES, queue):
                            return False
        return True

    def dfs(mut self) -> Bool:
        var total_cells = self.rows * self.cols
        var pick_u = -1
        var pick_d = -1
        for u in range(total_cells):
            var base = u * 4
            if self.edges[base + DIR_E] == EDGE_UNKNOWN:
                pick_u = u
                pick_d = DIR_E
                break
            if self.edges[base + DIR_S] == EDGE_UNKNOWN:
                pick_u = u
                pick_d = DIR_S
                break

        if pick_u == -1:
            return self.closed_loops == 1

        var edge_mark = len(self.edge_trail)
        var chain_mark = len(self.chain_trail)
        var q1 = List[Int]()
        if self.set_edge(pick_u, pick_d, EDGE_YES, q1) and self.propagate(q1):
            if self.dfs():
                return True
        self.undo(edge_mark, chain_mark)

        var q0 = List[Int]()
        if self.set_edge(pick_u, pick_d, EDGE_NO, q0) and self.propagate(q0):
            if self.dfs():
                return True
        self.undo(edge_mark, chain_mark)

        return False

    def solve(mut self) raises -> Mainboard:
        var queue = List[Int]()
        for r in range(self.rows):
            for c in range(self.cols):
                var u = r * self.cols + c
                var tile = self.tiles[u]
                if tile == TILE_OBSTRUCTION:
                    for d in range(4):
                        if not self.set_edge(u, d, EDGE_NO, queue):
                            raise Error("Contradiction on obstruction")
                    continue

                for d in range(4):
                    var nr: Int
                    var nc: Int
                    (nr, nc) = neighbor_pos(r, c, d)
                    if (
                        nr < 0
                        or nr >= self.rows
                        or nc < 0
                        or nc >= self.cols
                        or self.tiles[nr * self.cols + nc] == TILE_OBSTRUCTION
                    ):
                        if not self.set_edge(u, d, EDGE_NO, queue):
                            raise Error("Contradiction on boundary")

                var mask = tile_to_mask(tile)
                if mask != -1:
                    for d in range(4):
                        var val = (
                            EDGE_YES if ((mask >> d) & 1) == 1 else EDGE_NO
                        )
                        if not self.set_edge(u, d, val, queue):
                            raise Error("Contradiction on initial trace")

        if not self.propagate(queue) or not self.dfs():
            raise Error("No single-loop mainboard repair exists")

        var total_cells = self.rows * self.cols
        var result_tiles = List[UInt8](capacity=total_cells)
        for u in range(total_cells):
            if self.tiles[u] == TILE_OBSTRUCTION:
                result_tiles.append(TILE_OBSTRUCTION)
                continue
            var base = u * 4
            var mask = 0
            for d in range(4):
                if self.edges[base + d] == EDGE_YES:
                    mask |= 1 << d
            result_tiles.append(mask_to_tile(mask))

        return Mainboard(self.rows, self.cols, result_tiles^)


def deduce_single_loop(board: Mainboard) raises -> Mainboard:
    """Repair every damaged trace so all traces form a single closed loop."""
    var solver = LoopSolver(board)
    return solver.solve()


def solve_part_1(data: Mainboard, logger: Logger) raises -> Int:
    """Deduce traces and return the total print time in microseconds."""
    var deduced = deduce_mainboard(data)
    var total = compute_print_time(deduced)
    logger.debug("Solved Part 1 print time:", total)
    return total


def solve_part_2(data: Mainboard, logger: Logger) raises -> Int:
    """Fully repair the mainboard into a single loop and return print time."""
    var repaired = deduce_single_loop(data)
    var total = compute_print_time(repaired)
    logger.debug("Solved Part 2 print time:", total)
    return total


def main() raises:
    var logger = Logger()

    var data_path = Path("src/day_09/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data, logger)
    print("Part 1 Result:", part_1)

    var part_2 = solve_part_2(data, logger)
    print("Part 2 Result:", part_2)
