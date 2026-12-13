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


def _run_program(instructions: List[Instruction], item_number: Int) -> Int:
    """Execute the logistics program starting from `item_number`."""
    var acc = item_number
    for i in range(len(instructions)):
        acc = instructions[i].apply(acc)
    return acc


@fieldwise_init
struct Interval(Copyable, Movable):
    var lo: Int
    var hi: Int


def _append_merged(mut out: List[Interval], lo: Int, hi: Int):
    if lo > hi:
        return
    if len(out) > 0 and lo <= out[len(out) - 1].hi + 1:
        var last = len(out) - 1
        if hi > out[last].hi:
            out[last].hi = hi
    else:
        out.append(Interval(lo, hi))


def _append_true_branch(
    mut out: List[Interval],
    intervals: List[Interval],
    instr: Instruction,
    clamp_lo: Int,
    clamp_hi: Int,
):
    var n = len(intervals)
    if instr.op == OP_ADD:
        for i in range(n):
            var lo = max(intervals[i].lo - instr.operand, clamp_lo)
            var hi = min(intervals[i].hi - instr.operand, clamp_hi)
            _append_merged(out, lo, hi)
    else:
        for i in range(n - 1, -1, -1):
            var lo = max(instr.operand - intervals[i].hi, clamp_lo)
            var hi = min(instr.operand - intervals[i].lo, clamp_hi)
            _append_merged(out, lo, hi)


def _invert_step(
    intervals: List[Interval], instr: Instruction
) -> List[Interval]:
    var out = List[Interval](capacity=len(intervals) * 2)
    if instr.cond == COND_NONE:
        _append_true_branch(out, intervals, instr, Int.MIN, Int.MAX)
    elif instr.cond == COND_LT:
        _append_true_branch(out, intervals, instr, Int.MIN, instr.threshold - 1)
        for i in range(len(intervals)):
            var lo = max(intervals[i].lo, instr.threshold)
            var hi = intervals[i].hi
            _append_merged(out, lo, hi)
    else:
        for i in range(len(intervals)):
            var lo = intervals[i].lo
            var hi = min(intervals[i].hi, instr.threshold)
            _append_merged(out, lo, hi)
        _append_true_branch(out, intervals, instr, instr.threshold + 1, Int.MAX)
    return out^


def solve_part_1(data: List[Instruction], logger: Logger) -> Int:
    """Return the location ID reported for item number 2026."""
    var location = _run_program(data, PI_ITEM_NUMBER)
    logger.debug("Item", PI_ITEM_NUMBER, "-> location", location)
    return location


def solve_part_2(data: List[Instruction], logger: Logger) -> Int:
    """Count all integer location IDs that produce item number 2026."""
    var intervals = List[Interval]()
    intervals.append(Interval(PI_ITEM_NUMBER, PI_ITEM_NUMBER))

    for i in range(len(data) - 1, -1, -1):
        intervals = _invert_step(intervals, data[i])

    var total = 0
    for i in range(len(intervals)):
        total += intervals[i].hi - intervals[i].lo + 1
    logger.debug("Intervals:", len(intervals), "total location IDs:", total)
    return total


def main() raises:
    var logger = Logger()
    var data = load_data(Path("src/day_11/input.txt"))
    print("Part 1 Result:", solve_part_1(data, logger))
    print("Part 2 Result:", solve_part_2(data, logger))
