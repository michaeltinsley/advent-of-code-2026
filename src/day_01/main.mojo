from std.collections import Counter
from std.logger import Logger
from std.pathlib import Path


def load_data(path: Path) raises -> List[Int]:
    """Load integer entries from `path`."""
    var result = List[Int]()
    for line in path.read_text().splitlines():
        var trimmed = line.strip()
        if trimmed:
            result.append(Int(trimmed))
    return result^


def solve_part_1(data: List[Int], logger: Logger, top_n: Int = 3) raises -> Int:
    """Return the product of the `top_n` most frequent values."""
    var counts = Counter[Int](data)
    var total = 1
    for item in counts.most_common(top_n):
        var count_val = item[0]
        if count_val.isa[Int]():
            total *= count_val[Int]
    logger.debug("Part 1 product:", total)
    return total


def solve_part_2(
    data: List[Int], logger: Logger, bottom_n: Int = 3
) raises -> Int:
    """Return the product of the `bottom_n` least frequent values."""
    var counts = Counter[Int](data)
    var ordered = counts.most_common(len(counts))
    var start = max(0, len(ordered) - bottom_n)
    var total = 1
    for item in ordered[start : len(ordered)]:
        var count_val = item[0]
        if count_val.isa[Int]():
            total *= count_val[Int]
    logger.debug("Part 2 product:", total)
    return total


def main() raises:
    var logger = Logger()
    var data = load_data(Path("src/day_01/input.txt"))
    print("Part 1 Result:", solve_part_1(data, logger))
    print("Part 2 Result:", solve_part_2(data, logger))
