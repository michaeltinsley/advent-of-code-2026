from std.collections.string import Codepoint
from std.logger import Logger
from std.pathlib import Path


def load_data(path: Path) raises -> List[Codepoint]:
    """Load waypoint colour instructions from `path`."""
    var result = List[Codepoint]()
    for line in path.read_text().splitlines():
        for codepoint in line.codepoints():
            result.append(codepoint)
    return result^


def _colour_index(codepoint: Codepoint) raises -> Int:
    """Return a waypoint colour's index in the repeating colour sequence."""
    match codepoint:
        case == Codepoint.ord("r"):
            return 0
        case == Codepoint.ord("o"):
            return 1
        case == Codepoint.ord("y"):
            return 2
        case == Codepoint.ord("g"):
            return 3
        case == Codepoint.ord("b"):
            return 4
        case == Codepoint.ord("v"):
            return 5
        case _:
            raise Error("Invalid waypoint colour in program")


def solve_part_1(data: List[Codepoint], logger: Logger) raises -> Int:
    """Return the total distance traveled following the instructions in order."""
    var current = 0  # Start at red.
    var total = 0

    for codepoint in data:
        var target = _colour_index(codepoint)
        var distance = (target - current + 5) % 6 + 1
        total += distance
        current = target

    logger.debug("Part 1 distance:", total)
    return total


def solve_part_2(data: List[Codepoint], logger: Logger) raises -> Int:
    """Rearrange instructions greedily to maximize total distance traveled."""
    var remaining = [0, 0, 0, 0, 0, 0]
    for codepoint in data:
        remaining[_colour_index(codepoint)] += 1

    var current = 0  # Start at red.
    var total = 0

    for _ in range(len(data)):
        var target = current
        for offset in range(6):
            var candidate = (current - offset + 6) % 6
            if remaining[candidate] > 0:
                target = candidate
                break

        var distance = (target - current + 5) % 6 + 1
        total += distance
        remaining[target] -= 1
        current = target

    logger.debug("Part 2 distance:", total)
    return total


def main() raises:
    var logger = Logger()
    var data = load_data(Path("src/day_02/input.txt"))
    print("Part 1 Result:", solve_part_1(data, logger))
    print("Part 2 Result:", solve_part_2(data, logger))
