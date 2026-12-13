from std.logger import Logger
from std.pathlib import Path


@fieldwise_init
struct PuzzleInput(Copyable, Movable):
    var seed: String
    var password_start: Int
    var password_length: Int


def load_data(path: Path) raises -> PuzzleInput:
    """Load the Day 08 seed and password parameters from the input file.

    Args:
        path: Path to the input text file.

    Returns:
        Parsed `PuzzleInput` with seed, 1-indexed password start, and length.
    """
    var content = path.read_text()
    var seed = String("")
    var password_start = -1
    var password_length = -1

    for line in content.splitlines():
        var trimmed = line.strip()
        if not trimmed:
            continue
        if trimmed.startswith("Seed:"):
            seed = String(trimmed.removeprefix("Seed:").strip())
        elif trimmed.startswith("Password start:"):
            password_start = Int(
                trimmed.removeprefix("Password start:").strip()
            )
        elif trimmed.startswith("Password length:"):
            password_length = Int(
                trimmed.removeprefix("Password length:").strip()
            )
        else:
            raise Error("Unrecognized input line: ", trimmed)

    if seed.byte_length() == 0 or password_start < 1 or password_length < 0:
        raise Error("Incomplete or invalid Day 08 puzzle input")

    return PuzzleInput(seed^, password_start, password_length)


def triangular(n: Int) -> Int:
    """Return the n-th triangular number n * (n + 1) // 2 without overflow."""
    if n % 2 == 0:
        return (n // 2) * (n + 1)
    return n * ((n + 1) // 2)


def find_step(offset: Int) -> Int:
    """Find the smallest N >= 1 such that triangular(N) >= offset."""
    var lo = 1
    var hi = 4294967295
    while lo < hi:
        var mid = lo + (hi - lo) // 2
        if triangular(mid) >= offset:
            hi = mid
        else:
            lo = mid + 1
    return lo


def char_at_position(seed: String, position: Int) raises -> String:
    """Return the 1-indexed character at `position` in the extended string.

    On step N >= 1, the N letters at 1-indexed positions [N, 2N - 1] are
    appended in reverse order, occupying positions
    (L_0 + T_{N-1} + 1) .. (L_0 + T_N), where T_k = k * (k + 1) // 2.
    Mapping a position backward reduces p to O(sqrt(p)) per iteration,
    resolving any 64-bit position in O(log log p) steps and O(1) memory.
    """
    var seed_len = seed.byte_length()
    if seed_len < 2:
        raise Error("Seed must contain at least 2 characters")
    if position < 1:
        raise Error("Position must be >= 1")

    var pos = position
    while pos > seed_len:
        var offset = pos - seed_len
        var step = find_step(offset)
        var j = offset - triangular(step - 1)
        pos = 2 * step - j

    return String(seed[byte=pos - 1])


comptime PART_2_OFFSET = 100_000_000_000_000


def extract_password(seed: String, start: Int, length: Int) raises -> String:
    """Extract `length` characters starting at 1-indexed `start`."""
    var password = String("")
    for i in range(length):
        password += char_at_position(seed, start + i)
    return password^


def solve_part_1(data: PuzzleInput, logger: Logger) raises -> String:
    """Extract the password from the extended string for Part 1."""
    var password = extract_password(
        data.seed,
        data.password_start,
        data.password_length,
    )
    logger.debug("Solved Part 1 password:", password)
    return password^


def solve_part_2(data: PuzzleInput, logger: Logger) raises -> String:
    """Extract the password with Part 2's +10^14 offset applied to start."""
    var password = extract_password(
        data.seed,
        data.password_start + PART_2_OFFSET,
        data.password_length,
    )
    logger.debug("Solved Part 2 password:", password)
    return password^


def main() raises:
    var logger = Logger()

    var data_path = Path("src/day_08/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data, logger)
    print("Part 1 Result:", part_1)

    var part_2 = solve_part_2(data, logger)
    print("Part 2 Result:", part_2)
