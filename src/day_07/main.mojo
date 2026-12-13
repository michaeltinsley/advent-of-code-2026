from std.logger import Logger
from std.pathlib import Path
from std.utils import Variant


@fieldwise_init
struct AtCoord(Copyable, Movable):
    var name: String
    var x: Int
    var y: Int


@fieldwise_init
struct OffsetFrom(Copyable, Movable):
    var name: String
    var dx: Int
    var dy: Int
    var source: String


@fieldwise_init
struct Between(Copyable, Movable):
    var name: String
    var first: String
    var second: String


comptime Instruction = Variant[AtCoord, OffsetFrom, Between]


@fieldwise_init
struct Equation(Copyable, Movable):
    var coeffs: Dict[Int, Int]
    var rhs_x: Int
    var rhs_y: Int


def gcd(a: Int, b: Int) -> Int:
    """Compute the greatest common divisor of two integers."""
    var x = abs(a)
    var y = abs(b)
    while y != 0:
        var r = x % y
        x = y
        y = r
    return x


def parse_signed_int(s: String) raises -> Int:
    """Parse an integer string with an optional leading `+` or `-` sign."""
    var trimmed = String(s.strip())
    if trimmed.startswith("+"):
        return Int(trimmed.removeprefix("+"))
    return Int(trimmed)


def parse_coord_pair(s: String) raises -> Tuple[Int, Int]:
    """Parse a comma-separated `x,y` integer coordinate pair."""
    var parts = s.split(",")
    if len(parts) != 2:
        raise Error("Invalid coordinate pair: ", s)
    return (
        parse_signed_int(String(parts[0])),
        parse_signed_int(String(parts[1])),
    )


def load_data(path: Path) raises -> List[Instruction]:
    """Load all Day 07 location instructions from the input file.

    Args:
        path: Path to the input text file.

    Returns:
        A list of parsed `Instruction` records in file order.
    """
    var content = path.read_text()
    var instructions = List[Instruction]()

    for line in content.splitlines():
        var trimmed = line.strip()
        if not trimmed:
            continue

        var tokens = trimmed.split()
        if len(tokens) < 4 or String(tokens[1]) != "is":
            raise Error("Invalid instruction line: ", trimmed)

        var name = String(tokens[0])
        if len(tokens) == 4 and String(tokens[2]) == "at":
            var coord = parse_coord_pair(String(tokens[3]))
            instructions.append(AtCoord(name, coord[0], coord[1]))
        elif len(tokens) == 5 and String(tokens[3]) == "from":
            var offset = parse_coord_pair(String(tokens[2]))
            instructions.append(
                OffsetFrom(name, offset[0], offset[1], String(tokens[4]))
            )
        elif (
            len(tokens) == 6
            and String(tokens[2]) == "between"
            and String(tokens[4]) == "and"
        ):
            instructions.append(
                Between(name, String(tokens[3]), String(tokens[5]))
            )
        else:
            raise Error("Unrecognized instruction format: ", trimmed)

    return instructions^


def get_or_assign_id(
    mut name_to_id: Dict[String, Int], name: String
) raises -> Int:
    """Return the integer ID for `name`, assigning a new one if unseen."""
    if name in name_to_id:
        return name_to_id[name]
    var next_id = len(name_to_id)
    name_to_id[name] = next_id
    return next_id


def add_coeff(mut coeffs: Dict[Int, Int], var_id: Int, delta: Int) raises:
    """Add `delta` to `coeffs[var_id]`, deleting the entry if it becomes zero."""
    var updated = delta
    if var_id in coeffs:
        updated += coeffs[var_id]
    if updated == 0:
        if var_id in coeffs:
            _ = coeffs.pop(var_id)
    else:
        coeffs[var_id] = updated


def reduce_equation(mut eq: Equation) raises:
    """Divide all coefficients and RHS values of `eq` by their GCD."""
    var g = gcd(eq.rhs_x, eq.rhs_y)
    for entry in eq.coeffs.items():
        g = gcd(g, entry.value)
    if g > 1:
        var keys = List[Int]()
        for k in eq.coeffs:
            keys.append(k)
        for k in keys:
            eq.coeffs[k] = eq.coeffs[k] // g
        eq.rhs_x //= g
        eq.rhs_y //= g


def solve_for_target(
    instructions: List[Instruction],
    target: String,
    logger: Logger,
) raises -> String:
    """Solve the linear system of location instructions for `target`.

    Uses exact integer sparse Gaussian elimination with minimum-degree
    variable ordering, keeping all coefficients exact via GCD reduction.

    Args:
        instructions: Parsed list of location instructions.
        target: Name of the target location (e.g. `"SHOVEL"` or `"X"`).
        logger: Logger instance.

    Returns:
        The coordinates of `target` formatted as `"x,y"`.
    """
    var name_to_id = Dict[String, Int]()
    var equations = List[Equation]()

    for i in range(len(instructions)):
        ref instr = instructions[i]
        var coeffs = Dict[Int, Int]()
        var rhs_x = 0
        var rhs_y = 0

        if instr.isa[AtCoord]():
            var id_a = get_or_assign_id(name_to_id, instr[AtCoord].name)
            add_coeff(coeffs, id_a, 1)
            rhs_x = instr[AtCoord].x
            rhs_y = instr[AtCoord].y
        elif instr.isa[OffsetFrom]():
            var id_y = get_or_assign_id(name_to_id, instr[OffsetFrom].name)
            var id_x = get_or_assign_id(name_to_id, instr[OffsetFrom].source)
            add_coeff(coeffs, id_y, 1)
            add_coeff(coeffs, id_x, -1)
            rhs_x = instr[OffsetFrom].dx
            rhs_y = instr[OffsetFrom].dy
        elif instr.isa[Between]():
            var id_z = get_or_assign_id(name_to_id, instr[Between].name)
            var id_x = get_or_assign_id(name_to_id, instr[Between].first)
            var id_y = get_or_assign_id(name_to_id, instr[Between].second)
            add_coeff(coeffs, id_z, 2)
            add_coeff(coeffs, id_x, -1)
            add_coeff(coeffs, id_y, -1)

        if len(coeffs) > 0:
            equations.append(Equation(coeffs^, rhs_x, rhs_y))

    if target not in name_to_id:
        raise Error("Target location not found in instructions: ", target)

    var target_id = name_to_id[target]
    var num_vars = len(name_to_id)
    var active = List[Bool](length=len(equations), fill=True)
    var steps = 0

    while True:
        var occ = List[List[Int]](capacity=num_vars)
        for _ in range(num_vars):
            occ.append(List[Int]())

        for eq_i in range(len(equations)):
            if not active[eq_i]:
                continue
            ref eq = equations[eq_i]
            if len(eq.coeffs) == 1 and target_id in eq.coeffs:
                var c = eq.coeffs[target_id]
                if eq.rhs_x % c != 0 or eq.rhs_y % c != 0:
                    raise Error("Non-integer coordinates for target: ", target)
                var tx = eq.rhs_x // c
                var ty = eq.rhs_y // c
                logger.debug(
                    "Solved",
                    target,
                    "in",
                    steps,
                    "elimination steps:",
                    tx,
                    ty,
                )
                return String(tx) + "," + String(ty)

            for var_id in eq.coeffs:
                occ[var_id].append(eq_i)

        var best_var = -1
        var best_deg = len(equations) + 1
        for v in range(num_vars):
            if v == target_id:
                continue
            var deg = len(occ[v])
            if deg > 0 and deg < best_deg:
                best_deg = deg
                best_var = v
                if deg == 1:
                    break

        if best_var == -1:
            break

        steps += 1
        if best_deg == 1:
            active[occ[best_var][0]] = False
            continue

        # Choose the sparsest pivot equation for `best_var`
        var piv_i = occ[best_var][0]
        var piv_size = len(equations[piv_i].coeffs)
        var piv_abs = abs(equations[piv_i].coeffs[best_var])
        for k in range(1, len(occ[best_var])):
            var cand_i = occ[best_var][k]
            var cand_size = len(equations[cand_i].coeffs)
            var cand_abs = abs(equations[cand_i].coeffs[best_var])
            if cand_size < piv_size or (
                cand_size == piv_size and cand_abs < piv_abs
            ):
                piv_i = cand_i
                piv_size = cand_size
                piv_abs = cand_abs

        var piv_coeffs = equations[piv_i].coeffs.copy()
        var piv_rx = equations[piv_i].rhs_x
        var piv_ry = equations[piv_i].rhs_y
        var piv_c = piv_coeffs[best_var]
        active[piv_i] = False

        for k in range(len(occ[best_var])):
            var row_i = occ[best_var][k]
            if row_i == piv_i:
                continue

            var row_c = equations[row_i].coeffs[best_var]
            var g = gcd(piv_c, row_c)
            var m_row = piv_c // g
            var m_piv = row_c // g

            var merged = Dict[Int, Int]()
            for entry in equations[row_i].coeffs.items():
                add_coeff(merged, entry.key, entry.value * m_row)
            for entry in piv_coeffs.items():
                add_coeff(merged, entry.key, -entry.value * m_piv)

            var new_rx = equations[row_i].rhs_x * m_row - piv_rx * m_piv
            var new_ry = equations[row_i].rhs_y * m_row - piv_ry * m_piv

            if len(merged) == 0:
                if new_rx != 0 or new_ry != 0:
                    raise Error("Inconsistent linear system")
                active[row_i] = False
            else:
                equations[row_i] = Equation(merged^, new_rx, new_ry)
                reduce_equation(equations[row_i])

    raise Error("Could not uniquely determine coordinates for: ", target)


def solve_part_1(data: List[Instruction], logger: Logger) raises -> String:
    """Find the 2D coordinates of `SHOVEL` formatted as `x,y`."""
    return solve_for_target(data, "SHOVEL", logger)


def solve_part_2(data: List[Instruction], logger: Logger) raises -> String:
    """Find the 2D coordinates of `X` formatted as `x,y`."""
    return solve_for_target(data, "X", logger)


def main() raises:
    var logger = Logger()

    var data_path = Path("src/day_07/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data, logger)
    print("Part 1 Result:", part_1)

    var part_2 = solve_part_2(data, logger)
    print("Part 2 Result:", part_2)
