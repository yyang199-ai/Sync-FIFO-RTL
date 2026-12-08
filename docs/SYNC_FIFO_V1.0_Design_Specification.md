# Parameterized Synchronous FIFO

## RTL Design Specification --- V1.0

**Project:** `01_Sync_FIFO`\
**Document ID:** SYNC-FIFO-DESIGN-SPEC-1.0\
**Revision date:** 2026-12-08\
**Release candidate:** `sync_fifo_write_oh.v`

> This document records the implemented behavior and the evidence
> available for the V1.0 project snapshot. It is not a claim of formal
> verification or physical-design signoff.

## 1. Purpose and scope

This project implements a parameterized, single-clock synchronous FIFO
in Verilog RTL. The design stores data in first-in, first-out order and
exposes `full` and `empty` status outputs. The project also compares
three control/addressing implementations: a binary-pointer baseline, a
one-hot-pointer variant, and a write-one-hot decode variant.

The V1.0 release candidate is `rtl/sync_fifo_write_oh.v`.

### 1.1 Design goals

-   Parameterize data width and FIFO depth.
-   Prevent writes while full and reads while empty.
-   Preserve FIFO ordering across normal operation and pointer
    wrap-around.
-   Define deterministic behavior for simultaneous read/write requests
    at empty, middle, and full occupancy.
-   Use a registered output (`dout`) that updates only on an accepted
    read.
-   Keep the memory array out of reset; reset the control state and
    output register.
-   Support non-power-of-two depth through explicit pointer wrap-around.

### 1.2 Out of scope

The current V1.0 does not implement: - Asynchronous FIFO / clock-domain
crossing. - Ready/valid backpressure protocol. - Almost-full /
almost-empty flags. - Configurable simultaneous read/write acceptance at
full. - SRAM compiler macro integration or physical memory banking. -
UVM, formal property checking, or gate-level post-layout signoff.

## 2. Functional specification

### 2.1 Default configuration

  Parameter            Default Meaning
  ----------------- ---------- -----------------------------------------
  `DATA_WIDTH`               8 Bits per stored word
  `DEPTH`                   16 Number of words
  Capacity            128 bits `DATA_WIDTH × DEPTH`
  Pointer range          0--15 Valid memory addresses at default depth
  Occupancy range        0--16 Number of valid stored words

`DATA_WIDTH` and `DEPTH` are RTL parameters. The recorded functional
regression exercised depth 16, depth 1, and depth 10. The available
evidence does not show a separate non-default `DATA_WIDTH` regression.

### 2.2 Interface

  Signal                   Direction   Description
  ------------------------ ----------- --------------------------------------------
  `clk`                    Input       Single clock; state updates on rising edge
  `rst`                    Input       Active-high synchronous reset
  `wr_en`                  Input       Write request
  `rd_en`                  Input       Read request
  `din[DATA_WIDTH-1:0]`    Input       Write data
  `dout[DATA_WIDTH-1:0]`   Output      Registered read data
  `full`                   Output      Asserted when occupancy equals `DEPTH`
  `empty`                  Output      Asserted when occupancy equals zero

### 2.3 Internal state

  -----------------------------------------------------------------------
  State element           Role                    Update condition
  ----------------------- ----------------------- -----------------------
  `mem[0:DEPTH-1]`        Storage array           Accepted write to
                                                  selected address

  `wr_ptr`                Next write address      `wr_accept`

  `rd_ptr`                Next read address       `rd_accept`

  `count`                 Occupancy               Accepted write only or
                                                  accepted read only

  `dout`                  Output data register    `rd_accept`; cleared by
                                                  reset
  -----------------------------------------------------------------------

The memory array is not reset. Its contents are meaningful only when
tracked as valid by the FIFO control state.

### 2.4 Acceptance logic

The implemented request/accept distinction is:

``` verilog
assign wr_accept = !rst && wr_en && !full;
assign rd_accept = !rst && rd_en && !empty;
```

A request is not necessarily an accepted transaction. Only `wr_accept`
and `rd_accept` update the memory, pointers, output register, and
occupancy.

### 2.5 State transition table

    `wr_accept`   `rd_accept` `count`   `wr_ptr`             `rd_ptr`
  ------------- ------------- --------- -------------------- --------------------
              0             0 Hold      Hold                 Hold
              1             0 +1        Advance, with wrap   Hold
              0             1 −1        Hold                 Advance, with wrap
              1             1 Hold      Advance, with wrap   Advance, with wrap

### 2.6 Simultaneous request policy

The V1.0 policy is conservative and uses the pre-edge `full`/`empty`
state:

  ---------------------------------------------------------------------------
  Occupancy before    `wr_en=1`,       Accepted          Occupancy after edge
  edge                `rd_en=1`        operation(s)
  ------------------- ---------------- ---------------- ---------------------
  Empty (`count=0`)   Both requested   Write only;                          1
                                       empty read
                                       rejected

  Middle              Both requested   Read and write               Unchanged
  (`0<count<DEPTH`)

  Full                Both requested   Read only; full              `DEPTH-1`
  (`count=DEPTH`)                      write rejected
  ---------------------------------------------------------------------------

This policy is part of the interface contract. A future variant that
accepts a write while full and a read occurs on the same edge would
require a separately specified and verified memory read/write collision
behavior.

## 3. Microarchitecture

### 3.1 Block-level data/control flow

``` text
                 wr_en, rd_en, rst
                         |
                         v
               +--------------------+
               | Accept / Status    |
               | wr_accept         |
               | rd_accept         |
               | full / empty      |
               +--------------------+
                    |          |
          write path|          |read path
                    v          v
             +-----------+  +----------------+
             | Write     |  | Read Address   |
             | Select    |  | / Read Control |
             +-----------+  +----------------+
                    |          |
                    v          v
             +----------------------+
 din ------> | Memory Array         | ----> read data
             | mem[0:DEPTH-1]       |
             +----------------------+
                                      |
                                      v
                               +-------------+
                               | dout Reg    |
                               +-------------+

       wr_ptr / rd_ptr / count are state registers
       and feed the status and address-control logic.
```

### 3.2 Occupancy and flags

`count` represents the number of valid words in the FIFO and ranges from
0 through `DEPTH`.

-   `empty` is asserted when `count == 0`.
-   `full` is asserted when `count == DEPTH`.
-   `count` increments for an accepted write without an accepted read.
-   `count` decrements for an accepted read without an accepted write.
-   `count` holds when both or neither transaction is accepted.

Because `wr_ptr == rd_ptr` can occur in both the empty and full states,
pointer equality alone is not used to distinguish these states.

### 3.3 Pointer wrap-around

The pointer must wrap at `DEPTH-1`, not at the natural overflow of its
binary register width.

For `DEPTH=10`, valid addresses are 0 through 9. After a successful
access at address 9, the corresponding pointer returns to 0. The
recorded `DEPTH=10` test exercises this non-power-of-two behavior.

### 3.4 Registered read behavior

The output register updates only when a read is accepted. During reset,
`dout` is cleared. When no read is accepted, `dout` retains its previous
value.

A retained `dout` value is not evidence that the FIFO still contains
valid data. `empty` and `count` determine validity.

### 3.5 Reset behavior

`rst` is active-high and synchronous. It must be asserted across a
rising clock edge to reset the sequential state. The design resets the
control state and output register. The storage array is not reset,
avoiding unnecessary reset logic on every memory bit.

## 4. Architecture variants

Three RTL variants were synthesized for comparison.

  -----------------------------------------------------------------------
  Variant                 Architectural           Project role
                          description
  ----------------------- ----------------------- -----------------------
  Binary                  Binary-address pointer  Reference
                          baseline                implementation

  One-hot                 One-hot pointer/control Alternative
                          variant                 address/control
                                                  encoding

  Write One-hot           Binary pointers         V1.0 release candidate
                          retained; a
                          `wr_sel[DEPTH-1:0]`
                          one-hot write-select
                          vector is generated
                          from `wr_accept` and
                          `wr_ptr`
  -----------------------------------------------------------------------

For the Write One-hot implementation, the recorded RTL structure
includes a generated address-select term for each memory word:

``` verilog
assign wr_sel[i] = wr_accept && (wr_ptr == i);
```

The write process iterates over the memory words and updates only the
word whose `wr_sel[i]` is asserted. This is an explicit one-hot write
decode; it should not be described as a one-hot pointer implementation.

## 5. Parameterization and tested configurations

  Configuration              `DATA_WIDTH`   `DEPTH` Evidence
  ------------------------ -------------- --------- -------------------------------------
  Default                               8        16 Full directed and random regression
  Boundary depth                        8         1 TC09 passed
  Non-power-of-two depth                8        10 TC10 passed

The depth-1 case requires safe pointer-width handling because
`$clog2(1)` is zero. The passing TC09 result is evidence that the tested
RTL handles this configuration. Other parameter combinations should be
added to regression before claiming exhaustive parameter coverage.

## 6. Verification contract

The V1.0 evidence includes: - Directed tests for reset, single and burst
transfers, full/empty protection, simultaneous operations, partial
occupancy, and pointer wrap-around. - Parameter tests at depth 1 and
depth 10. - A 10,000-cycle randomized test with a reference model /
scoreboard, post-edge comparisons, and a final drain phase. - Verilator
lint runs for the three RTL variants.

The detailed test matrix and measured results are in
`SYNC_FIFO_V1.0_PPA_Verification_Report`.

## 7. Implementation assumptions and limitations

1.  Single clock domain only; no CDC synchronizers are present.
2.  The design uses synchronous read semantics with a registered output.
3.  Full-state simultaneous read/write follows the conservative policy:
    read accepted, write rejected.
4.  The current generic synthesis result maps memory bits into
    standard-cell logic/registers in the observed netlist; no SRAM macro
    integration is evidenced.
5.  Functional evidence covers depths 1, 10, and 16 at the recorded
    8-bit data width. It does not establish correctness for every
    possible parameter value.
6.  The project has not completed placement, clock-tree synthesis,
    routing, parasitic extraction, power estimation, or post-layout
    signoff.
7.  No formal verification or UVM environment is claimed.

## 8. V1.0 release definition

The V1.0 release candidate is `rtl/sync_fifo_write_oh.v`, subject to
preserving the exact source and constraints that produced the recorded
reports. The final regression passed on 2026-12-08. The documentation
package records the measured results and known limitations; it does not
replace source-controlled RTL, scripts, raw logs, or a reproducible
build.

## 9. Revision history

  -----------------------------------------------------------------------
  Revision                Date                    Change
  ----------------------- ----------------------- -----------------------
  V1.0 documentation      2026-12-08              Formalized functional
  draft                                           contract, architecture
                                                  variants, tested
                                                  parameter
                                                  configurations, and
                                                  implementation limits

  -----------------------------------------------------------------------
