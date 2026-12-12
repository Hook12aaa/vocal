import sys

from scanners import scanner_for, tracked_files


def first_line_of(text: str) -> str:
    return text.split("\n", 1)[0]


def main(paths: list[str]) -> int:
    offences = []
    for path in paths:
        with open(path, encoding="utf-8") as handle:
            text = handle.read()
        offences.extend(f"{path}:{line}" for line in sorted(scanner_for(path, first_line_of(text))(path, text)))
    for offence in offences:
        print(offence)
    if offences:
        print(f"{len(offences)} comment lines found", file=sys.stderr)
        return 1
    print(f"no comments in {len(paths)} files")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:] or tracked_files()))
