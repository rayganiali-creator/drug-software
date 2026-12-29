"""Import a UTF-8 cardiovascular handbook into the configured MedSmarter database."""
import argparse
from pathlib import Path

import handbook17
import server


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("handbook", type=Path)
    args = parser.parse_args()
    text = args.handbook.read_text(encoding="utf-8")
    with server.transaction() as db:
        count = handbook17.import_cardiovascular(db, text)
    print(f"Indexed {count} lines and preserved {len(text)} characters.")


if __name__ == "__main__":
    main()
