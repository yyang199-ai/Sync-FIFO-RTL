
# Parameterized Synchronous FIFO
## Design Specification V1.0

### 1. Basic Configuration
- DATA_WIDTH = 8
- DEPTH = 16
- Single clock domain
- Synchronous active-high reset
- DEPTH >= 2

### 2. Interface
| Signal | Direction | Description |
|---|---|---|
| clk | Input | Clock |
| rst | Input | Synchronous reset |
| wr_en | Input | Write enable |
| rd_en | Input | Read enable |
| din | Input | Input data |
| dout | Output | Output data |
| full | Output | FIFO full flag |
| empty | Output | FIFO empty flag |

### 3. Internal Architecture
- Memory: DEPTH x DATA_WIDTH
- Write pointer: ADDR_WIDTH bits
- Read pointer: ADDR_WIDTH bits
- Occupancy counter: COUNT_WIDTH bits

### 4. Control Rules
- wr_accept = wr_en && !full
- rd_accept = rd_en && !empty
- Write only when wr_accept is true.
- Read only when rd_accept is true.
- Simultaneous read/write is supported.

### 5. Counter Rules
| wr_accept | rd_accept | count update |
|---|---|---|
| 0 | 0 | Hold |
| 1 | 0 | count + 1 |
| 0 | 1 | count - 1 |
| 1 | 1 | Hold |

### 6. Boundary Behavior
- Empty: count == 0
- Full: count == DEPTH
- Full + simultaneous read/write: read only
- Empty + simultaneous read/write: write only

### 7. Reset Behavior
- wr_ptr = 0
- rd_ptr = 0
- count = 0
- dout = 0
- Memory array is not reset.

### 8. Read Behavior
- Synchronous read.
- dout updates only after an accepted read.
- dout holds its previous value when no read is accepted.
- dout is invalid when FIFO is empty.

### 9. Pointer Behavior
- Pointer advances only after an accepted operation.
- Pointer wraps from DEPTH-1 to 0.
- Non-power-of-two depths must be supported.
