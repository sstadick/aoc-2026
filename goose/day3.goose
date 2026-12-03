import bstr from "github.com/sstadick/goose-bstr@main";
import simd_bytes from "github.com/sstadick/goose-simd@v0.2.0";

import vec;
import dictionary;

namespace b = bstr;

//let DATA: const u8[:] = embed_file("../example.txt");
let DATA: const u8[:] = embed_file("../inputs/day3_input.txt");

const GROUND: u8 = '.';
const TREE:   u8 = '#';

type Point = vec2<u8>;

struct Grid {
    rows: const u8[:][varint],
}

fn make_grid() -> Grid {
    var rows: const u8[:][>..] = [];
    b::lines(DATA) { line =>
        rows.push(line)
    }
    Grid { rows }
}

inline fn get(grid: Grid&, point: Point&) -> u8 {
    grid.rows[point.y][point.x]
}

fn walk_rows<F: fn(const u8[:], i64)>(grid: Grid&) {
    for row, idx in grid.rows {
        F(row, idx)
    }
}

// Walk all the trees that are to the right and down (visually) from the passed in point
fn walk_zone<F: fn(Point)>(grid: Grid&, tree: Point&) {
    for row, y_idx in grid.rows[tree.y + 1..] {
        for cell, x_idx in row[tree.x..] {
            if cell == TREE {
                F(Point { x_idx as u8 + tree.x, y_idx as u8 + tree.y + 1 })
            }
        }
    }
}

inline fn check_square(grid: Grid&, start: Point&, stop: Point&) -> bool {
    let length = stop.x - start.x;
    let start_mirror = Point { start.x, start.y + length };
    let stop_mirror = Point { stop.x, stop.y + length };
    if start_mirror.y >= grid.rows.len {
        return false;
    }

    grid.get(start_mirror) == TREE && grid.get(stop_mirror) == TREE
}

// Find all the squares
fn part_a() {
    // Walk each row and find horizontal lines
    // Look for a mirroed line length below it
    var squares_seen = 0;
    let grid = make_grid();
    var anchor = Point { 0, 0 };

    grid.walk_rows() { row, y_idx =>
        for cell, x_idx in row[0..row.len - 1] { // skip last colum
            if cell == GROUND { continue }

            // Anchor on this point, for each line ending, go check the mirror
            let anchor = Point { x_idx as u8, y_idx as u8 };
            for next_cell, next_x_idx in row[x_idx + 1..] { // Always safe since we only go up to the second to last row
                if next_cell == GROUND { continue }

                let endpoint = Point { (x_idx + next_x_idx + 1) as u8, y_idx as u8 };
                squares_seen += if grid.check_square(anchor, endpoint) { 1 } else { 0 };
            }
        }
    }
    print("Seen squares: ", squares_seen);
}

fn part_b() {
    var squares = 0;
    let grid = make_grid();
    grid.walk_rows() { row, y_idx =>
        for cell, x_idx in row {
            guard cell == TREE else { continue }

            // Look at all points visually right and down from this tree
            let start = Point { x_idx as u8, y_idx as u8 };
            grid.walk_zone(start) { end =>

                // Project where the other ends of the square would be
                // Rotate the dy/dx from the known line 90 degrees
                let dy = end.y - start.y;
                let dx = end.x - start.x;
                let bottom_start = Point { start.x - dy, start.y + dx };
                let bottom_end = Point { end.x - dy, end.y + dx };

                let in_bounds = bottom_start.x < grid.rows[0].len && bottom_start.y < grid.rows.len && bottom_end.x < grid.rows[0].len && bottom_end.y < grid.rows.len;

                squares += if in_bounds && grid.get(bottom_start) == TREE && grid.get(bottom_end) == TREE { 1 } else { 0 };
            }
        }
    };
    print("Squares: ", squares)
}

fn main() {
    part_b();
}
