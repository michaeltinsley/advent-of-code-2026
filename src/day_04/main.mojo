from std.pathlib import Path
from std.logger import Logger


def load_data(path: Path) raises -> List[String]:
    var content = path.read_text()
    var data: List[String] = [String(line) for line in content.splitlines()]
    return data^


def min_instructions(barcode: String) -> Int:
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


def solve_part_1(data: List[String], logger: Logger) raises -> Int:
    var total = 0
    for barcode in data:
        if len(barcode.graphemes()) == 0:
            continue
        var cost = min_instructions(barcode)
        logger.debug("Barcode:", barcode, "Cost:", cost)
        total += cost
    return total


def solve_part_2(data: List[String], logger: Logger) raises -> Int:
    var combined = String()
    for line in data:
        combined += line.strip()
    return min_instructions(combined)


def main() raises:
    var logger = Logger()

    var data_path = Path("src/day_04/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data, logger)
    print("Part 1 Result:", part_1)

    var part_2 = solve_part_2(data, logger)
    print("Part 2 Result:", part_2)
