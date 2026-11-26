import argparse
import os

from contextlib import closing
from http.client import HTTPException, HTTPSConnection
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(
        description="Download an Advent of Code puzzle input."
    )
    day_arg = parser.add_mutually_exclusive_group(required=True)
    day_arg.add_argument("day", nargs="?", type=int, help="puzzle day")
    day_arg.add_argument("-d", "--day", dest="named_day", type=int, metavar="DAY")
    parser.add_argument(
        "--dest", type=Path, default=Path("inputs"), help="output directory"
    )
    parser.add_argument(
        "--year", type=int, default=2026, help="puzzle year (default: %(default)s)"
    )
    args = parser.parse_args()
    day = args.day if args.day is not None else args.named_day

    token = os.environ.get("AOC_TOKEN")
    if not token:
        parser.exit(1, "Set AOC_TOKEN to your Advent of Code session cookie.\n")

    try:
        with closing(HTTPSConnection("adventofcode.com", timeout=30)) as conn:
            conn.request(
                "GET",
                f"/{args.year}/day/{day}/input",
                headers={"Cookie": f"session={token}"},
            )
            with conn.getresponse() as response:
                if response.status != 200:
                    parser.exit(
                        1,
                        f"Could not download day {day}: HTTP {response.status} {response.reason}\n",
                    )
                data = response.read()
        args.dest.mkdir(parents=True, exist_ok=True)
        path = args.dest / f"day{day}_input.txt"
        path.write_bytes(data)
    except (HTTPException, OSError) as error:
        parser.exit(1, f"Could not get day {day}: {error}\n")
    print(f"Wrote day {day} input to {path}")


if __name__ == "__main__":
    main()
