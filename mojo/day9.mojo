
from bstr import split_str, split_once_str, lines 
from extramojo.utils import include_bytes_requires_cache_clear_on_edit
from std.sys import simd_width_of
from std.sys import masked_load
from std.algorithm import vectorize
from std.bit import pop_count
from std.math import iota

comptime REAL_DATA = True
comptime DATA_PATH = "./inputs/day9_input.txt" if REAL_DATA else "./example.txt"
comptime DATA = include_bytes_requires_cache_clear_on_edit[DATA_PATH]()

comptime StaticBstr = Span[UInt8, ImmStaticOrigin]

def b(num: StringLiteral[_]) -> UInt8:
    """What ord should b."""
    return UInt8(ord(num))


comptime UP: UInt8 = 0b0010
comptime DOWN: UInt8 = 0b0001
comptime LEFT: UInt8 = 0b0100
comptime RIGHT: UInt8 = 0b1000

comptime BLOCKED: UInt8 = 0b0000 # #
comptime DAMAGED: UInt8 = 0b1111 # .
# technically anything that isn't one of the other values will be counted as damaged

comptime UP_DOWN: UInt8 = UP | DOWN # |
comptime UP_LEFT: UInt8 = UP | LEFT  # J
comptime UP_RIGHT: UInt8 = UP | RIGHT  # L
comptime DOWN_RIGHT: UInt8 = DOWN | RIGHT # F
comptime DOWN_LEFT: UInt8 = DOWN | LEFT # 7
comptime LEFT_RIGHT: UInt8 = LEFT | RIGHT # -


comptime U8WIDTH = simd_width_of[UInt8]()
comptime U32WIDTH = simd_width_of[UInt32]()
comptime WIDE_T = SIMD[.uint32, U32WIDTH]

struct Grid(Copyable, Writable):
    comptime vec = SIMD[.uint8, U8WIDTH]
    comptime rowtype = List[Self.vec]
    var rows: Int
    var cols: Int
    var data: List[Self.rowtype] # Stored as rows


    comptime _tiles = [
        (b("|"), UP_DOWN),
        (b("J"), UP_LEFT),
        (b("L"), UP_RIGHT),
        (b("F"), DOWN_RIGHT),
        (b("7"), DOWN_LEFT),
        (b("-"), LEFT_RIGHT),
        (b("#"), BLOCKED),
    ]

    comptime _costs = [
        (UP_DOWN, 2),
        (LEFT_RIGHT, 3),
        (DOWN_RIGHT, 5),
        (DOWN_LEFT, 7),
        (UP_RIGHT, 11),
        (UP_LEFT, 13)
    ]

    @staticmethod
    def decode(raw: Self.vec) -> Self.vec:
        var bits = Self.vec(DAMAGED)
        comptime for ch, value in Self._tiles:
            bits = raw.eq(Self.vec(ch)).select(Self.vec(value), bits)
        return bits

    @staticmethod
    def encode(bits: Self.vec) -> Self.vec:
        comptime dot = b(".")
        var raw = Self.vec(dot)
        comptime for ch, value in Self._tiles:
            raw = bits.eq(Self.vec(value)).select(Self.vec(ch), raw)
        return raw

    def prune_connections(mut self) -> Bool:
        """Prune one pass and report whether any tile lost a possible direction."""
        if self.rows == 0:
            return False
        var changed = False
        # Walk down each chunk-column to reuse the vectors above and below.
        var chunks = len(self.data[0])
        for x in range(chunks):
            var above = Self.vec(BLOCKED)
            var center = self.data[0][x]
            for y in range(self.rows):
                var below = Self.vec(BLOCKED)
                if y + 1 < self.rows:
                    below = self.data[y + 1][x]

                var left = center.shift_right[1]()
                var right = center.shift_left[1]()
                # Fill in the holes created by the shift
                if x > 0:
                    left[0] = self.data[y][x - 1][U8WIDTH - 1]
                if x + 1 < chunks:
                    right[U8WIDTH - 1] = self.data[y][x + 1][0]

                var u = (above & DOWN) << 1
                var d = (below & UP) >> 1
                var l = (left & RIGHT) >> 1
                var r = (right & LEFT) << 1
                var possible = center & (u | d | l | r)

                # A neighbor with exactly two directions must use both of them.
                var required = (
                    pop_count(above).eq(2).select(u, 0)
                    | pop_count(below).eq(2).select(d, 0)
                    | pop_count(left).eq(2).select(l, 0)
                    | pop_count(right).eq(2).select(r, 0)
                )
                var updated = pop_count(required).eq(2).select(possible & required, possible)
                changed |= updated != center
                self.data[y][x] = updated
                above = center
                center = below
        return changed

    def print_cost(imm self) -> UInt64:
        var total_costs = SIMD[.uint64, U32WIDTH](0)
        for y, row in enumerate(self.data):
            for x, chunk in enumerate(row):
                


                comptime for offset in range(0, U8WIDTH, U32WIDTH):
                    var wide = chunk.slice[U32WIDTH, offset=offset]().cast[.uint32]()
                    var costs = WIDE_T(0)

                    comptime for tile, cost in Self._costs:
                        costs = wide.eq(WIDE_T(tile)).select(WIDE_T(cost), costs)

                    # Mul by the factor
                    var col = iota[.uint32, U32WIDTH](UInt32(x * U8WIDTH + offset))
                    var factor = WIDE_T(UInt32(y + 1)) + col * 1000
                    total_costs += (costs * factor).cast[.uint64]()

        return total_costs.reduce_add()



    def write_to(self, mut writer: Some[Writer]):
        for y, row in enumerate(self.data):
            if y > 0:
                writer.write("\n")
            var remaining = self.cols
            for chunk in row:
                var ascii = Self.encode(chunk).as_bytes()
                var count = min(remaining, U8WIDTH)
                writer.write_string(StringSpan(unsafe_from_utf8=Span(ascii)[:count]))
                remaining -= count

    def __init__(out self, bytes: StaticBstr):
        var data = List[Self.rowtype]()
        var col_len = 0
        for line in lines(bytes):
            col_len = len(line)
            var row = List[Self.vec]()
            var ptr = line.unsafe_ptr()
            # Build the rows of vec, any overhang should be 0's

            def append_chunk[width: Int](i: Int, evl: Int) {imm ptr, mut row}:
                var raw: Self.vec
                if evl == width:
                    raw = ptr.unsafe_load[width=Self.vec.length](i)
                else:
                    var mask = iota[.int32, Self.vec.length]().lt(Int32(evl))
                    # Pad with '#' so inactive lanes decode to BLOCKED.
                    raw = masked_load[Self.vec.length](
                        ptr.unsafe_offset(i), mask, Self.vec(UInt8(ord("#")))
                    )
                row.append(Self.decode(raw))

            vectorize[U8WIDTH](len(line), append_chunk)
            data.append(row^)


        self.rows = len(data)
        self.data = data^
        self.cols = col_len



def part_a():
    var grid = Grid(DATA)
    while grid.prune_connections():
        pass
    print(t"Answer: {grid.print_cost()}")

def part_b():
    # Find the path that connects all the components on the grid, then price it
    var grid = Grid(DATA)
    while grid.prune_connections():
        pass
    print("Maybe later")

def main():
    part_a()
