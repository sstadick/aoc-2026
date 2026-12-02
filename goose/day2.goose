import std;

//let RAW_DATA: const u8[:] = embed_file("../example.txt");
let RAW_DATA: const u8[:] = embed_file("../inputs/day2_input_huge.txt");

// Strip any accidental newlines
const DATA = if RAW_DATA[RAW_DATA.len - 1] == '\n' {
    RAW_DATA[0..RAW_DATA.len - 1]
} else {
    RAW_DATA
};
const DATA_LEN = DATA.len;
const DATA_MAX = 5; // The largest possible data value

// For each instruction, which other instruction is the furthest distance away
const longest_dist_lookup = [
    [0, 5, 4, 3, 2, 1], // 0
    [1, 0, 5, 4, 3, 2], // 1
    [2, 1, 2, 5, 4, 3], // 2
    [3, 2, 1, 2, 5, 4], // 3
    [4, 3, 2, 1, 2, 5], // 4
    [5, 4, 3, 2, 1, 2], // 5
];

const dist_to_table = [
    [6, 1, 2, 3, 4, 5], // 0
    [5, 6, 1, 2, 3, 4], // 1
    [4, 5, 6, 1, 2, 3], // 2
    [3, 4, 5, 6, 1, 2], // 3
    [2, 3, 4, 5, 6, 1], // 4
    [1, 2, 3, 4, 5, 6], // 5
];

//                                    b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q, r, s, t, u, v, w, x, y
const byte_to_color = [4, 0, 0, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 5, 0, 0, 2];

inline fn color_to_num(byte: u8) -> i64 {
    // Tried a match here, but clang doesn't compile it to a lookup table and uses a jump table
    byte_to_color[byte - 'b']
}

// Convert instructions back to colors for printing
fn recode(instrs: u8[:]) -> u8[>..] {
    let output: u8[>..] = [];
    for instr in instrs {
        output.push(match instr {
            0 => 'r',
            1 => 'o',
            2 => 'y',
            3 => 'g',
            4 => 'b',
            5 => 'v',
            _ => 'N',
        });
    }
    output
}

// Walk throug the instructions to determine the distance traveled.
fn run_program(program: const u8[:]) -> i64 {
    var dist = 0;
    var current_color = 0;
    for b in program {
        let color = color_to_num(b);
        dist += dist_to_table[current_color][color];
        current_color = color;
    }
    dist
}

// Walk throug the instructions to determine the distance traveled, assumes the instructions have already been decoded to numeric values.
fn run_program_decoded(program: const u8[:]) -> i64 {
    var dist = 0;
    var current_color = 0;
    for color in program {
        dist += dist_to_table[current_color][color];
        current_color = color;
    }
    dist
}

// A variant of count sort re-order the instructions for max distance travel
//
// TODO - I bet that the second loop can calculate the compressed distance...
fn count_sort(program: const u8[:]) -> u8[>..] {
    let output: u8[>..]           = [];
    let count:  u16[DATA_MAX + 1] = [0; DATA_MAX + 1];

    for instr in program {
        count[color_to_num(instr)] += 1;
    }

    let used = [false; DATA_MAX + 1];
    var start = 0;
    for _ in DATA_MAX {
        for max_dist in longest_dist_lookup[start] {
            if count[max_dist] > 0 && !used[max_dist] {
                output.push_n(max_dist as u8, count[max_dist]);

                used[max_dist] = true;
                start = max_dist;
                break;
            }
        }
    }

    output
}

// Since we are doing runs of the same instruction over and over, that should just be a multiplication.
fn run_compressed(program: const u8[:]) -> i64 {
    let count: u16[DATA_MAX + 1] = [0; DATA_MAX + 1];

    for instr in program {
        count[color_to_num(instr)] += 1;
    }

    let used = [false; DATA_MAX + 1];
    var dist = 0;
    var current_color = 0;
    for _ in DATA_MAX {
        for max_dist in longest_dist_lookup[current_color] {
            if count[max_dist] > 0 && !used[max_dist] {
                dist += dist_to_table[current_color][max_dist]; // Transition from previous instr to this instr
                dist += dist_to_table[max_dist][max_dist] * (count[max_dist] - 1); // All the self-to-self transitions
                current_color = max_dist;

                used[max_dist] = true;
                break;
            }
        }
    }

    dist
}

// Figure out the distance traveld based on the input instructions.
fn part_a() {
    let dist = run_program(DATA);
    print("Distance: ", dist);
}

// Rearrange the program so the robot travels max dist.
fn part_b() {
    // let sorted = count_sort(DATA);
    // let dist = run_program_decoded(sorted);
    let dist = run_compressed(DATA);
    print("Distance: ", dist);
}

fn main() {
    part_b();
}
