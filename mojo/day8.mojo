
def extend(mut password: List[UInt8], n: Int):
    """Extend password.

    Extend by appending n-letters to the end of password where the n-letters
    are go from n-1:n-1+n.
    """
    var ext_start = n
    var ext_end = n + n + 1
    
    for i in range(ext_end-1, ext_start-1, -1):
        password.append(password[i])


def part_a():
    comptime seed = "abcde".as_bytes()
    var start = 60 - 1
    var length = 8

    # comptime seed = "REDACTED".as_bytes()
    # var start = 1457
    # var length = 16

    var n = 0
    var password = List(seed)

    while len(password) < start + length:
        extend(password, n)
        n += 1
    print(t"{String(unsafe_from_utf8=password[start:start+length])}")

def part_b():
    # comptime seed = "abcde".as_bytes()
    # var start = 60 - 1 + 100000000000000 
    # var length = 8

    comptime seed = "REDACTED".as_bytes()
    var start = 1457 - 1 + 100000000000000
    var length = 16


    # Figure out which n is used to reach the needed pwd length
    var pwlen = len(seed)
    var n = 0
    while pwlen < start + length:
        pwlen += n + 1
        n += 1

    var needed_n = n - 1
    var needed_len = needed_n * 2

    # Extend the string out to cover the needed n only
    var password = List(seed)
    n = 0
    while len(password) <= needed_len:
        extend(password, n)
        n += 1

    # Build the slice by indexing into the n that would be appended to the very end
    var n_slice = password[needed_n:needed_n*2+1]
    var rev_n_slice = List(reversed(n_slice))
    var slice_start = start - (pwlen - (needed_n + 1))
    var slice_end = slice_start+length

    var pwd: List[UInt8] = []
    while slice_start < 0:
        pwd.append(password[needed_n+slice_start])
        slice_start += 1
    pwd.extend(rev_n_slice[slice_start:slice_end])


    print(t"Derived PW = {String(unsafe_from_utf8=pwd)}")

    



def main():
    part_b()

