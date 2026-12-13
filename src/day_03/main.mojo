from std.collections.string import Codepoint
from std.logger import Logger
from std.pathlib import Path


def load_data(path: Path) raises -> List[List[Codepoint]]:
    """Load the tree grid from `path`."""
    var grid = List[List[Codepoint]]()
    for line in path.read_text().splitlines():
        var trimmed = line.strip()
        if not trimmed:
            continue
        var row = List[Codepoint]()
        for cp in trimmed.codepoints():
            row.append(cp)
        grid.append(row^)
    return grid^


def _is_square(
    grid: List[List[Codepoint]],
    start: Tuple[Int, Int],
    step: Tuple[Int, Int],
) -> Bool:
    """Return True if a `#` square starts at `start` with clockwise edge `step`."""
    var r = start[0]
    var c = start[1]
    var dr = step[0]
    var dc = step[1]

    if dr < 0 or dc <= 0:
        return False

    var height = len(grid)
    if height == 0:
        return False
    var width = len(grid[0])

    # Because dr >= 0 and dc > 0:
    #   min row = r,      max row = r + dr + dc
    #   min col = c - dr, max col = c + dc
    if r < 0 or r + dr + dc >= height or c - dr < 0 or c + dc >= width:
        return False

    var corner = Codepoint.ord("#")
    return (
        grid[r][c] == corner
        and grid[r + dr][c + dc] == corner
        and grid[r + dr + dc][c + dc - dr] == corner
        and grid[r + dc][c - dr] == corner
    )


def solve_part_1(data: List[List[Codepoint]], logger: Logger) raises -> Int:
    """Count axis-aligned squares whose four corners are `#`."""
    var height = len(data)
    var width = len(data[0])
    assert height == width, "Grid must be square"

    var total = 0
    for size in range(1, height + 1):
        for r in range(height - size + 1):
            for c in range(width - size + 1):
                if _is_square(data, (r, c), (0, size)):
                    total += 1
    logger.debug("Axis-aligned squares:", total)
    return total


def solve_part_2(data: List[List[Codepoint]], logger: Logger) raises -> Int:
    """Count all squares (including rotated ones) whose four corners are `#`."""
    var height = len(data)
    if height == 0:
        return 0
    var width = len(data[0])
    var corner = Codepoint.ord("#")

    var trees = List[Tuple[Int, Int]]()
    for r in range(height):
        for c in range(width):
            if data[r][c] == corner:
                trees.append((r, c))

    var total = 0
    for i in range(len(trees)):
        var start = trees[i]
        for j in range(i + 1, len(trees)):
            var step = (trees[j][0] - start[0], trees[j][1] - start[1])
            if _is_square(data, start, step):
                total += 1
    logger.debug("All squares:", total)
    return total


def main() raises:
    var logger = Logger()
    var data = load_data(Path("src/day_03/input.txt"))
    print("Part 1 Result:", solve_part_1(data, logger))
    print("Part 2 Result:", solve_part_2(data, logger))
