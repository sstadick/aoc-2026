#import "Basic";
#import "File";
#import "String";

DATA :: #run slurp_file(tprint("%../example.txt", #filepath));
WILDCARD :: #char "?";

slurp_file :: (file: string) -> string {
    contents, ok := read_entire_file(file);
    assert(ok, "Could not read %", file);
    return contents;
}

fits_period :: (instrs: string, period: int) -> bool {
    reqs: [96] u8;
    for slice(instrs, 0, period) {
        reqs[it_index] = it;
    }
    for slice(instrs, period, instrs.count - period) {
        pidx := it_index % period;
        if reqs[pidx] == WILDCARD {
            reqs[pidx] = it;
        } else if it != WILDCARD && reqs[pidx] != it {
            return false;
        }
    }
    return true;
}

find_min :: (instrs: string) -> s64 {
    for window_len: 1..instrs.count - 1 {
        if fits_period(instrs, window_len) return window_len;
    }
    return instrs.count;
}

main :: () {
    sum := 0;
    start := 0;
    for 0..DATA.count - 1 {
        if DATA[it] == #char "\n" {
            sum += find_min(slice(DATA, start, it - start));
            start = it + 1;
        }
    }
    print("Answer: %\n", sum);
}
