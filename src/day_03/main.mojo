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
    top_left: Tuple[Int, Int],
    size: Int,
    logger: Logger,
) -> Bool:
    """Return True if a `#` square of side `size` starts at `top_left`.

    Args:
        grid: The grid of codepoints.
        top_left: The top-left corner of the square.
        size: The size of the square.
        logger: Logger instance.

    Returns:
        True if the square is valid, False otherwise.
    """
    var r = top_left[0]
    var c = top_left[1]
    if size <= 0 or r < 0 or c < 0:
        return False
    if r + size >= len(grid) or c + size >= len(grid[0]):
        return False

    var corner = Codepoint.ord("#")
    return (
        grid[r][c] == corner
        and grid[r][c + size] == corner
        and grid[r + size][c] == corner
        and grid[r + size][c + size] == corner
    )

def solve_part_1(data: List[List[Codepoint]], logger: Logger) raises -> Int:
    """Calculate the solution for Part 1.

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

                match is_square(data, (start_x, start_y), size, logger):
                    case True:
                        total += 1
                    case False:
                        pass

    return total


def main() raises:
    var logger = Logger()

    var data_path = Path("src/day_03/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data, logger)
    print("Part 1 Result:", part_1)

#     var part_2 = solve_part_2(data)
#     print("Part 2 Result:", part_2)
