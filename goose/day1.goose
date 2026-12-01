// let DATA: const u8[:] = embed_file("../example.txt");
let DATA: const u8[:] = embed_file("../inputs/day1_input.txt");

inline fn parse_u16(bytes: const u8[:]) -> u16 {
    var ret: u16 = 0;
    for b in bytes {
        ret = (ret * 10) + (b - '0');
    }
    ret
}

inline fn parse_data() -> u16[1000] {
    let values: u16[1000] = [0; 1000];
    var i = 0;
    while i < DATA.len {
        let number = parse_u16(DATA[i..i + 3]);
        values[number] += 1;
        i += 4;
    }
    values
}

struct Best {
    index: i64,
    count: u16 = 0,
}

// Find the top 3 most common numbers
fn part_a() {
    let values = parse_data();
    var one = Best { 0 };
    var two = Best { 0 };
    var three = Best { 0 };
    for count, index in values {
        if count == 0 {
            continue
        }
        if count > one.count {
            three = two;
            two = one;
            one = Best { index, count };
        } else if count > two.count {
            three = two;
            two = Best { index, count };
        } else if count > three.count {
            three = Best { index, count };
        }
    }
    // print(one, " ", two, " ", three);
    print("Answer: ", one.index as u32 * two.index * three.index);
}

// Find the bottom 3 least common numbers
fn part_b() {
    let values = parse_data();
    var one = Best { 1000 };
    var two = Best { 1000 };
    var three = Best { 1000 };
    for count, index in values {
        if count == 0 {
            continue
        }
        if count < one.count || one.count == 0 {
            three = two;
            two = one;
            one = Best { index, count };
        } else if count < two.count || two.count == 0 {
            three = two;
            two = Best { index, count}
        } else if count < three.count || three.count == 0 {
            three = Best { index, count };
        }
    }
    print("Answer: ", one.index * two.index * three.index);
}

fn main() {
    part_a()
}
