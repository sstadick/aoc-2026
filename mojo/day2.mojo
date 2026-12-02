from extramojo.utils import include_bytes_requires_cache_clear_on_edit

#comptime RAW_DATA = include_bytes_requires_cache_clear_on_edit["./example.txt"]()
comptime RAW_DATA = include_bytes_requires_cache_clear_on_edit["./inputs/day2_input_huge.txt"]()
comptime DATA = RAW_DATA[0:len(RAW_DATA)-1] if RAW_DATA[len(RAW_DATA) - 1] == UInt8(ord('\n')) else RAW_DATA


comptime DATA_MAX = 5

comptime DIST_TO_TABLE: Array[Array[Int, 6], 6] = [
    [6, 1, 2, 3, 4, 5], # 0
    [5, 6, 1, 2, 3, 4], # 1
    [4, 5, 6, 1, 2, 3], # 2
    [3, 4, 5, 6, 1, 2], # 3
    [2, 3, 4, 5, 6, 1], # 4
    [1, 2, 3, 4, 5, 6], # 5
]

comptime LONGEST_DIST_LOOKUP: Array[Array[Int, 6], 6] = [
    [0, 5, 4, 3, 2, 1], # 0
    [1, 0, 5, 4, 3, 2], # 1
    [2, 1, 2, 5, 4, 3], # 2
    [3, 2, 1, 2, 5, 4], # 3
    [4, 3, 2, 1, 2, 5], # 4
    [5, 4, 3, 2, 1, 2], # 5
]

comptime BYTE_LOOKUP: Array[Int, 24] = [
#   b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q, r, s, t, u, v, w, x, y
    4, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 5, 0, 0, 2
]

@inline(.always)
def byte_to_color(byte: UInt8, table: Span[Int, _]) -> Int:
    # llvm doesn't convert this if-else to a lookup table like I'd expect
    return table[Int(byte) - ord('b')]
    # if byte == UInt8(ord('r')):
    #     return 0
    # elif byte == UInt8(ord('o')):
    #     return 1
    # elif byte == UInt8(ord('y')):
    #     return 2
    # elif byte == UInt8(ord('g')):
    #     return 3
    # elif byte == UInt8(ord('b')):
    #     return 4
    # elif byte == UInt8(ord('v')):
    #     return 5
    # else:
    #     return 0

def run_program(program: Span[UInt8, _]) -> Int:
    var dist_to_table = materialize[DIST_TO_TABLE]()
    var byte_lookup = materialize[BYTE_LOOKUP]()
    var dist = 0
    var current_color = 0
    for byte in program:
        var color = byte_to_color(byte, byte_lookup)
        dist += dist_to_table[current_color][color]
        current_color = color
    return dist

def run_compressed(program: Span[UInt8, _]) -> Int:
    var longest_dist_lookup = materialize[LONGEST_DIST_LOOKUP]()
    var dist_to_table = materialize[DIST_TO_TABLE]()
    var byte_lookup = materialize[BYTE_LOOKUP]()
    var count = Array[UInt16, DATA_MAX + 1](fill=0)

    for instr in program:
        count[byte_to_color(instr, byte_lookup)] += 1

    var used = Array[Bool, DATA_MAX + 1](fill=False)
    var dist = 0
    var current_color = 0
    for _ in range(DATA_MAX):
        for max_dist in longest_dist_lookup[current_color]:
            if count[max_dist] > 0 and not used[max_dist]:
                dist += dist_to_table[current_color][max_dist]
                dist += dist_to_table[max_dist][max_dist] * Int(count[max_dist] - 1)
                current_color = max_dist
                used[max_dist] = True
                break
    return dist

def part_a():
    var dist = run_program(DATA)
    print("Distance:", dist)

def part_b():
    var dist = run_compressed(DATA)
    print("Distance:", dist)

def main():
    part_b() 
