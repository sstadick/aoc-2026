from bstr import split_str, split_once_str, lines_by_byte 
from extramojo.utils import include_bytes_requires_cache_clear_on_edit
from std.os import abort
from std.math import sqrt
from std.collections import Set

comptime REAL_DATA = True 
comptime DATA_PATH = "./inputs/day6_input.txt" if REAL_DATA else "./example.txt"
comptime DATA = include_bytes_requires_cache_clear_on_edit[DATA_PATH]()

comptime Coord = Tuple[Int, Int]  # (x, y)

@fieldwise_init
struct Anchor(Copyable):
    var id: UInt16
    var xy: Coord

@inline(.always)
def parse_num(bytes: ImmSpan[UInt8, _]) -> UInt16:
    var num: UInt16 = 0
    for b in bytes:
        num = (num * 10) + UInt16(b - UInt8(ord("0")))
    return num

struct Node(Copyable, Writable, Hashable, Equatable, Movable):
    var id: UInt16
    var connections: Array[UInt16, 4]
    var conn_len: Int

    def __init__(out self, id: UInt16):
        self.id = id
        self.connections = Array[UInt16, 4](fill=0)
        self.conn_len = 0

    def __eq__(self, other: Self) -> Bool:
        return self.id == other.id
    
    def append(mut self, id: UInt16):
        self.connections[self.conn_len] = id
        self.conn_len += 1

    def is_corner(imm self) -> Bool:
        return self.conn_len == 2
    
    def is_edge(imm self) -> Bool:
        return self.conn_len == 3
    
    def is_inner(imm self) -> Bool:
        return self.conn_len == 4
    
    def connections_contain(imm self, to_check: UInt16) -> Bool:
        for i in range(0, self.conn_len):
            if self.connections[i] == to_check:
                return True
        return False


__union NeededNext(Copyable):
    """The type of node needed next, and the known nodes it must connect to."""
    case edge(UInt16)
    case corner(UInt16)
    case inner(UInt16, UInt16)
    case answer(UInt16)
    case end()

struct Grid(Copyable, Writable):
    var rows: Int
    var cols: Int
    var grid: List[List[Node]]

    var curr_row: Int
    var curr_col: Int
    var direction: Int

    var mid_row: Int
    var mid_col: Int

    def __init__(out self, rows: Int, cols: Int):
        self.rows = rows
        self.cols = cols
        self.grid = List[List[Node]](length=rows, fill=List[Node](length=cols, fill=Node(0)))

        self.curr_row = 0
        self.curr_col = 0
        self.direction = 1

        self.mid_row = rows // 2
        self.mid_col = cols // 2

    def write_to(self, mut writer: Some[Writer]):
        for row in range(self.rows):
            for col in range(self.cols):
                writer.write(self.grid[row][col].id, ", ")
            writer.write("\n")


    def _local_xy(self, id: UInt16) raises -> Coord:
        for row in range(self.rows):
            for col in range(self.cols):
                if self.grid[row][col].id == id:
                    return (col, row)
        raise Error(t"Light {id} is not in the grid")

    def coordinates_of(self, id: UInt16, a: Anchor, b: Anchor, c: Anchor) raises -> Coord:
        """Map a light into puzzle coordinates using three known lights."""
        var origin = self._local_xy(a.id)
        var local_b = self._local_xy(b.id)
        var local_c = self._local_xy(c.id)
        var target = self._local_xy(id)

        def project(p: Coord, swap: Bool, sx: Int, sy: Int) {imm origin, imm a} -> Coord:
            var dx = p[0] - origin[0]
            var dy = p[1] - origin[1]
            if swap:
                dx, dy = dy, dx
            return (a.xy[0] + sx * dx, a.xy[1] + sy * dy)

        for swap_axes in range(2):
            var swap = swap_axes != 0
            for sx in range(-1, 2, 2):
                for sy in range(-1, 2, 2):
                    if (
                        project(local_b, swap, sx, sy) == b.xy
                        and project(local_c, swap, sx, sy) == c.xy
                    ):
                        return project(target, swap, sx, sy)
        raise Error("No grid orientation matches the anchors")

    def add[provide_answer: Bool = True](mut self, var node: Node) -> NeededNext:
        """Add nodes to the grid, going in the following pattern.

        >>>>>>>
        <<<<<<<
        >>>>>>>
        """
        var prev_id = node.id
        self.grid[self.curr_row][self.curr_col] = node^

        comptime if provide_answer:
            if self.curr_row == self.mid_row and self.curr_col == self.mid_col:
                return .answer(prev_id)

        self.curr_col += self.direction
        if self.curr_col >= self.cols or self.curr_col < 0:
            if self.direction == 1:
                self.curr_col = self.cols - 1
                self.curr_row += 1
                self.direction = -1
            else:
                self.curr_col = 0
                self.curr_row += 1
                self.direction = 1

            if self.curr_row >= self.rows:
                return .end()

        
        if self.curr_row == 0 and self.curr_col == self.cols-1:
            # Handle top row corner
            return .corner(prev_id)
        elif self.curr_row == self.rows - 1 and (self.curr_col == 0 or self.curr_col == self.cols - 1):
            # Handle bottom row corner
            return .corner(prev_id)
        elif self.curr_row == 0 or (self.curr_col == self.cols-1 or self.curr_col == 0):
            # Handle top row edges
            return .edge(prev_id)
        elif self.curr_row == self.rows-1:
            return .edge(prev_id)
        else:
            return .inner(prev_id, self.grid[self.curr_row-1][self.curr_col].id)

def parse_nodes(mut seen: Set[UInt16]) -> List[Node]:
    var raw_nodes: List[Node] = []
    var max_id: UInt16 = 0
    for line in lines_by_byte(DATA):
        if case .Some((lhs, rhs)) = split_once_str(line, "-".as_bytes()):
            var id = parse_num(lhs)
            var node = Node(id)
            seen.add(id)

            if id > max_id:
                max_id = id
            
            for connected_id_raw in split_str(rhs, ",".as_bytes()):
                var connected_id = parse_num(connected_id_raw)
                node.append(connected_id)
                seen.add(connected_id)
                
                if connected_id > max_id:
                    max_id = connected_id
            raw_nodes.append(node^)

    # slot them in
    # Node 0 is just a blank node
    var nodes = List[Node](length=Int(max_id) + 1, fill_with=lambda (i: Int)->Node: Node(UInt16(i)))
    for rnode in raw_nodes:
        ref node = nodes[rnode.id]
        
        # Draw all connetions both ways
        for rnode_i in range(rnode.conn_len):
            var conn = rnode.connections[rnode_i]
            node.append(conn)
            ref connected = nodes[conn]
            connected.append(node.id)
    return nodes^

def part_a() -> UInt16:
    # Parse the nodes and track the largest
    var seen = Set[UInt16]()
    var nodes = parse_nodes(seen)

    var side_len = sqrt(len(seen))
    var grid = Grid(side_len, side_len)
    var corner = Node(0)
    for node in nodes:
        if node.conn_len == 2:
            corner = node.copy()

    assert corner.id != 0

    # Start filling in the grid
    seen.clear()
    var point = corner.copy()
    while True:
        seen.add(point.id)
        match grid.add(point.copy()):
            # The grid tells us what kind of point, and the required connection it would have
            case .edge(connected_id):
                # One of these connections is the next point
                ref known_conn = nodes[connected_id]
                for conn_i in range(0, known_conn.conn_len):
                    var next_id = known_conn.connections[conn_i]
                    if nodes[next_id].is_edge() and next_id not in seen:
                        point = nodes[next_id].copy()
                        break
            case .corner(connected_id):
                # One of these connections is the next point
                ref known_conn = nodes[connected_id]
                for conn_i in range(0, known_conn.conn_len):
                    var next_id = known_conn.connections[conn_i]
                    if nodes[next_id].is_corner() and next_id not in seen:
                        point = nodes[next_id].copy()
                        break
            case .inner(connected_id_a, connected_id_b):
                # One of these connections is the next point
                ref known_conn_a = nodes[connected_id_a]

                for conn_i in range(0, known_conn_a.conn_len):
                    var next_id = known_conn_a.connections[conn_i]
                    if next_id not in seen and nodes[next_id].is_inner() and nodes[next_id].connections_contain(connected_id_b):
                        point = nodes[next_id].copy()
                        break
            case .answer(answer_id):
                return answer_id
            case .end():
                abort("Should not happen in part a")

def part_b(target_id: UInt16, a: Anchor, b: Anchor, c: Anchor) raises -> Coord:
    # Parse the nodes and track the largest
    var seen = Set[UInt16]()
    var nodes = parse_nodes(seen)

    var side_len = sqrt(len(seen))
    var grid = Grid(side_len, side_len)
    var corner = Node(0)
    for node in nodes:
        if node.conn_len == 2:
            corner = node.copy()

    assert corner.id != 0

    # Start filling in the grid
    seen.clear()
    var point = corner.copy()
    while True:
        seen.add(point.id)
        match grid.add[False](point.copy()):
            # The grid tells us what kind of point, and the required connection it would have
            case .edge(connected_id):
                # One of these connections is the next point
                ref known_conn = nodes[connected_id]
                for conn_i in range(0, known_conn.conn_len):
                    var next_id = known_conn.connections[conn_i]
                    if nodes[next_id].is_edge() and next_id not in seen:
                        point = nodes[next_id].copy()
                        break
            case .corner(connected_id):
                # One of these connections is the next point
                ref known_conn = nodes[connected_id]
                for conn_i in range(0, known_conn.conn_len):
                    var next_id = known_conn.connections[conn_i]
                    if nodes[next_id].is_corner() and next_id not in seen:
                        point = nodes[next_id].copy()
                        break
            case .inner(connected_id_a, connected_id_b):
                # One of these connections is the next point
                ref known_conn_a = nodes[connected_id_a]

                for conn_i in range(0, known_conn_a.conn_len):
                    var next_id = known_conn_a.connections[conn_i]
                    if next_id not in seen and nodes[next_id].is_inner() and nodes[next_id].connections_contain(connected_id_b):
                        point = nodes[next_id].copy()
                        break
            case .answer(answer_id):
                abort("Should not happen in part b")
            case .end():
                break

    return grid.coordinates_of(target_id, a, b, c)

def main() raises:
    comptime target_id: UInt16 = 2026 if REAL_DATA else 7
    comptime if REAL_DATA:
        var xy = part_b(target_id, Anchor(1, (47, 30)), Anchor(2, (29, 59)), Anchor(3, (56, 35)))
        print("Answer: ", xy)
    else:
        var xy = part_b(target_id, Anchor(1, (11, 20)), Anchor(2, (10, 22)), Anchor(3, (12, 20)))
        print("Answer: ", xy)
