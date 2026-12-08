# Sync FIFO V1.0

## PPA and Verification Report

**Project:** `01_Sync_FIFO`\
**Document ID:** SYNC-FIFO-PPA-VER-1.0\
**Report date:** 2026-12-08\
**RTL candidate:** `rtl/sync_fifo_write_oh.v`

> Results in this report are transcribed from the project run outputs
> and terminal evidence supplied during the development conversation.
> They were not re-run independently in this document-generation
> environment. Preserve the original RTL, SDC, scripts, and raw reports
> alongside this summary before public release.

## 1. Executive summary

The Write One-hot RTL candidate passed the recorded directed regression,
parameter boundary tests, 10,000-cycle randomized scoreboard test, and
Verilator lint command. The synthesis comparison reported the lowest
area for Write One-hot among the three evaluated variants. The OpenSTA
report also showed the best setup slack for Write One-hot, while its
hold slack was only 0.0017 ns and therefore has very little margin.

**Recommended V1.0 candidate:** `sync_fifo_write_oh.v`, based on the
measured area and setup results under the recorded flow. This is a
flow-specific engineering comparison, not a claim of physical-design
signoff.

## 2. Tool and analysis context

  -----------------------------------------------------------------------
  Item                                Recorded environment
  ----------------------------------- -----------------------------------
  RTL language                        Verilog / SystemVerilog testbench

  Simulation                          Icarus Verilog (`iverilog`, `vvp`);
                                      exact version not recorded

  Lint                                Verilator 5.020

  Synthesis                           Yosys 0.33

  Timing analysis                     OpenSTA 3.2.0

  Standard-cell library               Nangate45 typical Liberty
                                      (`nangate45_typ.lib`)

  Timing constraints                  `constraints/sync_fifo.sdc`

  Clock period shown in STA path      10.00 ns

  Input external delay shown          1.00 ns

  Clock uncertainty shown             0.10 ns

  Clock network model shown           Ideal clock network
  -----------------------------------------------------------------------

The exact synthesis scripts, full SDC contents, and complete raw reports
should be retained in the repository. This report records the values
visible in the captured outputs.

## 3. Functional verification

### 3.1 Directed regression matrix

  ------------------------------------------------------------------------
  Test              Scenario          Main checks        Result
  ----------------- ----------------- ------------------ -----------------
  Basic             Reset, single     Reset flags, data  PASS
                    write/read, empty path, output
                    check             update

  Burst             Burst write and   FIFO ordering      PASS
                    burst read        (`A1`--`D4`)

  TC01              Fill to full      `count` reaches    PASS
                    boundary          16; `full`
                                      asserts; write
                                      pointer wraps

  TC02              Overflow          Additional writes  PASS
                    protection        rejected; original
                                      `0x40`--`0x4F`
                                      data read back

  TC04              Underflow         Empty read         PASS
                    protection        rejected;
                                      state/output hold
                                      behavior

  TC05              Middle occupancy  Both transactions  PASS
                    simultaneous      accepted; `count`
                    read/write        unchanged; data
                                      order preserved

  TC06A             Empty +           Write accepted;    PASS
                    simultaneous      read rejected
                    request

  TC06B             Full +            Read accepted;     PASS
                    simultaneous      write rejected
                    request

  TC07              Partial           Occupancy and      PASS
                    read/write        pointer updates
                    sequence

  TC08              Pointer           Wrap-around,       PASS
                    wrap-around       simultaneous
                                      wrap-around,
                                      ordered readback

  TC09              `DEPTH=1`         Write, full        PASS
                                      rejection, read

  TC10              `DEPTH=10`        Non-power-of-two   PASS
                                      wrap-around and
                                      simultaneous
                                      operation
  ------------------------------------------------------------------------

The final full regression command used `iverilog -g2012 -Wall` followed
by `vvp` for: - `tb_sync_fifo` - `tb_sync_fifo_depth1` -
`tb_sync_fifo_depth10` - `tb_sync_fifo_random`

The terminal output ended with `FINAL REGRESSION PASS`.

### 3.2 Randomized scoreboard test

The final randomized test ran 10,000 cycles using a reference FIFO
model. The scoreboard calculated expected read/write acceptance from the
pre-edge model occupancy, updated its model memory and pointers, waited
for the DUT nonblocking assignments, then compared `dout`, `full`, and
`empty`. After random stimulus, it enabled reads to drain the remaining
FIFO contents and checked final consistency.

  Metric                                           Result
  ---------------------------------------------- --------
  Random stimulus cycles                           10,000
  Accepted writes                                   4,873
  Accepted reads                                    4,873
  Empty simultaneous-request events                    73
  Middle-occupancy simultaneous-request events      2,362
  Full simultaneous-request events                     91
  Final model occupancy                                 0
  Final `empty`                                         1
  Random test                                        PASS

The equality of accepted writes and reads is expected because the test
drains all remaining accepted data before final checks.

The three simultaneous-request counts are scenario hit counts, not
percentages and not a formal functional-coverage report. They show that
all three occupancy classes were exercised in this run.

### 3.3 Verification scope and exclusions

The evidence supports directed functional checks and a randomized
reference-model test for the tested configurations. It does not
establish: - Formal proof of all state transitions. - SVA assertion
coverage. - UVM-based verification. - Exhaustive testing of every
`DATA_WIDTH` and `DEPTH` combination. - Gate-level simulation or
post-layout verification.

## 4. Lint results

The recorded command used:

``` bash
verilator --lint-only \
    --Wall \
    -Wno-DECLFILENAME \
    --top-module sync_fifo \
    rtl/<variant>.v
```

The three RTL variants (`sync_fifo.v`, `sync_fifo_onehot.v`, and
`sync_fifo_write_oh.v`) each completed with exit status 0 and empty lint
logs under the recorded command. `DECLFILENAME` was explicitly disabled,
so the result should be described as a pass under these flags, not as an
unrestricted warning-free signoff.

Icarus simulation also printed the warning:

``` text
@* is sensitive to all N words in array 'mem'
```

for the combinational array-read process. The warning appeared for N=1,
10, and 16. It did not prevent simulation completion; it should remain
documented rather than silently removed from the evidence.

## 5. Synthesis area comparison

### 5.1 Reported results

  Variant           Yosys-reported chip area
  --------------- --------------------------
  Binary                            1257.648
  One-hot                           1163.750
  Write One-hot                     1157.366

The values are the `Chip area for module 'sync_fifo'` values reported by
the captured Yosys logs, using the Nangate45 typical library. They are
reported here in the library/tool area units; no independent unit
conversion is applied.

### 5.2 Relative area change

  Comparison                    Area reduction
  --------------------------- ----------------
  One-hot vs. Binary                    7.466%
  Write One-hot vs. Binary              7.974%
  Write One-hot vs. One-hot             0.549%

Write One-hot is the smallest of the three mapped results in this run.
Its improvement over the One-hot variant is modest (about 0.55%), so it
should not be presented as a dramatic optimization.

### 5.3 Interpretation

The result suggests that the explicit write-select decode was beneficial
for this particular RTL, library, and synthesis flow. It does not
establish that write-one-hot decoding is universally smaller or faster.
The comparison is meaningful only when the RTL variants are synthesized
with the same library, constraints, tool version, and script settings.

The observed Write One-hot mapped netlist contains standard-cell
flip-flops for memory bits (for example, `DFF_X1` instances connected to
`mem` bits). No SRAM compiler macro mapping is evidenced. Therefore,
these area numbers represent the recorded standard-cell implementation,
not a compiled SRAM-based FIFO.

## 6. Static timing analysis

### 6.1 Reported setup and hold slack

  Variant           Setup slack (ns)   Hold slack (ns) Recorded status
  --------------- ------------------ ----------------- --------------------------
  Binary                      8.4196           -0.0058 Setup MET; hold VIOLATED
  One-hot                     8.3465           +0.0017 Setup MET; hold MET
  Write One-hot               8.4869           +0.0017 Setup MET; hold MET

### 6.2 Interpretation

-   Write One-hot has the best setup slack in this comparison: 8.4869
    ns.
-   Its setup slack is 0.0673 ns greater than Binary and 0.1404 ns
    greater than One-hot.
-   Binary has a small reported hold violation of 5.8 ps.
-   One-hot and Write One-hot report positive hold slack of only 1.7 ps.
    Although the tool marks these paths `MET`, the margin is extremely
    small and should not be described as robust hold closure.

The captured Write One-hot worst setup path starts at `wr_en` and ends
at a counter register (`count[4]`). The path includes control logic and
counter next-state logic. The STA path report uses a 10 ns clock, 1 ns
input external delay, 0.1 ns clock uncertainty, and an ideal clock
network.

### 6.3 Timing-analysis limitations

This was a synthesis-netlist STA exercise using a typical Liberty
library and the recorded SDC. The evidence does not include: - Placement
or clock-tree synthesis. - Routed interconnect or extracted
parasitics. - Physical hold fixing / buffer insertion. - Multi-corner,
multi-mode signoff. - Post-route timing. - A power analysis.

Therefore, report these values as **pre-layout / synthesis-netlist STA
slack**, not final chip frequency, post-route timing, or signoff timing.

## 7. PPA decision

Based on the captured flow:

1.  **Area:** Write One-hot is best at 1157.366, a 7.974% reduction from
    Binary.
2.  **Setup:** Write One-hot is best at 8.4869 ns setup slack.
3.  **Hold:** Write One-hot reports +0.0017 ns, which is technically MET
    in this report but has negligible margin.
4.  **Complexity:** Write One-hot adds explicit write-select decode
    logic; the gain over the One-hot variant is only about 0.55% area.

**V1.0 decision:** retain `sync_fifo_write_oh.v` as the release
candidate for the project snapshot, while explicitly recording the very
small hold margin and the absence of physical implementation/signoff. Do
not claim that it is universally optimal.

## 8. Known warnings and follow-up items

  -----------------------------------------------------------------------
  Item                    Current evidence        Treatment
  ----------------------- ----------------------- -----------------------
  Icarus `@*` array       Appears for the memory  Non-fatal in recorded
  sensitivity warning     array read process      runs; retain in report

  Yosys synthesis         Captured Write One-hot  Full warning-by-warning
  warnings                log reports 9 unique    classification is not
                          messages / 73 total     included in the
                                                  evidence; review raw
                                                  log before public
                                                  release

  Hold slack              +0.0017 ns for One-hot  Very small margin;
                          and Write One-hot       physical hold
                                                  analysis/fixing not
                                                  performed

  Memory implementation   DFF-based memory bits   No SRAM macro
                          observed in mapped      integration claimed
                          netlist

  Power                   No power report         Not measured
                          captured

  Physical implementation No place/route evidence Not completed
                          captured
  -----------------------------------------------------------------------

## 9. Reproducibility and release checklist

Before publishing V1.0: - \[ \] Freeze the exact three RTL variants and
identify `sync_fifo_write_oh.v` as the V1.0 candidate. - \[ \] Preserve
`tb_sync_fifo.v` and `tb_sync_fifo_random.sv`. - \[ \] Preserve
`constraints/sync_fifo.sdc`. - \[ \] Preserve synthesis and STA scripts
used to generate the reported values. - \[ \] Preserve raw Yosys,
OpenSTA, Verilator, and Icarus logs. - \[ \] Review all Yosys warnings
in the raw synthesis log. - \[ \] Confirm the Nangate45 Liberty
redistribution terms before uploading the library; do not publish the
library file unless its license permits it. - \[ \] Record exact Icarus
version and exact synthesis/STA command lines in the repository
README. - \[ \] Re-run the final regression from a clean checkout before
tagging V1.0.

## 10. Conclusion

The V1.0 candidate has a useful engineering evidence set: parameterized
RTL, directed tests, depth-1 and non-power-of-two parameter tests, a
10,000-cycle randomized scoreboard run with drain, lint passes under
recorded flags, synthesis-area comparison, and synthesis-netlist STA.

The most defensible conclusion is that the Write One-hot variant was the
best measured candidate in the current Nangate45/Yosys/OpenSTA
experiment. The project is ready for documentation and repository
packaging after raw artifacts and synthesis warnings are reviewed. It is
not yet a physical-design or signoff-quality PPA result.
