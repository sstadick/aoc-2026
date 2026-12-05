
from extramojo.utils import include_bytes_requires_cache_clear_on_edit
from bstr import lines_by_byte
from std.collections import Set
from bstr import split_str, trim_end

#comptime DATA = include_bytes_requires_cache_clear_on_edit["./example.txt"]()
comptime DATA = include_bytes_requires_cache_clear_on_edit["./inputs/day5_input.txt"]()
comptime NUM_OPS  = count(UInt8(ord("]")), DATA)

def count(needle: UInt8, haystack: Span[UInt8, _]) -> Int:
    var count = 0
    for b  in haystack:
        count += 1 if b == needle else 0
    return count

__union FancyOp(ImplicitlyCopyable):
    case Append(UInt8)
    case Mul(UInt8)
    case Div(UInt8)
    case Flip(UInt8, UInt8)
    case Octal()
    case Bksp()

def parse_ops[N: Int](bytes: ImmSpan[UInt8, _], mut results: Array[FancyOp, N]):
    comptime ZERO = UInt8(ord("0"))
    var idx = 0
    for op in split_str(trim_end(bytes), " ".as_bytes()):
        if len(op) == 3:
            results[idx] = .Append(op[1] - ZERO)
        elif op[1] == UInt8(ord("*")):
            results[idx] = .Mul(op[2] - ZERO)
        elif op[1] == UInt8(ord("/")):
            results[idx] = .Div(op[2] - ZERO)
        elif op[2] == UInt8(ord("-")):
            results[idx] = .Flip(op[1] - ZERO,  op[4] - ZERO)
        elif op[1] == UInt8(ord("o")):
            results[idx] = .Octal()
        elif op[1] == UInt8(ord("b")):
            results[idx] = .Bksp()
        idx += 1
    assert(idx == len(results))

struct Screen(ImplicitlyCopyable):
    var value: UInt16

    @inline(.always)
    def __init__(out self):
        self.value = 0

    @inline(.always)
    def __init__(out self, initial: UInt16):
        self.value = initial

    @inline(.always)
    def apply[overflow_protection: Bool=False](mut self, imm op: FancyOp):
        match op:
            case .Append(value):
                comptime if overflow_protection:
                    if UInt32(self.value) * 10 + UInt32(value) > 9999:
                        return
                self.append(value)
            case .Mul(value):
                comptime if overflow_protection:
                    if UInt32(self.value) * UInt32(value) > 9999:
                        return
                self.mul(value)
            case .Div(value):
                self.div(value)
            case .Flip(a, b):
                self.flip(a, b)
            case .Octal():
                comptime if overflow_protection:
                    # A fifth octal digit won't fit on the display.
                    if self.value > 0o7777:
                        return
                self.octal()
            case .Bksp():
                self.bksp()

    @inline(.always)
    def append(mut self, value: UInt8):
        self.value = (self.value *  10) + UInt16(value)

    @inline(.always)
    def mul(mut self, value: UInt8):
        self.value *= UInt16(value)

    @inline(.always)
    def div(mut self, value: UInt8):
        self.value //= UInt16(value)

    @inline(.always)
    def flip(mut self, a: UInt8, b: UInt8):
        var new: UInt16 = 0 
        var mul: UInt16 = 1
        
        while True:
            var bits = self.value % 10
            new = new + ((UInt16(b) if bits == UInt16(a) else bits) * mul)
            self.value //= 10
            mul *= 10
            if self.value == 0: break
        self.value = new

    @inline(.always)
    def octal(mut self):
        var new: UInt16 = 0 
        var mul: UInt16 = 1
        while self.value > 0:
            var bits = self.value % 8
            new = new + (bits * mul)
            self.value //= 8
            mul *= 10
        self.value = new

    @inline(.always)
    def bksp(mut self):
        self.value //= 10

def part_a():
    var ops = Array[FancyOp, NUM_OPS](uninitialized=True)
    parse_ops(DATA, ops)

    # For every combo of 3 of those, get the sum of the discrete values
    var screens: Set[UInt16] = {}
    for a in ops:
        var a_screen = Screen()
        a_screen.apply(a)
        screens.add(a_screen.value)
        for b in ops:
            var b_screen = Screen(a_screen.value)
            b_screen.apply(b)
            screens.add(b_screen.value)
            for c in ops:
                var c_screen = Screen(b_screen.value)
                c_screen.apply(c)
                screens.add(c_screen.value)

    var sum: UInt64 = 0
    for v in screens:
        sum += UInt32(v)

    print("Answer: ", sum)


def walk[N: Int](seed_screen: Screen, imm ops: Array[FancyOp, N], mut answers: Set[UInt16]):
    var possible = List[UInt16](capacity=len(ops) * 4)

    possible.append(seed_screen.value)
    while len(possible) > 0:
        var seed = possible.pop()
        if not seed in answers:
            answers.add(seed)
            comptime for i in range(0, N):
                var op = ops[i]
                var s = Screen(seed)
                s.apply[True](op)
                possible.append(s.value)


def part_b():
    var ops = Array[FancyOp, NUM_OPS](uninitialized=True)
    parse_ops(DATA, ops)

    var screens: Set[UInt16] = {}
    walk(Screen(), ops, screens)

    var sum: UInt32 = 0
    for v in screens:
        sum += UInt32(v)

    print("Answer: ", sum)

def main() raises:
    part_b()



@fieldwise_init
struct TestCase(Copyable):
    var answer: UInt16
    var ops: List[FancyOp]

def test_all_ops() raises:
    var cases: List[TestCase] = [
        TestCase(0, []),
        TestCase(1, [.Append(9), .Octal(), .Bksp()]),
        TestCase(2, [.Append(9), .Div(2), .Div(2)]),
        TestCase(4, [.Append(9), .Div(2)]),
        TestCase(5, [.Append(9), .Octal(), .Div(2)]),
        TestCase(8, [.Append(9), .Mul(9), .Bksp()]),
        TestCase(9, [.Append(9)]),
        TestCase(11, [.Append(9), .Octal()]),
        TestCase(13, [.Append(9), .Octal(), .Octal()]),
        TestCase(36, [.Append(9), .Div(2), .Mul(9)]),
        TestCase(40, [.Append(9), .Mul(9), .Div(2)]),
        TestCase(49, [.Append(9), .Append(9), .Div(2)]),
        TestCase(81, [.Append(9), .Mul(9)]),
        TestCase(89, [.Append(9), .Mul(9), .Flip(1, 9)]),
        TestCase(99, [.Append(9), .Append(9)]),
        TestCase(119, [.Append(9), .Octal(), .Append(9)]),
        TestCase(121, [.Append(9), .Mul(9), .Octal()]),
        TestCase(143, [.Append(9), .Append(9), .Octal()]),
        TestCase(729, [.Append(9), .Mul(9), .Mul(9)]),
        TestCase(819, [.Append(9), .Mul(9), .Append(9)]),
        TestCase(891, [.Append(9), .Append(9), .Mul(9)]),
        TestCase(999, [.Append(9), .Append(9), .Append(9)]),
    ]

    var failures = 0
    for test in cases:
        var screen = Screen()
        for op in test.ops:
            screen.apply(op)
        if screen.value != test.answer:
            print("Expected", test.answer, "but got", screen.value)
            failures += 1
    if failures:
        raise Error("Day 5: ", failures, " test cases failed")
    print("All tests passed.")

