from extramojo.utils import include_bytes_requires_cache_clear_on_edit
from bstr import lines_by_byte

#comptime DATA = include_bytes_requires_cache_clear_on_edit["./example.txt"]()
comptime DATA = include_bytes_requires_cache_clear_on_edit["./inputs/day4_input.txt"]()

comptime WILDCARD = UInt8(ord('?'))

def s(bytes: Span[UInt8, _]) -> String:
    return String(unsafe_from_utf8=bytes)

@inline(.always)
def cmp(a: ImmSpan[UInt8, _], b: ImmSpan[UInt8, _]) -> Bool:
    assert len(a) == len(b)
    for i in range(len(a)):
        if a[i] == WILDCARD or b[i] == WILDCARD:
            continue
        if a[i] != b[i]:
            return False
    return True

@inline(.always)
def any_wildcards(instrs: ImmSpan[UInt8, _]) -> Bool:
    for instr in instrs:
        if instr == WILDCARD:
            return True
    else:
        return False

def find_shortest_substring(instrs: ImmSpan[UInt8, _]) -> type_of(instrs):
    for window_len in range(1, len(instrs)):
        if check_length(instrs, window_len):
            return instrs[0:window_len]
    return instrs 

def check_length(instrs: ImmSpan[UInt8, _], length: Int) -> Bool:
    # actually check when it's _all_ wildcards
    if any_wildcards(instrs[0:length]):
        # the first one MUST match all others, and any others must match eachother
        var first = instrs[0:length]
        for i in range(length, len(instrs) - length + 1, length):
            var window = instrs[i:i+length]
            if not cmp(window, first):
                return False
            for j in range(length*2, len(instrs) -length + 1, length):
                var next_window = instrs[j:j+length]
                if not cmp(window, next_window):
                    return False
        else:
            var suffix = instrs[len(instrs) - (len(instrs) % length):]
            var candidate_prefix = first[0:len(suffix)]
            if not cmp(first[0:len(suffix)], suffix):
                return False
            if any_wildcards(candidate_prefix):
                # suffix needs to match candidate (checked), AND every other windows prefix
                for i in range(length, len(instrs) - length + 1, length):
                    if not cmp(suffix, instrs[i:i + len(suffix)]):
                        return False
    else:
        # the first one MUST match all others
        var first = instrs[0:length]
        for i in range(length, len(instrs) - length+ 1, length):
            var window = instrs[i:i+length]
            if not cmp(window, first):
                return False
        else:
            var suffix = instrs[len(instrs) - (len(instrs) % length):]
            if not cmp(first[0:len(suffix)], suffix):
                return False

    return True


def part_a():
    var answer = 0
    for line in lines_by_byte(DATA):
        var min_string = find_shortest_substring(line)
        answer += len(min_string)
    print(t"Answer: {answer}")

def part_b():
    var data: List[UInt8] = []
    for line in lines_by_byte(DATA):
        data.extend(line)
    var min_string = find_shortest_substring(data)
    print(t"Answer: {len(min_string)}")

def main():
    part_b()
