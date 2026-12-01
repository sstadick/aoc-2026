from extramojo.utils import include_bytes_requires_cache_clear_on_edit
from bstr import lines_by_byte

# comptime DATA = include_bytes_requires_cache_clear_on_edit["./example.txt"]()
comptime DATA = include_bytes_requires_cache_clear_on_edit["./inputs/day1_input.txt"]()


def parse_uint16(bytes: Span[UInt8, _]) -> UInt16:
    var num: UInt16 = 0
    for b in bytes:
        num = (num * 10) + UInt16(b - UInt8(ord("0")))
    return num

def part_a():
    var numbers = Array[UInt16, 1000](fill=0)
    for line in lines_by_byte(DATA):
        var number = parse_uint16(line)
        numbers[number] += 1 # could go unchecked here?

    var one = UInt16(0)
    var two = UInt16(0)
    var three = UInt16(0)

    for index, value in enumerate(numbers):
        if value == 0:
            continue
        
        if value > numbers[one]:
            three = two
            two = one
            one = UInt16(index)
        elif value > numbers[two]:
            three = two 
            two = UInt16(index)
        elif value > numbers[three]:
            three = UInt16(index)

    print("Answer: ", UInt32(one) * UInt32(two) * UInt32(three))

def part_b():
    var numbers = Array[UInt16, 1001](fill=0)
    for line in lines_by_byte(DATA):
        var number = parse_uint16(line)
        numbers[number] += 1 # could go unchecked here?

    var one = UInt16(1000)
    var two = UInt16(1000)
    var three = UInt16(1000)

    for index, value in enumerate(numbers):
        if value == 0:
            continue
        
        if value <  numbers[one] or numbers[one] == 0:
            three = two
            two = one
            one = UInt16(index)
        elif value < numbers[two] or numbers[two] == 0:
            three = two 
            two = UInt16(index)
        elif value < numbers[three] or numbers[three] == 0:
            three = UInt16(index)

    print("Answer: ", UInt32(one) * UInt32(two) * UInt32(three))

def main():
    part_b()
