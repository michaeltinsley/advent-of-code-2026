from std.logger import Logger
from std.pathlib import Path


def load_data(path: Path) raises -> List[String]:
    """Load barcode lines from `path`."""
    var data: List[String] = [
        String(line) for line in path.read_text().splitlines()
    ]
    return data^


def _min_instructions(barcode: String) -> Int:
    """Return the shortest repeating period consistent with `barcode`."""
    var bytes = barcode.as_bytes()
    var n = len(bytes)
    var unknown = UInt8(ord("?"))

    for period in range(1, n + 1):
        var valid = True

        for offset in range(period):
            var expected: UInt8 = 0  # 0 = no known color seen yet for this slot
            var i = offset
            while i < n:
                var b = bytes[i]
                if b != unknown:
                    if expected == 0:
                        expected = b
                    elif b != expected:
                        valid = False
                        break
                i += period

            if not valid:
                break

        if valid:
            return period

    return n


def solve_part_1(data: List[String], logger: Logger) -> Int:
    """Sum the minimum repeating instructions across all barcodes."""
    var total = 0
    for barcode in data:
        if barcode.byte_length() == 0:
            continue
        var cost = _min_instructions(barcode)
        logger.debug("Barcode:", barcode, "Cost:", cost)
        total += cost
    return total


def solve_part_2(data: List[String], logger: Logger) -> Int:
    """Return the minimum repeating instructions for all barcodes concatenated."""
    var combined = String()
    for line in data:
        combined += line.strip()
    var cost = _min_instructions(combined)
    logger.debug("Combined barcode cost:", cost)
    return cost


def main() raises:
    var logger = Logger()
    var data = load_data(Path("src/day_04/input.txt"))
    print("Part 1 Result:", solve_part_1(data, logger))
    print("Part 2 Result:", solve_part_2(data, logger))
