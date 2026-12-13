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


def solve_part_1(data: Mainboard, logger: Logger) raises -> Int:
    """Deduce traces and return the total print time in microseconds."""
    var deduced = deduce_mainboard(data)
    var total = compute_print_time(deduced)
    logger.debug("Solved Part 1 print time:", total)
    return total


def main() raises:
    var logger = Logger()

    var data_path = Path("src/day_09/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data, logger)
    print("Part 1 Result:", part_1)
