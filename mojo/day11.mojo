from bstr import find_byteset, split_str, split_once_str, lines 
from extramojo.utils import include_bytes_requires_cache_clear_on_edit
from std.os import abort
from threads import spawn

comptime REAL_DATA = True
comptime DATA_PATH = "./inputs/day11_input.txt" if REAL_DATA else "./example.txt"
comptime DATA = include_bytes_requires_cache_clear_on_edit[DATA_PATH]()

comptime StaticBstr = Span[UInt8, ImmStaticOrigin]

def b(str: StringLiteral[_]) -> StaticBstr:
   return str.as_bytes()

def s(bstr: StaticBstr) -> String:
    return String(unsafe_from_utf8=bstr)


def parse_num(bytes: StaticBstr) -> Int:
    var cursor = 0
    var negate = bytes[0] == UInt8(ord("-"))
    cursor += 1 if negate else 0
    var ret = 0
    for b in bytes[cursor:]:
        ret = ret * 10 + Int(b - UInt8(ord('0')))
    ret *= -1 if negate else 1
    return ret


__union Op(Copyable, Writable):
    case add(Int)
    case sub(Int)

__union Cond(Copyable, Writable):
    case lt(Int)
    case gt(Int)

    @staticmethod
    def from_byte(cond: UInt8, value: Int) raises -> Self:
        match cond:
        case == UInt8(ord('<')):
            return .lt(value)
        case == UInt8(ord('>')):
            return .gt(value)
        case _:
            raise Error(t"Invalid cond: {chr(Int(cond))}")

comptime _ACC = b("acc")
comptime _EQ = b("=")
comptime _PLUS = b("+")
comptime _MINUS = b("-")
comptime _IF = b("if")

@fieldwise_init
struct Instruction(Copyable, Writable):
    var op: Op
    var cond: Optional[Cond]

    @staticmethod
    def from_line(line: StaticBstr) raises -> Self:

        var values = Array[StaticBstr, 9](fill=b(""))
        var n = 0
        for split in split_str(line, b(" ")):
            values[n] = split
            n += 1
        
        match values[:n]:
        case [==_ACC, ==_EQ, ==_ACC, ==_PLUS, value, ==_IF, ==_ACC, cond, cond_value]:
            return Self(.add(parse_num(value)), Cond.from_byte(cond[0], parse_num(cond_value)))
        case [==_ACC, ==_EQ, value, ==_MINUS, ==_ACC, ==_IF, ==_ACC, cond, cond_value]:
            return Self(.sub(parse_num(value)), Cond.from_byte(cond[0], parse_num(cond_value)))
        case [==_ACC, ==_EQ, ==_ACC, ==_PLUS, value]:
            return Self(.add(parse_num(value)), None)
        case [==_ACC, ==_EQ, value, ==_MINUS, ==_ACC]:
            return Self(.sub(parse_num(value)), None)
        case _:
            raise Error(t"Invalid line: {s(line)}")

@fieldwise_init
struct Computer(Copyable):
    var acc: Int

    def run(mut self, instr: Instruction):

        match instr:
        case Instruction(op=.add(value), cond=.None):
            self.acc += value
        case Instruction(op=.add(value), cond=.Some(.lt(cond_value))):
            self.acc += value if self.acc < cond_value else 0
        case Instruction(op=.add(value), cond=.Some(.gt(cond_value))):
            self.acc += value if self.acc > cond_value else 0
        case Instruction(op=.sub(value), cond=.None):
            self.acc = value - self.acc
        case Instruction(op=.sub(value), cond=.Some(.lt(cond_value))):
            self.acc = value - self.acc if self.acc < cond_value else self.acc
        case Instruction(op=.sub(value), cond=.Some(.gt(cond_value))):
            self.acc = value - self.acc if self.acc > cond_value else self.acc
        # compiler can't figure out exhaustiveness on nested unions I guess?
        case _:
            abort("This can't happen")

    @staticmethod
    def exec(start: Int, instrs: Span[Instruction, _]) -> Int:
        var c = Computer(start)
        for instr in instrs:
            c.run(instr)
        return c.acc


@fieldwise_init
struct CountInput(Copyable):
    var start: Int
    var length: Int
    var program: List[Instruction]

def check(input: CountInput) raises -> Int:
    var count = 0
    for offset in range(input.length):
        count += 1 if Computer.exec(input.start + offset, input.program) == 2026 else 0
    return count

def part_a() raises:
    var computer = Computer(2026)
    for line in lines(DATA):
        var instr = Instruction.from_line(line)
        computer.run(instr)
    print(t"Answer: {computer.acc}")

def part_b() raises:
    # Based on staring at plots of the points, we are just brute forcing it
    # I'm sure that there is a math way to handling the discontinuous function, but I can't figure it out.
    var program = [Instruction.from_line(line) for line in lines(DATA)]
    comptime lower = Int128(Int64.MIN)
    comptime upper = Int128(Int64.MAX)

    abort("Yeah no.")

    comptime workers = 32
    var width = Int128(upper) - Int128(lower) + 1
    def batch(i: Int) {imm} -> CountInput:
        var begin = width * Int128(i) // workers
        var end = width * Int128(i + 1) // workers
        return CountInput(Int(Int128(lower) + begin), Int(end - begin), program.copy())

    var jobs = [spawn[check](batch(i)) for i in range(workers)]
    var count = 0
    for i in range(0, len(jobs)):
        count += jobs[i].join()

    print(t"Answer: {count}")


def main() raises:
    part_b()
