from extramojo.utils import include_bytes_requires_cache_clear_on_edit
from bstr import lines_by_byte

# comptime DATA = include_bytes_requires_cache_clear_on_edit["./example.txt"]()
comptime DATA = include_bytes_requires_cache_clear_on_edit["./inputs/day3_input.txt"]()
comptime TREE = UInt8(ord('#'))


def make_grid() -> List[Span[UInt8, ImmStaticOrigin]]:
    var rows = List[Span[UInt8, ImmStaticOrigin]]()
    for line in lines_by_byte(DATA):
        rows.append(line)
    return rows^

def part_a():
    var rows = make_grid()
    var squares = 0
    for y, row in enumerate(rows):
        for x, cell in enumerate(row):
            if cell != TREE:
                continue

            # Look for a matching horizontal side below this one
            for end_x in range(x + 1, len(row)):
                var bottom_y = y + (end_x - x)
                if bottom_y >= len(rows):
                    break
                if row[end_x] != TREE:
                    continue
                if rows[bottom_y][x] == TREE and rows[bottom_y][end_x] == TREE:
                    squares += 1

    print("Seen squares:", squares)

def part_b():
    var rows = make_grid()
    var squares = 0
    for y, row in enumerate(rows):
        for x, cell in enumerate(row):
            if cell != TREE:
                continue

            # Walk down and right so we only count each square once
            for end_y in range(y + 1, len(rows)):
                var dy = end_y - y
                if x < dy:
                    break
                for end_x in range(x, len(row)):
                    var dx = end_x - x
                    if end_y + dx >= len(rows):
                        break
                    if rows[end_y][end_x] != TREE:
                        continue

                    # Rotate (dx, dy) to (-dy, dx) to find the other two trees
                    if rows[y + dx][x - dy] == TREE and rows[end_y + dx][end_x - dy] == TREE:
                        squares += 1

    print("Squares:", squares)

def main():
    part_b()
