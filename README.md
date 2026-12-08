# Parameterized Synchronous FIFO --- RTL Design & PPA Study

```{=html}
<p align="center">
```
`<strong>`{=html}A parameterized synchronous FIFO implemented in
Verilog, verified with directed and randomized testbenches, and
evaluated through synthesis and static timing
analysis.`</strong>`{=html}
```{=html}
</p>
```
## 1. Project Overview

This project develops and evaluates a parameterized, single-clock
synchronous FIFO.

The work covers the RTL implementation, functional verification,
implementation variants, and a pre-layout PPA study. Rather than
presenting only one FIFO implementation, the repository keeps multiple
RTL variants so that architectural and logic-optimization trade-offs can
be compared.

**Default configuration**

  Parameter                               Value
  ----------------------- ---------------------
  Data width                             8 bits
  FIFO depth                         16 entries
  Clock                     Single clock domain
  Default pointer range                   0--15
  Occupancy range                         0--16

The RTL is parameterized. The verification suite also exercises FIFO
depths of 1 and 10, in addition to the default depth of 16.

## 2. Features

-   Parameterized data width and FIFO depth.
-   Separate write and read pointers.
-   Occupancy tracking with `count`.
-   Combinational `full` and `empty` status outputs.
-   Write and read acceptance controlled by FIFO status.
-   Registered read output behavior: `dout` updates on an accepted read
    and retains its previous value when no read is accepted.
-   Pointer wrap-around.
-   Simultaneous read/write handling.
-   Directed tests and a 10,000-cycle randomized regression.
-   Verilator lint checks.
-   Nangate45-based synthesis-area comparison and OpenSTA timing
    analysis.

## 3. Interface

  Signal                   Direction   Description
  ------------------------ ----------- ----------------------
  `clk`                    Input       FIFO clock
  `rst`                    Input       Reset
  `wr_en`                  Input       Write request
  `rd_en`                  Input       Read request
  `din[DATA_WIDTH-1:0]`    Input       Write data
  `dout[DATA_WIDTH-1:0]`   Output      Registered read data
  `full`                   Output      FIFO full status
  `empty`                  Output      FIFO empty status

The default RTL module name is `sync_fifo`.

## 4. FIFO Operation

A write or read is accepted only when the corresponding request is
asserted and the FIFO is not full or empty, respectively:

``` verilog
wr_accept = wr_en && !full;
rd_accept = rd_en && !empty;
```

The occupancy update follows the accepted operations:

    Accepted write   Accepted read Occupancy update
  ---------------- --------------- ------------------
                 0               0 Hold
                 1               0 `count + 1`
                 0               1 `count - 1`
                 1               1 Hold

The acceptance decisions use the FIFO state before the active clock
edge. Consequently:

-   **Empty + simultaneous read/write request:** the read is rejected
    and the write is accepted.
-   **Full + simultaneous read/write request:** the write is rejected
    and the read is accepted.
-   **Neither operation accepted:** pointers, occupancy, and the read
    output retain their state.

The read pointer and write pointer wrap at the configured FIFO depth.
Reset clears the control state and read output; the memory array itself
does not need to be reset because the occupancy state determines which
entries are valid.

## 5. RTL Implementations

The repository contains several implementations for comparison:

  -----------------------------------------------------------------------
  RTL file                            Role
  ----------------------------------- -----------------------------------
  `rtl/sync_fifo.v`                   Binary implementation / baseline

  `rtl/sync_fifo_count_opt.v`         Additional count-logic optimization
                                      variant

  `rtl/sync_fifo_onehot.v`            One-hot implementation variant

  `rtl/sync_fifo_write_oh.v`          Write-side one-hot optimization
                                      variant
  -----------------------------------------------------------------------

The PPA comparison in this README reports the three implementations for
which the corresponding area and timing results were collected: binary,
one-hot, and write one-hot.

## 6. Verification

### 6.1 Directed regression

The directed testbench covers:

-   Reset behavior.
-   Single write and single read.
-   Burst writes and ordered reads.
-   FIFO full and overflow rejection.
-   FIFO empty and underflow rejection.
-   Simultaneous read/write.
-   Simultaneous requests while empty and while full.
-   Partial read/write sequences.
-   Pointer wrap-around.
-   Readback after wrap-around.
-   Parameterized depth tests at depth 1 and depth 10.

### 6.2 Randomized regression

The randomized testbench uses a reference FIFO model (scoreboard). It
checks the DUT's read data, `full`, and `empty` status against the model
after each active clock edge.

A recorded 10,000-cycle run completed successfully:

  Metric                                              Recorded result
  ------------------------------------------------- -----------------
  Random stimulus cycles                                       10,000
  Accepted writes                                               4,873
  Accepted reads                                                4,873
  Simultaneous requests while empty                                73
  Simultaneous requests at intermediate occupancy               2,362
  Simultaneous requests while full                                 91

The test drains the remaining FIFO contents before the final consistency
checks. The equal accepted-write and accepted-read totals are therefore
expected for this completed run.

### 6.3 Lint

The RTL variants were checked with Verilator lint-only runs. The
filename/module-name warning was explicitly disabled because the
comparison files use different filenames while retaining the common
top-module name `sync_fifo`.

Example command:

``` bash
verilator --lint-only --Wall -Wno-DECLFILENAME \
  --top-module sync_fifo rtl/sync_fifo_write_oh.v
```

### 6.4 Run the simulation

The following commands run the default directed test and the randomized
test using Icarus Verilog:

``` bash
mkdir -p build/regression

iverilog -g2012 -Wall \
  -s tb_sync_fifo \
  -o build/regression/tb_sync_fifo.vvp \
  rtl/sync_fifo_write_oh.v sim/tb/tb_sync_fifo.v

vvp build/regression/tb_sync_fifo.vvp
```

``` bash
iverilog -g2012 -Wall \
  -s tb_sync_fifo_random \
  -o build/regression/tb_sync_fifo_random.vvp \
  rtl/sync_fifo_write_oh.v sim/random/tb_sync_fifo_random.sv

vvp build/regression/tb_sync_fifo_random.vvp
```

The same directed testbench source contains the depth-specific test tops
`tb_sync_fifo_depth1` and `tb_sync_fifo_depth10`. Select the desired top
with `iverilog -s` to run those cases.

## 7. Synthesis and Timing Results

### 7.1 Synthesis area

The following values are taken from the recorded Yosys synthesis logs
using the Nangate45 typical library:

  Implementation     Reported mapped cell area
  ---------------- ---------------------------
  Binary                              1257.648
  One-hot                             1163.750
  Write one-hot                       1157.366

Relative to the binary baseline, the recorded mapped area is
approximately:

-   **7.47% lower** for the one-hot implementation.
-   **7.97% lower** for the write one-hot implementation.

The write one-hot result is approximately 0.55% lower than the one-hot
result in this synthesis run.

These are synthesis-reported standard-cell area figures. They are not
placed-and-routed core area or measured silicon area.

### 7.2 Static timing analysis

The following slack values are from the recorded OpenSTA 3.2.0 reports:

  Implementation     Setup slack   Hold slack Recorded status
  ---------------- ------------- ------------ --------------------------
  Binary              +8.4196 ns   -0.0058 ns Setup met; hold violated
  One-hot             +8.3465 ns   +0.0017 ns Setup and hold met
  Write one-hot       +8.4869 ns   +0.0017 ns Setup and hold met

Under the recorded constraints, write one-hot has the highest setup
slack among these three runs. The binary baseline has a small hold
violation, while the one-hot and write one-hot reports show positive
hold slack.

### 7.3 Analysis conditions and limitations

The timing reports use the project SDC and Nangate45 typical Liberty
library. The reported setup paths use a 10 ns clock period, 1 ns input
external delay, and 0.10 ns clock uncertainty. The reports show an ideal
clock network.

These results are **pre-layout estimates**. This project has not
established post-placement or post-route timing, extracted interconnect
parasitics, power, or silicon measurements. The area and slack
comparisons should be interpreted only under the recorded library,
constraints, tool flow, and analysis assumptions.

## 8. Repository Structure

``` text
01_Sync_FIFO/
├── constraints/
│   └── sync_fifo.sdc
├── docs/
│   ├── baseline/
│   │   ├── sync_fifo_baseline.v
│   │   └── synthesis_baseline.txt
│   ├── fifo_spec.md
│   ├── SYNC_FIFO_V1.0_Design_Specification.md
│   ├── SYNC_FIFO_V1.0_PPA_Verification_Report.md
│   ├── Sync_FIFO_V1.0_Design_Specification.docx
│   └── Sync_FIFO_V1.0_PPA_Verification_Report.docx
├── rtl/
│   ├── sync_fifo.v
│   ├── sync_fifo_count_opt.v
│   ├── sync_fifo_onehot.v
│   └── sync_fifo_write_oh.v
├── scripts/
│   └── sta/
│       ├── binary_sta.tcl
│       ├── binary_sta_precise.tcl
│       ├── count_opt_sta.tcl
│       ├── onehot_sta.tcl
│       ├── onehot_sta_precise.tcl
│       ├── write_oh_detail.tcl
│       ├── write_oh_sta.tcl
│       └── write_oh_sta_precise.tcl
├── sim/
│   ├── random/
│   │   └── tb_sync_fifo_random.sv
│   └── tb/
│       └── tb_sync_fifo.v
├── .gitignore
└── README.md
```

Generated netlists, simulation executables, waveform files, and tool
logs are intentionally excluded from version control.

## 9. Tools

The project flow uses:

-   Verilog / SystemVerilog
-   Icarus Verilog for simulation
-   Verilator for lint
-   Yosys for synthesis
-   OpenSTA 3.2.0 for static timing analysis
-   Nangate45 typical standard-cell library for technology mapping and
    timing analysis

Exact tool versions other than OpenSTA 3.2.0 should be recorded
alongside any future reproduced PPA results.

## 10. Reproducing the PPA Results

The repository includes the SDC and OpenSTA Tcl analysis scripts. The
generated synthesis netlists and logs are local build artifacts and are
not committed.

The Nangate45 Liberty file is also excluded from the repository. To
rerun the flow, provide an authorized copy at:

``` text
lib/nangate45_typ.lib
```

Then regenerate the technology-mapped netlists using the intended
synthesis flow before running the corresponding STA scripts. The
recorded area and slack values above are historical results from the
current project run, not a guarantee that a fresh environment will
reproduce identical values.

**Library note:** the Nangate45 library is subject to its own license
terms and is not redistributed with this repository.

## 11. Current Scope and Future Work

The current V1.0 scope focuses on a single-clock synchronous FIFO,
functional correctness, parameterized depth testing, RTL implementation
comparison, synthesis area, and pre-layout timing analysis.

Potential future extensions include:

-   A documented, one-command synthesis and STA flow.
-   More parameter configurations and randomized seeds.
-   Additional assertions and coverage reporting.
-   Reset and corner-case stress testing.
-   Physical implementation and parasitic-aware timing analysis.
-   Further microarchitectural experiments based on measured
    bottlenecks.

## 12. License

No repository-level open-source license has been added yet. A license
should be selected and included before granting others explicit
permission to reuse, modify, or redistribute the RTL and documentation.
