from bstr import split_str, split_once_str, lines 
from extramojo.utils import include_bytes_requires_cache_clear_on_edit

comptime REAL_DATA = True
comptime DATA_PATH = "./inputs/day7_input.txt" if REAL_DATA else "./example.txt"
comptime DATA = include_bytes_requires_cache_clear_on_edit[DATA_PATH]()

comptime Symbol = UInt16
comptime StaticBstr = Span[UInt8, ImmStaticOrigin]

def b(num: StringSpan) raises -> UInt8:
    """What ord should b."""
    return UInt8(ord(num))

def b(num: StringLiteral[_]) -> UInt8:
    """What ord should b."""
    return UInt8(ord(num))

def s(bytes: Span[UInt8, _]) -> String:
    return String(unsafe_from_utf8=bytes)

struct InterningTable(Copyable, Defaultable):
    var string_to_id: Dict[StaticBstr, Symbol]
    var id_to_string: List[StaticBstr]


    def add(mut self, string: StaticBstr) -> Symbol:
        var id = self.string_to_id.setdefault(string, UInt16(len(self.id_to_string)))
        if Int(id) == len(self.id_to_string):
            self.id_to_string.append(string)
        return id
    
    def get_by_string(imm self, name: StaticBstr) raises -> Symbol:
        return self.string_to_id[name]

    def get_by_id(imm self, id: Symbol) -> StaticBstr:
        return self.id_to_string[id]

struct Environment(Copyable, Defaultable):
    # TODO: Technically this could be a list since we know how many symbols we have ahead of time...
    var bindings: Dict[Symbol, Point]

    def bind(mut self, symbol: Symbol, value: Point):
        self.bindings[symbol] = value

    def get(imm self, symbol: Symbol) -> Optional[Point]:
        return self.bindings.get(symbol)

    def __contains__(imm self, symbol: Symbol) -> Bool:
        return symbol in self.bindings

@fieldwise_init
struct Point(ImplicitlyCopyable, Writable):
    var x: Int
    var y: Int

    def __add__(imm self, other: Point) -> Point:
        return {self.x + other.x, self.y + other.y}

    def flip_signs(imm self) -> Point:
        return {self.x * -1, self.y * -1}

__union Instr(ImplicitlyCopyable, Writable):
    case at(Point)
    case away_from(Point, Symbol)
    case between(Symbol, Symbol)


def parse_instrs(mut intern: InterningTable, instrs: StaticBstr) raises -> Dict[Symbol, Instr]:
    comptime SPACE = UInt8(ord(" "))

    var parsed: Dict[Symbol, Instr] = {}

    def parse_symbol(line: StaticBstr) raises {mut intern} -> Tuple[Symbol, StaticBstr]:
        guard case .Some((lhs, rest)) = split_once_str(line, " ".as_bytes()) else:
            var symbol = intern.add(line)
            return (symbol, line[len(line)-1:]) # need a better empty return
        var symbol = intern.add(lhs)
        return (symbol, rest)
    
    def consume(line: StaticBstr, amount: Int) -> StaticBstr:
        return line[amount:]

    def peek(line: StaticBstr, amount: Int) -> StaticBstr:
        return line[0:amount]

    def parse_num(bytes: StaticBstr) -> Int:
        var num = 0
        for c in bytes:
            num = (num * 10) + Int(c - b('0'))
        return num

    def parse_point(line: StaticBstr) raises -> Instr:
        guard case .Some((lhs, rhs)) = split_once_str(line, ",".as_bytes()) else:
            raise Error("Invalid Point")
        return .at(Point(parse_num(lhs), parse_num(rhs)))
    
    def parse_between(line: StaticBstr) raises {imm parse_symbol} -> Instr:
        var (a, rest) = parse_symbol(line)
        rest = consume(rest, 4)
        var (b, _) = parse_symbol(rest)
        return .between(a, b)

    def parse_from(line: StaticBstr) raises {imm parse_symbol} -> Instr:
        guard case .Some((a_num, rest)) = split_once_str(line, ",".as_bytes()) else:
            raise Error("Invalid From.")

        def num_signed(bytes: StaticBstr) -> Int:
            var sign = bytes[0]
            var num = parse_num(bytes[1:])
            return num if sign == b('+') else num * -1
        
        guard case .Some((b_num, remainder)) = split_once_str(rest, " ".as_bytes()) else:
            raise Error("Invlaid From.")
        
        var a = num_signed(a_num)
        var b = num_signed(b_num)
        var raw_symbol = consume(remainder, 5)
        var (symbol, _) = parse_symbol(raw_symbol)

        return .away_from(Point(a, b), symbol)

    for line in lines(DATA):
        var (symbol, rest) = parse_symbol(line)
        rest = consume(rest, 3)
        # Either at, a point, or between
        match peek(rest, 1):
            case [== b('a')]: # at
                rest = consume(rest, 3)
                parsed[symbol] = parse_point(rest)
            case [== b('b')]: # between
                rest = consume(rest, 8)
                parsed[symbol] = parse_between(rest)
            case _: # away from
                parsed[symbol] = parse_from(rest)

    return parsed^

def eval(start: Symbol, thunks: Dict[Symbol, Instr], mut env: Environment, imm strings: InterningTable) raises -> Point:
    var stack: List[Symbol] = []
    stack.append(start)

    while len(stack) > 0:
        var symbol = stack.pop()
        
        if symbol in env:
            continue

        stack.append(symbol)
        match thunks[symbol]:
            case .at(point):
                env.bind(symbol, point)
            case .away_from(dist, other_symbol):
                if case .Some(other_point) = env.get(other_symbol):
                    env.bind(symbol, other_point + dist)
                else:
                    stack.append(other_symbol)
            case .between(a_symbol, b_symbol):
                match (env.get(a_symbol), env.get(b_symbol)):
                case .None, .None:
                    # TODO: does order matter?
                    stack.append(b_symbol)
                    stack.append(a_symbol)
                case .None, .Some:
                    stack.append(a_symbol)
                case .Some, .None:
                    stack.append(b_symbol)
                case .Some(a), .Some(b):
                    var dx = (a.x - b.x) // 2
                    var dy = (a.y - b.y) // 2

                    env.bind(symbol, Point(b.x + dx, b.y + dy))

 
    return env.get(start).value()

def part_a() raises:
    var strings = InterningTable()
    var env = Environment()
    var thunks = parse_instrs(strings, DATA)

    # Pretty print instructions
    # for instr in thunks.items():
    #     print(s(strings.id_to_string[instr.key]), t"({instr.key})", " => ", instr.value)

    var x = strings.get_by_string("SHOVEL".as_bytes())

    var answer = eval(x, thunks, env, strings)
    print(t"Answer: {answer}")

def part_b() raises:
    print("I give up.")

def main() raises:
    part_a()
