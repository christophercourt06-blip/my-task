import json
import re
import sys


PYTEST_LINE = re.compile(
    r"^(\S+::\S+)\s+(PASSED|FAILED|ERROR|SKIPPED|XFAIL|XPASS)\b"
)

STATUS_MAP = {
    "PASSED": "passed",
    "XPASS": "passed",
    "FAILED": "failed",
    "ERROR": "failed",
    "XFAIL": "failed",
    "SKIPPED": "skipped",
}


def main():
    results = []
    seen = set()
    for raw_line in sys.stdin:
        line = raw_line.rstrip("\n")
        match = PYTEST_LINE.match(line)
        if not match:
            continue
        name = match.group(1)
        status_token = match.group(2)
        if name in seen:
            continue
        seen.add(name)
        results.append({"name": name, "status": STATUS_MAP[status_token]})
    sys.stdout.write(json.dumps(results))


if __name__ == "__main__":
    main()
