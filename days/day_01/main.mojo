from std.pathlib import Path
from std.collections import Counter


def load_data(path: Path) raises -> List[Int]:
    """Load AOC data from file into a list of lines.

    Args:
        path: Path to the input text file.

    Returns:
        A list of lines from the input file.
    """
    var content = path.read_text()
    var lines = content.splitlines()
    var result = List[Int]()
    for line in lines:
        var trimmed = line.strip()
        if trimmed:
            result.append(Int(trimmed))
    return result^


def solve_part_1(data: List[Int], top_n: Int = 3) raises -> Int:
    """Calculate the solution for Part 1.

    Args:
        data: Lines of puzzle input.
        top_n: Number of top items to consider. Defaults to 3.

    Returns:
        The Part 1 result.
    """
    var counts = Counter[Int](data)
    var total = 1
    for item in counts.most_common(top_n):
        var count_val = item[0]
        if count_val.isa[Int]():
            total *= count_val[Int]
    return total


def solve_part_2(data: List[Int], bottom_n: Int = 3) raises -> Int:
    """Calculate the solution for Part 2.

    Args:
        data: Lines of puzzle input.
        bottom_n: Number of bottom items to consider. Defaults to 3.

    Returns:
        The Part 2 result.
    """
    var counts = Counter[Int](data)
    var ordered = counts.most_common(len(counts))
    var start = max(0, len(ordered) - bottom_n)
    var total = 1

    for item in ordered[start : len(ordered)]:
        var count_val = item[0]
        if count_val.isa[Int]():
            total *= count_val[Int]

    return total


def main() raises:
    """Entry point for Day 00 solution."""
    var data_path = Path("days/day_01/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data)
    print("Part 1 Result:", part_1)

    var part_2 = solve_part_2(data)
    print("Part 2 Result:", part_2)
