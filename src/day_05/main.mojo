from std.collections import Set
from std.logger import Logger
from std.pathlib import Path
from std.utils import Variant


@fieldwise_init
struct Append(Copyable, Equatable, Movable, Writable):
    var value: Int

    def __eq__(self, other: Self) -> Bool:
        return self.value == other.value


@fieldwise_init
struct Multiply(Copyable, Equatable, Movable, Writable):
    var value: Int

    def __eq__(self, other: Self) -> Bool:
        return self.value == other.value


@fieldwise_init
struct Divide(Copyable, Equatable, Movable, Writable):
    var value: Int

    def __eq__(self, other: Self) -> Bool:
        return self.value == other.value


@fieldwise_init
struct Replace(Copyable, Equatable, Movable, Writable):
    var target: String
    var replacement: String

    def __eq__(self, other: Self) -> Bool:
        return (
            self.target == other.target
            and self.replacement == other.replacement
        )


struct Oct(Copyable, Equatable, Movable, Writable):
    def __init__(out self):
        pass

    def __eq__(self, other: Self) -> Bool:
        return True


struct Bksp(Copyable, Equatable, Movable, Writable):
    def __init__(out self):
        pass

    def __eq__(self, other: Self) -> Bool:
        return True


comptime Operation = Variant[
    Append,
    Multiply,
    Divide,
    Replace,
    Oct,
    Bksp,
]


def parse_operation(token: String) raises -> Operation:
    """Parse a single bracketed operation token such as `[9]` or `[1->9]`.

    Args:
        token: Raw token string including surrounding square brackets.

    Returns:
        The parsed `Operation` variant.
    """
    if not token.startswith("[") or not token.endswith("]"):
        raise Error("Invalid operation token (missing brackets): ", token)

    var inner = token.removeprefix("[").removesuffix("]")
    if not inner:
        raise Error("Empty operation token: ", token)

    if inner == "oct":
        return Operation(Oct())
    if inner == "bksp":
        return Operation(Bksp())

    if "->" in inner:
        var parts = inner.split("->")
        if len(parts) != 2 or not parts[0] or not parts[1]:
            raise Error("Invalid replace operation token: ", token)
        return Operation(Replace(String(parts[0]), String(parts[1])))

    if inner.startswith("*"):
        return Operation(Multiply(Int(inner.removeprefix("*"))))
    if inner.startswith("/"):
        return Operation(Divide(Int(inner.removeprefix("/"))))

    try:
        return Operation(Append(Int(inner)))
    except:
        raise Error("Unknown operation token: ", token)


def load_data(path: Path) raises -> List[Operation]:
    """Load Day 05 data from an input file.

    Args:
        path: Path to the input text file.

    Returns:
        A flat list of parsed operations.
    """
    var content = path.read_text()
    var operations = List[Operation]()
    for token in content.split():
        operations.append(parse_operation(String(token)))
    return operations^


def to_octal_digits(value: Int) -> Int:
    """Convert a non-negative integer to the base-10 integer formed by its octal digits."""
    var n = value
    var result = 0
    var place = 1
    while n > 0:
        result += (n % 8) * place
        place *= 10
        n //= 8
    return result


def apply_operation(value: Int, op: Operation) raises -> Int:
    """Apply a single microwave button operation to the displayed value."""
    if op.isa[Append]():
        if value == 0:
            return op[Append].value
        return Int(String(value) + String(op[Append].value))

    if op.isa[Multiply]():
        return value * op[Multiply].value

    if op.isa[Divide]():
        return value // op[Divide].value

    if op.isa[Replace]():
        return Int(
            String(value).replace(op[Replace].target, op[Replace].replacement)
        )

    if op.isa[Oct]():
        return to_octal_digits(value)

    if op.isa[Bksp]():
        return value // 10

    raise Error("Unhandled operation variant")


def solve_part_1(
    data: List[Operation],
    logger: Logger,
    max_presses: Int = 3,
) raises -> Int:
    """Return the sum of all distinct values reachable in at most `max_presses` presses."""
    var reachable = Set[Int]()
    reachable.add(0)

    var frontier = Set[Int]()
    frontier.add(0)

    for step in range(max_presses):
        var next_frontier = Set[Int]()
        for val in frontier:
            for op in data:
                var next_val = apply_operation(val, op)
                if next_val not in reachable:
                    reachable.add(next_val)
                    next_frontier.add(next_val)
        logger.debug("Press:", step + 1, "New values:", len(next_frontier))
        frontier = next_frontier^

    var total = 0
    for val in reachable:
        total += val
    return total


def solve_part_2(
    data: List[Operation],
    logger: Logger,
    max_value: Int = 9999,
) raises -> Int:
    """Return the sum of all distinct values <= `max_value` reachable in any number of presses."""
    var reachable = Set[Int]()
    reachable.add(0)

    var queue: List[Int] = [0]
    var head = 0
    var total = 0

    while head < len(queue):
        var val = queue[head]
        head += 1
        total += val

        for op in data:
            var next_val = apply_operation(val, op)
            if next_val <= max_value and next_val not in reachable:
                reachable.add(next_val)
                queue.append(next_val)

    logger.debug("Reachable count:", len(reachable))
    return total


def main() raises:
    var logger = Logger()

    var data_path = Path("src/day_05/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data, logger)
    print("Part 1 Result:", part_1)

    var part_2 = solve_part_2(data, logger)
    print("Part 2 Result:", part_2)
