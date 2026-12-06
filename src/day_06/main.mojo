from std.collections import Set
from std.logger import Logger
from std.pathlib import Path


def add_edge(mut graph: Dict[Int, Set[Int]], u: Int, v: Int) raises:
    """Add an undirected edge between `u` and `v` in `graph`."""
    if u not in graph:
        graph[u] = Set[Int]()
    graph[u].add(v)

    if v not in graph:
        graph[v] = Set[Int]()
    graph[v].add(u)


def load_data(path: Path) raises -> Dict[Int, Set[Int]]:
    """Load Day 06 light connections as an undirected adjacency map.

    Args:
        path: Path to the input text file.

    Returns:
        A dictionary mapping each light ID to the set of connected light IDs.
    """
    var content = path.read_text()
    var graph = Dict[Int, Set[Int]]()

    for line in content.splitlines():
        var trimmed = line.strip()
        if not trimmed:
            continue

        var parts = trimmed.split("-")
        if len(parts) != 2:
            raise Error("Invalid connection line: ", trimmed)

        var source = Int(parts[0].strip())
        for neighbor in parts[1].split(","):
            var target_str = neighbor.strip()
            if not target_str:
                continue
            add_edge(graph, source, Int(target_str))

    return graph^


def solve_part_1(data: Dict[Int, Set[Int]], logger: Logger) raises -> Int:
    """Find the light ID at the exact center of the square grid.

    Args:
        data: Undirected adjacency map of light connections.
        logger: Logger instance.

    Returns:
        The ID of the center light.
    """
    if len(data) == 0:
        raise Error("Empty light graph")
    if len(data) == 1:
        for light in data:
            return light

    var visited = Set[Int]()
    var frontier = List[Int]()

    for entry in data.items():
        if len(entry.value) < 4:
            visited.add(entry.key)
            frontier.append(entry.key)

    var layer = 0
    while True:
        var next_frontier = List[Int]()
        for light in frontier:
            for neighbor in data[light]:
                if neighbor not in visited:
                    visited.add(neighbor)
                    next_frontier.append(neighbor)

        if len(next_frontier) == 0:
            break

        layer += 1
        logger.debug("Layer:", layer, "Lights:", len(next_frontier))
        frontier = next_frontier^

    if len(frontier) != 1:
        raise Error(
            "Expected a single center light, found: ",
            len(frontier),
        )

    return frontier[0]


def transform_coord(r: Int, c: Int, orientation: Int) -> Tuple[Int, Int]:
    """Apply one of the 8 dihedral (rotation/reflection) orientations."""
    match orientation:
        case 0:
            return (r, c)
        case 1:
            return (r, -c)
        case 2:
            return (-r, c)
        case 3:
            return (-r, -c)
        case 4:
            return (c, r)
        case 5:
            return (c, -r)
        case 6:
            return (-c, r)
        case _:
            return (-c, -r)


def unfold_grid(
    graph: Dict[Int, Set[Int]],
) raises -> Dict[Int, Tuple[Int, Int]]:
    """Unfold an N x N orthogonal grid graph into local (row, col) coords."""
    var start = -1
    for entry in graph.items():
        if len(entry.value) == 2:
            start = entry.key
            break
    if start == -1:
        raise Error("No corner light (degree 2) found in graph")

    var coords = Dict[Int, Tuple[Int, Int]]()
    var visited = Set[Int]()

    # Build row 0 starting from `start` along one border edge.
    var prev_row = List[Int]()
    prev_row.append(start)
    visited.add(start)
    coords[start] = (0, 0)

    var curr = -1
    for neighbor in graph[start]:
        curr = neighbor
        break

    var col = 1
    while True:
        prev_row.append(curr)
        visited.add(curr)
        coords[curr] = (0, col)
        col += 1

        if len(graph[curr]) == 2:
            break

        var next_light = -1
        for neighbor in graph[curr]:
            if neighbor not in visited and len(graph[neighbor]) < 4:
                next_light = neighbor
                break
        if next_light == -1:
            raise Error("Failed to trace top border from light: ", curr)
        curr = next_light

    var side = len(prev_row)
    if side * side != len(graph):
        raise Error(
            "Graph is not a square grid of side ",
            side,
            " (total lights: ",
            len(graph),
            ")",
        )

    # Each cell in row `r` is the unique unvisited neighbor of the cell above.
    for r in range(1, side):
        var row = List[Int]()
        for c in range(side):
            var above = prev_row[c]
            var below = -1
            for neighbor in graph[above]:
                if neighbor not in visited:
                    below = neighbor
                    break
            if below == -1:
                raise Error("Failed to find light below: ", above)
            row.append(below)
            visited.add(below)
            coords[below] = (r, c)
        prev_row = row^

    return coords^


def solve_part_2(
    data: Dict[Int, Set[Int]],
    logger: Logger,
    anchor_1: Tuple[Int, Int] = (47, 30),
    anchor_2: Tuple[Int, Int] = (29, 59),
    anchor_3: Tuple[Int, Int] = (56, 35),
    target_id: Int = 2026,
) raises -> String:
    """Orient the unfolded grid using anchors 1, 2, 3 and locate `target_id`.

    Args:
        data: Undirected adjacency map of light connections.
        logger: Logger instance.
        anchor_1: Target `(x, y)` coordinates for light ID 1.
        anchor_2: Target `(x, y)` coordinates for light ID 2.
        anchor_3: Target `(x, y)` coordinates for light ID 3.
        target_id: Light ID whose final coordinates should be returned.

    Returns:
        The `"x,y"` coordinates of `target_id`.
    """
    var coords = unfold_grid(data)
    var p1 = coords[1]
    var p2 = coords[2]
    var p3 = coords[3]

    for orientation in range(8):
        var t1 = transform_coord(p1[0], p1[1], orientation)
        var dx = anchor_1[0] - t1[0]
        var dy = anchor_1[1] - t1[1]

        var t2 = transform_coord(p2[0], p2[1], orientation)
        if t2[0] + dx != anchor_2[0] or t2[1] + dy != anchor_2[1]:
            continue

        var t3 = transform_coord(p3[0], p3[1], orientation)
        if t3[0] + dx != anchor_3[0] or t3[1] + dy != anchor_3[1]:
            continue

        var pt = coords[target_id]
        var tt = transform_coord(pt[0], pt[1], orientation)
        var x = tt[0] + dx
        var y = tt[1] + dy
        logger.debug(
            "Orientation:",
            orientation,
            "Offset:",
            dx,
            dy,
            "Target:",
            x,
            y,
        )
        return String(x) + "," + String(y)

    raise Error("No valid grid orientation matched the anchor coordinates")


def main() raises:
    var logger = Logger()

    var data_path = Path("src/day_06/input.txt")
    var data = load_data(data_path)

    var part_1 = solve_part_1(data, logger)
    print("Part 1 Result:", part_1)

    var part_2 = solve_part_2(data, logger)
    print("Part 2 Result:", part_2)
