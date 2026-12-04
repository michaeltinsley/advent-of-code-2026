from std.pathlib import Path
from std.collections.string import Codepoint
from std.logger import Logger


def load_data(path: Path) raises -> List[List[Codepoint]]:
    """Load file contents into a list of Unicode codepoints.

    Args:
        path: Path to the input text file.

    Returns:
        The file's codepoints.
    """
    var content = path.read_text()
    var grid = List[List[Codepoint]]()

    for line in content.splitlines():
        var trimmed = line.strip()
        if not trimmed:
            continue
        var row = List[Codepoint]()
        for cp in trimmed.codepoints():
            row.append(cp)
        grid.append(row^)

    return grid^


def is_square(
    grid: List[List[Codepoint]],
    start: Tuple[Int, Int],
    step: Tuple[Int, Int],
    logger: Logger,
) -> Bool:
    """Return True if a `#` square starts at `start` with clockwise edge `step`.

    Args:
        grid: The grid of codepoints.
        start: The top-most corner of the square.
        step: The clockwise edge vector `(dr, dc)` with `dr >= 0` and `dc > 0`.
        logger: Logger instance.

    Returns:
        True if the square is valid, False otherwise.
    """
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
    """Part 1.

    Args:
        data: Lines of puzzle input.
        logger: Logger instance.

    Returns:
        The Part 1 result.
    """
    var height = len(data)
    var width = len(data[0])
    assert height == width, "Grid must be square"
    var max_size = height

    var possible_sizes = [size for size in range(1, max_size + 1)]

    var total = 0
    for size in possible_sizes:
        for start_x in range(0, height - size + 1):
            for start_y in range(0, width - size + 1):
                logger.debug("Start:", (start_x, start_y), "Size:", size)

                match is_square(data, (start_x, start_y), (0, size), logger):
                    case True:
                        total += 1
                    case False:
                        pass

    return total


def solve_part_2(data: List[List[Codepoint]], logger: Logger) raises -> Int:
    """Part 2.

    Args:
        data: Lines of puzzle input.
        logger: Logger instance.

    Returns:
        The Part 2 result.
    """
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
            if is_square(data, start, step, logger):
                total += 1

    return total


def main() raises:
    var logger = Logger()

    var data_path = Path("src/day_03/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data, logger)
    print("Part 1 Result:", part_1)

    var part_2 = solve_part_2(data, logger)
    print("Part 2 Result:", part_2)
