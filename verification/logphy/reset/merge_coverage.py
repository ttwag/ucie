"""Merge RESET Verilator coverage and list missing functional bins."""

import argparse
from pathlib import Path
import subprocess
import tempfile


SCENARIOS = (
    "no_trigger",
    "early_trigger",
    "no_power",
    "no_pll",
    "software_start",
    "adapter_start",
)


def read_database(path):
    records = {}
    with path.open(encoding="utf-8") as database:
        if database.readline().strip() != "# SystemC::Coverage-3":
            raise ValueError(f"{path}: unsupported Verilator coverage format")
        for line in database:
            if not line.startswith("C '"):
                continue
            key, count = line.strip().rsplit("' ", 1)
            records[key[3:]] = int(count)
    if not records:
        raise ValueError(f"{path}: coverage database is empty")
    return records


def reset_bins(records):
    bins = {}
    for key, count in records.items():
        fields = dict(field.split("\x02", 1) for field in key.split("\x01") if field)
        group = fields.get("page", "").rsplit("/", 1)[-1].removeprefix("__vlAnonCG_")
        if fields.get("t") != "covergroup" or group not in ("reset_cg", "reset_random_cg"):
            continue
        name = fields["h"].split(f"{group}.", 1)[-1]
        bins[name] = count
    return bins


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tool", default="verilator_coverage")
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--require-all", action="store_true")
    parser.add_argument("inputs", type=Path, nargs="*")
    args = parser.parse_args()

    paths = args.inputs or sorted(args.out.glob("runs/*/coverage.dat"))
    paths = list(dict.fromkeys(path.resolve() for path in paths))
    if not paths:
        parser.error("no passing-run coverage databases found")

    output_dir = args.out / "coverage"
    output_dir.mkdir(parents=True, exist_ok=True)
    merged = output_dir / "merged.dat"
    report_file = output_dir / "report.txt"
    if {merged.resolve(), report_file.resolve()}.intersection(paths):
        parser.error("input databases must be per-run files")

    try:
        schema = read_database(paths[0]).keys()
        for path in paths[1:]:
            if read_database(path).keys() != schema:
                raise ValueError(f"{path}: coverage points differ from {paths[0]}; use matching builds")

        with tempfile.TemporaryDirectory(dir=output_dir) as temp:
            staged_db = Path(temp) / merged.name
            subprocess.run([args.tool, "--write", staged_db, *paths], check=True)
            bins = reset_bins(read_database(staged_db))
            expected = [f"scenario_pass.{scenario}" for scenario in SCENARIOS]
            if any(name not in bins for name in expected):
                raise ValueError("merged database is missing the RESET scenario coverage points")

            hits = sum(bins[name] > 0 for name in expected)
            report = [
                f"Merged {len(paths)} database(s) into {merged}",
                f"Passing RESET scenarios hit: {hits}/{len(expected)}",
                *(f"  {name}: {bins[name]}" for name in expected),
                "",
                "Other RESET functional bins (0 means uncovered):",
                *(f"  {name}: {count}" for name, count in sorted(bins.items()) if name not in expected),
            ]
            staged_report = Path(temp) / report_file.name
            staged_report.write_text("\n".join(report) + "\n", encoding="utf-8")
            staged_db.replace(merged)
            staged_report.replace(report_file)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"{error}\n")

    print("\n".join(report))
    return int(args.require_all and hits != len(expected))


if __name__ == "__main__":
    raise SystemExit(main())
