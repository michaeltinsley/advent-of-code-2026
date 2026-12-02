from std.pathlib import Path
from std.collections.string import Codepoint


def load_data(path: Path) raises -> List[Codepoint]:
    """Load file contents into a list of Unicode codepoints.

    Args:
        path: Path to the input text file.

    Returns:
        The file's codepoints.
    """
    var content = path.read_text()
    var result = List[Codepoint]()
    for line in content.splitlines():
        for codepoint in line.codepoints():
            result.append(codepoint)
    return result^


def colour_index(codepoint: Codepoint) raises -> Int:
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


def solve_part_1(data: List[Codepoint]) raises -> Int:
    """Calculate the total distance traveled for Part 1.

    Args:
        data: The robot's waypoint instructions.

    Returns:
        The total distance traveled.
    """
    var current: Int = 0  # Start at red.
    var total: Int = 0

    for codepoint in data:
        var target = colour_index(codepoint)
        var distance = (target - current + 5) % 6 + 1
        total += distance
        current = target

    return total


def solve_part_2(data: List[Codepoint]) raises -> Int:
    """Rearrange instructions greedily to maximize each move.

    Args:
        data: The robot's waypoint instructions.

    Returns:
        The total distance traveled after rearranging the instructions.
    """
    var remaining = [0, 0, 0, 0, 0, 0]
    for codepoint in data:
        remaining[colour_index(codepoint)] += 1

    var current: Int = 0  # Start at red.
    var total: Int = 0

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

    return total


def main() raises:
    var data_path = Path("src/day_02/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data)
    print("Part 1 Result:", part_1)

    var part_2 = solve_part_2(data)
    print("Part 2 Result:", part_2)
