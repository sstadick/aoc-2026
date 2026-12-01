import bstr from "github.com/sstadick/goose-bstr@v0.4.0";
import simd_bytes from "github.com/sstadick/goose-simd@v0.2.0";

namespace b = bstr;

// let DATA: const u8[:] = embed_file("../example.txt");
let DATA: const u8[:] = embed_file("../inputs/day1_input.txt");

inline fn parse_u16(bytes: const u8[:]) -> u16 {
    var ret: u16 = 0;
    for b in bytes {
        ret = (ret * 10) + (b - '0');
    }
    ret
}

// Find the top 3 most common numbers
fn part_a() {
    let values: u16[1000] = [0; 1000];
    b::lines_by_byte(DATA) { line =>
        let number = parse_u16(line);
        values[number] += 1;
    }
    var one:   u16 = 0;
    var two:   u16 = 0;
    var three: u16 = 0;
    for count, index in values {
        if count == 0 {
            continue
        }
        if count > values[one] {
            three = two;
            two = one;
            one = index as u16;
        } else if count > values[two] {
            three = two;
            two = index as u16;
        } else if count > values[three] {
            three = index as u16;
        }
    }
    print(one, " ", two, " ", three);
    print("Answer: ", one as u32 * two * three);
}

// Find the bottom 3 least common numbers
fn part_b() {
    let values: u16[1001] = [0; 1001];
    b::lines_by_byte(DATA) { line =>
        let number = parse_u16(line);
        values[number] += 1;
    }
    var one:   u16 = 1000;
    var two:   u16 = 1000;
    var three: u16 = 1000;
    for count, index in values {
        if count == 0 {
            continue
        }
        if count < values[one] || values[one] == 0 {
            three = two;
            two = one;
            one = index as u16;
        } else if count < values[two] || values[two] == 0 {
            three = two;
            two = index as u16;
        } else if count < values[three] || values[three] == 0 {
            three = index as u16;
        }
    }
    print(one, " ", two, " ", three);
    print("Answer: ", one as u32 * two * three);
}

fn main() {
    part_b()
}
