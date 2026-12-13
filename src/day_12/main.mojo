from std.logger import Logger
from std.pathlib import Path

comptime NORTH = 0
comptime EAST = 1
comptime SOUTH = 2
comptime WEST = 3

comptime INF = Int.MAX
comptime PART_1_EXPANSIONS = 8


@fieldwise_init
struct RawRoom(Copyable, Movable):
    var name: UInt8
    var rec_lines: List[String]
    var mun_lines: List[String]


@fieldwise_init
struct Room(Copyable, Movable):
    var name: UInt8
    var rec_grid: List[Int]
    var rec_size: Int
    var mun_grid: List[UInt8]
    var mun_size: Int


@fieldwise_init
struct Workshop(Copyable, Movable):
    var rooms: List[Room]
    var start_room: Int


@fieldwise_init
struct HeapItem(Copyable, ImplicitlyCopyable, Movable):
    var cost: Int
    var node: Int


def _heap_push(mut heap: List[HeapItem], item: HeapItem):
    heap.append(item)
    var i = len(heap) - 1
    while i > 0:
        var parent = (i - 1) // 2
        if heap[i].cost < heap[parent].cost:
            var tmp = heap[i]
            heap[i] = heap[parent]
            heap[parent] = tmp
            i = parent
        else:
            break


def _heap_pop(mut heap: List[HeapItem]) -> HeapItem:
    var top = heap[0]
    var last = heap.pop()
    var n = len(heap)
    if n > 0:
        heap[0] = last
        var i = 0
        while True:
            var left = 2 * i + 1
            var right = 2 * i + 2
            var smallest = i
            if left < n and heap[left].cost < heap[smallest].cost:
                smallest = left
            if right < n and heap[right].cost < heap[smallest].cost:
                smallest = right
            if smallest != i:
                var tmp = heap[i]
                heap[i] = heap[smallest]
                heap[smallest] = tmp
                i = smallest
            else:
                break
    return top


def _parse_raw_room(header: String, body_lines: List[String]) raises -> RawRoom:
    # Expected header: Room "<c>":
    var hbytes = header.as_bytes()
    if len(hbytes) < 9 or not header.startswith('Room "'):
        raise Error("Invalid room header: " + header)
    var name = hbytes[6]

    if len(body_lines) == 0:
        raise Error("Empty room body for header: " + header)

    var rec_size = body_lines[0].byte_length()
    if len(body_lines) <= rec_size:
        raise Error("Incomplete room diagrams for header: " + header)

    var mun_size = body_lines[rec_size].byte_length()
    if len(body_lines) != rec_size + mun_size:
        raise Error("Unexpected line count in room: " + header)

    var rec_lines = List[String](capacity=rec_size)
    for i in range(rec_size):
        if body_lines[i].byte_length() != rec_size:
            raise Error("Non-square recursive diagram in room: " + header)
        rec_lines.append(body_lines[i])

    var mun_lines = List[String](capacity=mun_size)
    for i in range(rec_size, rec_size + mun_size):
        if body_lines[i].byte_length() != mun_size:
            raise Error("Non-square mundane diagram in room: " + header)
        mun_lines.append(body_lines[i])

    return RawRoom(name, rec_lines^, mun_lines^)


def load_data(path: Path) raises -> Workshop:
    """Load the workshop room schematic from `path`."""
    var raw_rooms = List[RawRoom]()
    var current_header = String("")
    var current_body = List[String]()

    for raw_line in path.read_text().splitlines():
        var trimmed = String(raw_line.strip())
        if not trimmed:
            continue
        if trimmed.startswith('Room "'):
            if current_header.byte_length() > 0:
                raw_rooms.append(_parse_raw_room(current_header, current_body))
                current_body = List[String]()
            current_header = trimmed
        else:
            current_body.append(trimmed)

    if current_header.byte_length() > 0:
        raw_rooms.append(_parse_raw_room(current_header, current_body))

    if len(raw_rooms) == 0:
        raise Error("No rooms found in input")

    var name_to_idx = List[Int](length=256, fill=-1)
    for i in range(len(raw_rooms)):
        name_to_idx[Int(raw_rooms[i].name)] = i

    var start_room = name_to_idx[Int(UInt8(ord("T")))]
    if start_room < 0:
        raise Error('Starting room "T" not found in schematic')

    var rooms = List[Room](capacity=len(raw_rooms))
    for i in range(len(raw_rooms)):
        var rec_size = len(raw_rooms[i].rec_lines)
        var rec_grid = List[Int](capacity=rec_size * rec_size)
        for r in range(rec_size):
            var row_bytes = raw_rooms[i].rec_lines[r].as_bytes()
            for c in range(rec_size):
                var idx = name_to_idx[Int(row_bytes[c])]
                if idx < 0:
                    raise Error("Unknown room reference in recursive diagram")
                rec_grid.append(idx)

        var mun_size = len(raw_rooms[i].mun_lines)
        var mun_grid = List[UInt8](capacity=mun_size * mun_size)
        for r in range(mun_size):
            var row_bytes = raw_rooms[i].mun_lines[r].as_bytes()
            for c in range(mun_size):
                mun_grid.append(row_bytes[c])

        rooms.append(
            Room(raw_rooms[i].name, rec_grid^, rec_size, mun_grid^, mun_size)
        )

    return Workshop(rooms^, start_room)


def _compute_mundane_distances(room: Room) raises -> List[Int]:
    """Compute shortest distances between the 4 doorways of a mundane room."""
    var m = room.mun_size
    var dot = UInt8(ord("."))

    var door_r = List[Int](length=4, fill=-1)
    var door_c = List[Int](length=4, fill=-1)

    for c in range(m):
        if room.mun_grid[0 * m + c] == dot:
            door_r[NORTH] = 0
            door_c[NORTH] = c
        if room.mun_grid[(m - 1) * m + c] == dot:
            door_r[SOUTH] = m - 1
            door_c[SOUTH] = c

    for r in range(m):
        if room.mun_grid[r * m + (m - 1)] == dot:
            door_r[EAST] = r
            door_c[EAST] = m - 1
        if room.mun_grid[r * m + 0] == dot:
            door_r[WEST] = r
            door_c[WEST] = 0

    for d in range(4):
        if door_r[d] < 0:
            raise Error("Missing outer doorway in mundane room")

    var dist_mat = List[Int](length=16, fill=INF)
    var dr: List[Int] = [-1, 0, 1, 0]
    var dc: List[Int] = [0, 1, 0, -1]

    for s in range(4):
        var grid_dist = List[Int](length=m * m, fill=INF)
        var queue_r = List[Int](capacity=m * m)
        var queue_c = List[Int](capacity=m * m)

        var sr = door_r[s]
        var sc = door_c[s]
        grid_dist[sr * m + sc] = 0
        queue_r.append(sr)
        queue_c.append(sc)

        var head = 0
        while head < len(queue_r):
            var r = queue_r[head]
            var c = queue_c[head]
            head += 1
            var cur_d = grid_dist[r * m + c]

            for k in range(4):
                var nr = r + dr[k]
                var nc = c + dc[k]
                if nr >= 0 and nr < m and nc >= 0 and nc < m:
                    var nidx = nr * m + nc
                    if room.mun_grid[nidx] == dot and grid_dist[nidx] == INF:
                        grid_dist[nidx] = cur_d + 1
                        queue_r.append(nr)
                        queue_c.append(nc)

        for t in range(4):
            dist_mat[s * 4 + t] = grid_dist[door_r[t] * m + door_c[t]]

    return dist_mat^


def _dijkstra_on_room_grid(
    room: Room,
    prev_dists: List[List[Int]],
    sources: List[Int],
) -> List[Int]:
    """Run Dijkstra on a room's KxK grid of sub-rooms from `sources`."""
    var k = room.rec_size
    var num_nodes = k * k * 4
    var dist = List[Int](length=num_nodes, fill=INF)
    var heap = List[HeapItem](capacity=num_nodes)

    for i in range(len(sources)):
        var s = sources[i]
        dist[s] = 0
        _heap_push(heap, HeapItem(0, s))

    var dr: List[Int] = [-1, 0, 1, 0]
    var dc: List[Int] = [0, 1, 0, -1]
    var opp: List[Int] = [SOUTH, WEST, NORTH, EAST]

    while len(heap) > 0:
        var top = _heap_pop(heap)
        var cost = top.cost
        var u = top.node
        if cost > dist[u]:
            continue

        var cell = u // 4
        var side = u % 4
        var r = cell // k
        var c = cell % k
        var sub_room = room.rec_grid[cell]

        # Traverse inside sub-room to another side.
        for next_side in range(4):
            var w = prev_dists[sub_room][side * 4 + next_side]
            if w < INF:
                var v = cell * 4 + next_side
                var ncost = cost + w
                if ncost < dist[v]:
                    dist[v] = ncost
                    _heap_push(heap, HeapItem(ncost, v))

        # Step across doorway to adjacent sub-room.
        var nr = r + dr[side]
        var nc = c + dc[side]
        if nr >= 0 and nr < k and nc >= 0 and nc < k:
            var v = (nr * k + nc) * 4 + opp[side]
            var ncost = cost + 1
            if ncost < dist[v]:
                dist[v] = ncost
                _heap_push(heap, HeapItem(ncost, v))

    return dist^


def _boundary_port_node(k: Int, side: Int, idx: Int) -> Int:
    if side == NORTH:
        return (0 * k + idx) * 4 + NORTH
    elif side == EAST:
        return (idx * k + (k - 1)) * 4 + EAST
    elif side == SOUTH:
        return ((k - 1) * k + idx) * 4 + SOUTH
    else:
        return (idx * k + 0) * 4 + WEST


def _verify_middle_port_invariant(
    workshop: Workshop, prev_dists: List[List[Int]]
) raises:
    """Verify that only the middle port on each outer side connects to another outer port."""
    for ri in range(len(workshop.rooms)):
        var k = workshop.rooms[ri].rec_size
        var mid = k // 2

        var all_ports = List[Int](capacity=4 * k)
        for s in range(4):
            for idx in range(k):
                all_ports.append(_boundary_port_node(k, s, idx))

        for s in range(4):
            for idx in range(k):
                if idx == mid:
                    continue
                var start_node = _boundary_port_node(k, s, idx)
                var sources: List[Int] = [start_node]
                var dist = _dijkstra_on_room_grid(
                    workshop.rooms[ri], prev_dists, sources
                )
                for p in range(len(all_ports)):
                    var target = all_ports[p]
                    if target != start_node and dist[target] < INF:
                        raise Error(
                            "Non-middle boundary port connects to another"
                            " boundary port; multi-port boundary reduction is"
                            " required"
                        )


def _expand_once(
    workshop: Workshop, prev_dists: List[List[Int]]
) -> List[List[Int]]:
    """Compute the next level's 4x4 doorway distance matrices for all rooms."""
    var num_rooms = len(workshop.rooms)
    var next_dists = List[List[Int]](capacity=num_rooms)

    for ri in range(num_rooms):
        var k = workshop.rooms[ri].rec_size
        var mid = k // 2
        var mid_ports: List[Int] = [
            _boundary_port_node(k, NORTH, mid),
            _boundary_port_node(k, EAST, mid),
            _boundary_port_node(k, SOUTH, mid),
            _boundary_port_node(k, WEST, mid),
        ]

        var dist_mat = List[Int](length=16, fill=INF)
        for s in range(4):
            var sources: List[Int] = [mid_ports[s]]
            var dist = _dijkstra_on_room_grid(
                workshop.rooms[ri], prev_dists, sources
            )
            for t in range(4):
                dist_mat[s * 4 + t] = dist[mid_ports[t]]

        next_dists.append(dist_mat^)

    return next_dists^


def _solve_with_expansions(
    workshop: Workshop, expansions: Int, logger: Logger
) raises -> Int:
    """Return the fewest steps from the leftmost to rightmost column after `expansions`."""
    var num_rooms = len(workshop.rooms)
    var dists = List[List[Int]](capacity=num_rooms)
    for ri in range(num_rooms):
        dists.append(_compute_mundane_distances(workshop.rooms[ri]))

    if expansions > 0:
        _verify_middle_port_invariant(workshop, dists)

    for step in range(expansions):
        dists = _expand_once(workshop, dists)
        logger.debug("Completed recursive expansion", step + 1)

    # Final deployment of room T: multi-source from all WEST ports to any EAST port.
    var start_room_idx = workshop.start_room
    var k = workshop.rooms[start_room_idx].rec_size
    var west_ports = List[Int](capacity=k)
    for r in range(k):
        west_ports.append(_boundary_port_node(k, WEST, r))

    var final_dist = _dijkstra_on_room_grid(
        workshop.rooms[start_room_idx], dists, west_ports
    )
    var best = INF
    for r in range(k):
        var d = final_dist[_boundary_port_node(k, EAST, r)]
        if d < best:
            best = d

    if best >= INF:
        raise Error("No path found from leftmost column to rightmost column")
    return best


def solve_part_1(data: Workshop, logger: Logger) raises -> Int:
    """Find fewest steps across the workshop after 8 recursive expansions."""
    return _solve_with_expansions(data, PART_1_EXPANSIONS, logger)


def main() raises:
    var logger = Logger()
    var data = load_data(Path("src/day_12/input.txt"))
    print("Part 1 Result:", solve_part_1(data, logger))
