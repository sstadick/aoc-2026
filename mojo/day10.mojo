
from bstr import find_byteset, split_str, split_once_str, lines 
from extramojo.utils import include_bytes_requires_cache_clear_on_edit
from std.collections import BinaryHeap
from std.os import abort

comptime REAL_DATA = True
comptime DATA_PATH = "./inputs/day10_input.txt" if REAL_DATA else "./example.txt"
comptime DATA = include_bytes_requires_cache_clear_on_edit[DATA_PATH]()

comptime StaticBstr = Span[UInt8, ImmStaticOrigin]

comptime ROBOT = b("@")
comptime PATH = b(".")
comptime SHELTER = b("S")
comptime BLOCKED = b("#")

def b(num: StringLiteral[_]) -> UInt8:
    """What ord should b."""
    return UInt8(ord(num))

@fieldwise_init
struct Point(ImplicitlyCopyable, Equatable, Hashable, Movable, Writable):
    var x: Int
    var y: Int

    def __add__(imm self, other: Point) -> Point:
        return {self.x + other.x, self.y + other.y}

struct Grid(Copyable):
    var rows: Int
    var cols: Int
    var _inner: List[List[UInt8]]

    var robots: List[Point]
    var stops: List[Point]


    comptime above = Point(0, 1)
    comptime below = Point(0, -1)
    comptime left = Point(-1, 0)
    comptime right = Point(1, 0)

    def __init__(out self, data: ImmSpan[UInt8, _]):
        var rows = 0
        var inner = List[List[UInt8]]()
        var robots = List[Point]()
        var stops = List[Point]()
        for line in lines(data):
            inner.append(List(line))

            # Scan for robots and stops
            for i in range(0, len(line)):
                if line[i] == ROBOT:
                    robots.append(Point(i, rows))
                elif line[i] == SHELTER:
                    stops.append(Point(i, rows))

            rows += 1

        self.rows = len(inner)
        self.cols = len(inner[0])
        self._inner = inner^
        self.robots = robots^
        self.stops = stops^


    def neighbors(imm self, point: Point) -> Array[Point, 4]:
        """Get the neighbors of a point.
        
        Returns in order: above, below, left, right.
        """
        return [
            point + self.above,
            point + self.below,
            point + self.left,
            point + self.right,
        ]
    
    def get(imm self, point: Point) -> UInt8:
        """Get a point, if it's off the grid, return BLOCKED."""
        if point.y >= self.rows or point.x > self.cols:
            return BLOCKED
        return self._inner[point.y][point.x]


    def home_robots(imm self) -> Int:
        """For each robot, find the min steps to home it.
        
        Returns the sum of the min steps for all the robots on this grid.
        """
        var sum = 0
        for robot in self.robots:
            var min_steps = self._home_robot(robot)
            sum += min_steps
        return sum

    def _home_robot(imm self, robot: Point) -> Int:
        # BFS with early exit
        var frontier = List[Point]()
        frontier.append(robot)
        var came_from = Dict[Point, Optional[Point]]()
        came_from[robot] = None
        var stopped_on: Optional[Point] = None

        while len(frontier) > 0:
            var current = frontier.pop()

            if self.get(current) == SHELTER:
                stopped_on = current
                break

            for next in self.neighbors(current):
                # TODO: better costing
                if next not in came_from and self.get(next) != BLOCKED:
                    frontier.append(next)
                    came_from[next] = current

        if case .Some(stopped) = stopped_on:
            var current = stopped
            var steps = 0
            while current != robot:
               steps += 1
               current = came_from.get(current).value().value()

            return steps
        return -1


    def _generate_costs(imm self, start: Point, stop: Point) raises -> Dict[Point, Int]:
        # BFS with early exit
        var frontier = BinaryHeap[Node[Point]]()
        frontier.push(Node(0, start))
        var came_from = Dict[Point, Optional[Point]]()
        came_from[start] = None
        var cost_so_far = Dict[Point, Int]()
        cost_so_far[start] = 0

        while len(frontier) > 0:
            var current = frontier.pop().into_locs()

            for next in self.neighbors(current):
                var new_cost = cost_so_far[current] + 1
                if (next not in cost_so_far or new_cost < cost_so_far[next]) and self.get(next) != BLOCKED:
                    cost_so_far[next] = new_cost
                    frontier.push(Node(-new_cost, next))
                    came_from[next] = current

        return cost_so_far^

    def home_robots_broadcast(imm self) raises -> Int:
        """All robots get the same instruction set."""

        # BFS With cost function
        # When a robot would hit a wall, don't change its pos, keep it where it is
        var best_costs = [self._generate_costs(self.stops[i], self.robots[i]) for i in range(0, len(self.robots))]
        var start = RoboLocs(self.robots.copy())
        var frontier = BinaryHeap[Node[RoboLocs]]()
        frontier.push(Node(0, start.copy()))
        var stopped_on: Optional[RoboLocs] = None

        var came_from = Dict[RoboLocs, Optional[RoboLocs]]()
        var cost_so_far = Dict[RoboLocs, Int]()
        came_from[start.copy()] = None
        cost_so_far[start.copy()] = 0

        while len(frontier) > 0:
            var current = frontier.pop().into_locs()
            
            if current.done(self):
                stopped_on = current.copy()
                break
            
            for dir in [self.above, self.below, self.left, self.right]:
                var new_cost = cost_so_far[current.copy()] +  1
                var next = current.advance(dir, self)

                if next not in cost_so_far or new_cost < cost_so_far[next]:
                    cost_so_far[next.copy()] = new_cost
                    var priority = new_cost + next.heuristic(best_costs)
                    frontier.push(Node(-priority, next.copy()))
                    came_from[next^] = current.copy()

        if case .Some(stopped) = stopped_on:
            var current = stopped.copy()
            var steps = 0
            while current != start:
               steps += 1
               current = came_from.get(current).value().value().copy()

            return steps

        return 0


@fieldwise_init
struct RoboLocs(Copyable, Equatable, Hashable, Movable, Writable, Sized):
    var locs: List[Point]

    def __len__(imm self)->Int:
        return len(self.locs)

    def done(imm self, imm grid: Grid) -> Bool:
        for p in self.locs:
            if grid.get(p) != SHELTER:
                return False
        return True

    def advance(imm self, dir: Point, imm grid: Grid) -> Self:
        var ret = self.copy()
        for ref p in ret.locs:
            var new = p + dir
            if grid.get(new) == BLOCKED:
                continue
            p = new
        return ret^
    
    def heuristic(imm self, imm best_costs: List[Dict[Point, Int]]) raises -> Int:
        var max = 0
        for i, r in enumerate(self.locs):
            var cost = best_costs[i][r]

            if cost > max:
                max = cost

        return max



@fieldwise_init
struct Node[T: Movable & Deinitable & Copyable](Copyable, Writable, Comparable, Deinitable):
    var prio: Int
    var locs: Self.T 

    def __lt__(imm self, imm other: Self) -> Bool:
        return self.prio < other.prio

    def into_locs(deinit self) -> Self.T:
        return self.locs^


def part_a():
    """Find the min steps for robots to reach shelter.
    
    It is once again time for: https://www.redblobgames.com/pathfinding/a-star/introduction.html
    """

    var product = 1
    for chunk in split_str(DATA, "\n\n".as_bytes()):
        var grid = Grid(chunk)
        var sum = grid.home_robots()
        product *= sum
    print(t"Answer: {product}")


def part_b() raises:
    var product = 1
    for chunk in split_str(DATA, "\n\n".as_bytes()):
        var grid = Grid(chunk)
        var sum = grid.home_robots_broadcast()
        product *= sum
    print(t"Answer: {product}")




def main() raises:
    part_a()
