# Logical PHY UVM verification

The UVM bench verifies cold `RESET` on one generated `LogicalPhy`. Successful
trials stop at the first `SBINIT` state sample. Each trial asserts hardware
reset again, so a run can mix successful and blocked exits.

## Run

Run these commands from the `ucie` repository root.

```sh
make -C verification/logphy uvm-reset SEED=42
make -C verification/logphy uvm-reset-sweep SEED=42
make -C verification/logphy uvm-reset SCENARIO=REMOTE_START CASES=3 SEED=42
```

The default run randomizes the number of cases between four and eight. Set
`MIN_CASES` and `MAX_CASES` to change the range, or set `CASES` to run that
many cases. The sweep runs every scenario once with randomized timing. The
log prints the seed and the parameters for each trial. Repeat the same
command on the same simulator to replay the run. Results and coverage are
printed at the end, and the run target returns a failure for any UVM error
or fatal report. Each run writes a Verilator coverage database next to its
log, for example `reset-sweep-42.dat`.

The targets use the existing generated RTL and require Verilator with
timing and constrained-random support, its constraint solver (Z3 by default),
and Accellera UVM sources. Set `UVM_SRC` if the source directory differs
from `$HOME/tools/uvm-core/src`. Executables and logs default to
`verification/logphy/out/logphy_uvm`.

## Cases

| Scenario | Stimulus | Expected result |
| --- | --- | --- |
| `NO_TRIGGER` | Power and PLL are ready, with all trigger sources idle | Remain in RESET past the minimum wait |
| `EARLY_TRIGGER` | Pulse software start shortly after releasing hardware reset | Remain in RESET through the pre-guard observation window |
| `NO_POWER` | Request training with power-good low | Remain in RESET |
| `NO_PLL` | Request training with PLL lock low | Remain in RESET |
| `SOFTWARE_START` | Pulse software start after the minimum wait | Enter SBINIT |
| `ADAPTER_START` | Drive RDI NOP to Active after the minimum wait | Enter SBINIT |
| `REMOTE_START` | Send two matching raw sideband words after the minimum wait | Enter SBINIT |
| `REMOTE_INCOMPLETE` | Send one matching raw sideband word | Remain in RESET |

The constraint-random case item chooses the scenario and applicable trigger,
reset hold, trigger offset, peer-word spacing, and observation window. The
bench uses the RTL's real 4 ms reset guard at 800 MHz. In RESET, the remote
timing knobs control the arrival of the first pattern and the spacing
before the second word.

The scoreboard checks hardware reset assertion and release, PHY and RDI
status, mainband and sideband controls, speed selection, and the observed
exit. The sideband TX idle check applies while the Adapter drives NOP. An
RDI Active request can start RDI management traffic even when the PHY
training state stays in RESET.

`logphy_reset_coverage` extends `uvm_subscriber` and samples functional
coverage in `write()` from the RESET monitor's analysis port. The pin
covergroup tracks asserted/released RESET, RDI NOP/Active requests, and
the observed RESET-to-SBINIT transition. The case covergroup tracks
passing scenarios, successful trigger kinds, and the configured spacing
between remote patterns. A random run may hit only a subset of bins.

## Extend the environment

- The **control agent** owns hardware reset and local PHY configuration.
- The **RDI agent** models Adapter requests and acknowledges PHY clock and stall
  requests. The **remote agent** owns the electrical PHY status, mainband RX,
  and sideband RX.
- The **RESET monitor** publishes boundary snapshots to the scoreboard and
  coverage subscriber. The virtual sequence coordinates the agents through
  their sequencers and waits for the observed outcome.
- Use a UVM factory override before the environment builds to replace a
  component. For the next stage, add a stage-specific sequence and protocol
  checks, and extend the remote driver to handle that stage's messages.
  The standalone SBINIT bench under the workspace's `uvm_example/sbinit`
  is a reference for the wire exchange.

| Role | Source file |
| --- | --- |
| Test top | `logphy_uvm_top.sv` |
| Test | `logphy_uvm_test.svh` |
| Environment | `logphy_uvm_env.svh` |
| Agents | `logphy_uvm_agent.svh` |
| Sequences | `logphy_uvm_sequence.svh` |
| Sequence items | `logphy_uvm_sequence_item.svh` |
| Sequencers | `logphy_uvm_sequencer.svh` |
| Drivers | `logphy_uvm_driver.svh` |
| Monitor | `logphy_uvm_monitor.svh` |
| Scoreboard | `logphy_uvm_scoreboard.svh` |
| Coverage subscriber | `logphy_uvm_coverage.svh` |
| Shared types, reset configuration, and package includes | `logphy_uvm_pkg.sv` |
