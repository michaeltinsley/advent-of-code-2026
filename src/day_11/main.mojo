from std.logger import Logger
from std.pathlib import Path

comptime OP_ADD = 0
comptime OP_SUB_FROM = 1

comptime COND_NONE = 0
comptime COND_LT = 1
comptime COND_GT = 2

comptime PI_ITEM_NUMBER = 2026


@fieldwise_init
struct Instruction(Copyable, Movable):
    var op: Int
    var operand: Int
    var cond: Int
    var threshold: Int

    def apply(self, acc: Int) -> Int:
        if self.cond == COND_LT and not (acc < self.threshold):
            return acc
        if self.cond == COND_GT and not (acc > self.threshold):
            return acc
        if self.op == OP_ADD:
            return acc + self.operand
        return self.operand - acc


def _parse_instruction(line: String) raises -> Instruction:
    var tokens = [String(tok) for tok in line.split()]
    if len(tokens) != 5 and len(tokens) != 9:
        raise Error("Unexpected instruction format: " + line)
    if tokens[0] != "acc" or tokens[1] != "=":
        raise Error("Expected 'acc =' prefix: " + line)

    var op: Int
    var operand: Int
    if tokens[2] == "acc" and tokens[3] == "+":
        op = OP_ADD
        operand = Int(tokens[4])
    elif tokens[3] == "-" and tokens[4] == "acc":
        op = OP_SUB_FROM
        operand = Int(tokens[2])
    else:
        raise Error("Unknown operation: " + line)

    var cond = COND_NONE
    var threshold = 0
    if len(tokens) == 9:
        if tokens[5] != "if" or tokens[6] != "acc":
            raise Error("Invalid condition clause: " + line)
        if tokens[7] == "<":
            cond = COND_LT
        elif tokens[7] == ">":
            cond = COND_GT
        else:
            raise Error("Unknown comparison operator: " + line)
        threshold = Int(tokens[8])

    return Instruction(op, operand, cond, threshold)


def load_data(path: Path) raises -> List[Instruction]:
    """Load warehouse logistics instructions from `path`."""
    var instructions = List[Instruction]()
    for line in path.read_text().splitlines():
        var trimmed = line.strip()
        if trimmed:
            instructions.append(_parse_instruction(String(trimmed)))
    if len(instructions) == 0:
        raise Error("Empty input")
    return instructions^


def run_program(instructions: List[Instruction], item_number: Int) -> Int:
    """Execute the logistics program starting from `item_number`."""
    var acc = item_number
    for i in range(len(instructions)):
        acc = instructions[i].apply(acc)
    return acc


def solve_part_1(data: List[Instruction], logger: Logger) -> Int:
    """Return the location ID reported for item number 2026."""
    var location = run_program(data, PI_ITEM_NUMBER)
    logger.debug("Item", PI_ITEM_NUMBER, "-> location", location)
    return location


def main() raises:
    var logger = Logger()
    var data = load_data(Path("src/day_11/input.txt"))
    print("Part 1 Result:", solve_part_1(data, logger))
