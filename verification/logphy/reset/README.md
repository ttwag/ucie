# LogPHY RESET regression

This UVM bench checks whether the LogPHY stays in RESET or enters SBINIT at the expected cycle. The scoreboard samples the DUT against the 4 ms reset guard and an 8 ms per-trial deadline.

## Run the test

Run these commands from the `ucie` repository root. The bench uses Make, a C++ toolchain, Verilator with constrained-random and coverage support, Z3, and Accellera UVM. Set `UVM_SRC` if UVM is installed somewhere other than `$HOME/tools/uvm-core/src`.

```sh
# Run all six scenarios once
make -C verification/logphy/reset run SEED=42

# Run one scenario with an Adapter trigger near the guard
make -C verification/logphy/reset run MODE=EARLY_TRIGGER WINDOW=near TRIGGER=rdi SEED=303

# Run 1,000 randomized trials
make -C verification/logphy/reset run MODE=random CASES=1000 SEED=205
```

| Option | Meaning |
| --- | --- |
| `MODE` | `sweep` (default) runs all six scenarios once. `random` picks a scenario per trial and defaults to six trials. A scenario name runs that scenario and defaults to one trial. |
| `CASES` | Set a count from 1 to 1,000 in random or named mode. |
| `WINDOW` | Select `near`, `far`, or `any` (default) relative to the 4 ms guard. |
| `TRIGGER` | Select `sw` or `rdi` for `EARLY_TRIGGER`, `NO_POWER`, or `NO_PLL`. `any` (default) lets the scenario choose. |
| `SEED` | Reuse the same seed and options on the same build to replay a run. Default is 1. |

## Scenarios

| Scenario | Expected result |
| --- | --- |
| `NO_TRIGGER` | Stay in RESET through the 8 ms deadline with no trigger. |
| `EARLY_TRIGGER` | Stay in RESET until the guard opens, then enter SBINIT on the pending trigger. |
| `NO_POWER` | Stay in RESET through the deadline with power-good low. |
| `NO_PLL` | Stay in RESET through the deadline with PLL lock low. |
| `SOFTWARE_START` | Enter SBINIT after a software pulse following the guard. |
| `ADAPTER_START` | Enter SBINIT after an Adapter NOP-to-Active request following the guard. |

## Logs and coverage

Each run writes `run.log` under `out/standalone/runs/reset-<seed>.*`. Look for `[RESET_RESULT]` for each trial. Passing runs also write `coverage.dat`.

With Python 3 and `verilator_coverage` available, merge coverage from runs of the same build:

```sh
make -C verification/logphy/reset merge REQUIRE_ALL=1
```

The report is `out/standalone/coverage/report.txt`. `REQUIRE_ALL=1` requires a passing hit for each scenario.
