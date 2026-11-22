"""Day 00 solution module."""

from std.pathlib import Path


def load_data(path: Path) raises -> List[String]:
    """Load AOC data from file into a list of lines.

    Args:
        path: Path to the input text file.

    Returns:
        A list of lines from the input file.
    """
    var content = path.read_text()
    var lines = content.splitlines()
    var result = List[String]()
    for line in lines:
        result.append(String(line))
    return result^


def solve_part_1(data: List[String]) raises -> Int:
    """Calculate the solution for Part 1.

    Args:
        data: Lines of puzzle input.

    Returns:
        The Part 1 result.
    """
    var total = 0
    for line in data:
        total += Int(line)
    return total


def solve_part_2(data: List[String]) raises -> Int:
    """Calculate the solution for Part 2.

    Args:
        data: Lines of puzzle input.

    Returns:
        The Part 2 result.
    """
    var product = 1
    for line in data:
        product *= Int(line)
    return product


def main() raises:
    """Entry point for Day 00 solution."""
    var data_path = Path("days/day_00/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data)
    print("Part 1 Result:", part_1)

    var part_2 = solve_part_2(data)
    print("Part 2 Result:", part_2)
