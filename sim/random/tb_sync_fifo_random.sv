
`timescale 1ns/1ps

module tb_sync_fifo_random;

    localparam integer DATA_WIDTH = 8;
    localparam integer DEPTH = 16;
    localparam integer NUM_CYCLES = 10000;

    reg clk;
    reg rst;
    reg wr_en;
    reg rd_en;
    reg [DATA_WIDTH-1:0] din;

    wire [DATA_WIDTH-1:0] dout;
    wire full;
    wire empty;

    // DUT
    sync_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .din(din),
        .dout(dout),
        .full(full),
        .empty(empty)
    );

    integer drain_cycles;

    // Reference FIFO Memory
    reg [DATA_WIDTH-1:0] model_mem [0:DEPTH-1];

    integer model_wr_ptr;
    integer model_rd_ptr;
    integer model_count;

    // Expected output
    reg [DATA_WIDTH-1:0] expected_dout;
    reg [DATA_WIDTH-1:0] read_data;

    // Expected acceptance
    reg exp_wr_accept;
    reg exp_rd_accept;

    // Statistics
    integer accepted_writes;
    integer accepted_reads;

    integer empty_simul_count;
    integer middle_simul_count;
    integer full_simul_count;

    integer seed;
    reg [31:0] random_value;

    integer cycle;
    integer i;

    // Clock
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Scoreboard
    always @(posedge clk) begin

        if (rst) begin

            model_wr_ptr = 0;
            model_rd_ptr = 0;
            model_count = 0;
            expected_dout = {DATA_WIDTH{1'b0}};

            #1;

            if (dout !== {DATA_WIDTH{1'b0}})
                $fatal(1, "RESET ERROR: dout");

            if (full !== 1'b0 || empty !== 1'b1)
                $fatal(1, "RESET ERROR: FIFO STATUS");

        end
        else begin

            // Calculate acceptance using PRE-EDGE model state
            exp_wr_accept = wr_en && (model_count < DEPTH);
            exp_rd_accept = rd_en && (model_count > 0);

            // Track simultaneous-operation scenarios
            if (wr_en && rd_en) begin
                if (model_count == 0)
                    empty_simul_count = empty_simul_count + 1;
                else if (model_count == DEPTH)
                    full_simul_count = full_simul_count + 1;
                else
                    middle_simul_count = middle_simul_count + 1;
            end

            // Read old data before updating reference memory
            if (exp_rd_accept) begin

                read_data = model_mem[model_rd_ptr];

                model_rd_ptr =
                    (model_rd_ptr + 1) % DEPTH;

                expected_dout = read_data;

                accepted_reads = accepted_reads + 1;

            end

            // Write reference memory
            if (exp_wr_accept) begin

                model_mem[model_wr_ptr] = din;

                model_wr_ptr =
                    (model_wr_ptr + 1) % DEPTH;

                accepted_writes = accepted_writes + 1;

            end

            // Update occupancy
            case ({exp_wr_accept, exp_rd_accept})

                2'b10:
                    model_count = model_count + 1;

                2'b01:
                    model_count = model_count - 1;

                2'b11:
                    model_count = model_count;

                2'b00:
                    model_count = model_count;

            endcase

            // Reference model sanity checks
            if (model_count < 0 || model_count > DEPTH)
                $fatal(1, "SCOREBOARD COUNT OUT OF RANGE");

            if (model_wr_ptr < 0 || model_wr_ptr >= DEPTH)
                $fatal(1, "SCOREBOARD WR_PTR OUT OF RANGE");

            if (model_rd_ptr < 0 || model_rd_ptr >= DEPTH)
                $fatal(1, "SCOREBOARD RD_PTR OUT OF RANGE");

            // Wait for DUT nonblocking assignments
            #1;

            // Compare actual output with expected output
            if (dout !== expected_dout)
                $fatal(1,
                    "DATA MISMATCH: cycle=%0d expected=%h actual=%h",
                    cycle, expected_dout, dout
                );

            // Compare status
            if (full !== (model_count == DEPTH))
                $fatal(1,
                    "FULL MISMATCH: cycle=%0d count=%0d full=%b",
                    cycle, model_count, full
                );

            if (empty !== (model_count == 0))
                $fatal(1,
                    "EMPTY MISMATCH: cycle=%0d count=%0d empty=%b",
                    cycle, model_count, empty
                );

        end
    end

    // Random stimulus
    initial begin

        rst = 1;
        wr_en = 0;
        rd_en = 0;
        din = 0;

        model_wr_ptr = 0;
        model_rd_ptr = 0;
        model_count = 0;
        expected_dout = 0;

        accepted_writes = 0;
        accepted_reads = 0;

        empty_simul_count = 0;
        middle_simul_count = 0;
        full_simul_count = 0;

        seed = 32'h1234ABCD;

        for (i = 0; i < DEPTH; i = i + 1)
            model_mem[i] = 0;

        // Reset
        repeat (3) @(posedge clk);

        @(negedge clk);
        rst = 0;

        // Generate random transactions
        for (cycle = 0; cycle < NUM_CYCLES; cycle = cycle + 1) begin

            random_value = $urandom(seed);

            wr_en = random_value[0];
            rd_en = random_value[1];

            random_value = $urandom(seed);
            din = random_value[DATA_WIDTH-1:0];

            @(negedge clk);

        end


        // Stop random stimulus
        wr_en = 0;

        // Drain remaining FIFO data
        rd_en = 1;
        drain_cycles = 0;

        while (model_count > 0 && drain_cycles < DEPTH) begin
            @(posedge clk);
            #2;
            drain_cycles = drain_cycles + 1;
        end

        rd_en = 0;

        // Drain timeout protection
        if (model_count != 0)
            $fatal(1, "DRAIN TIMEOUT: count=%0d", model_count);


        // Final consistency check
        if (model_count != 0)
            $fatal(1, "FIFO NOT EMPTY");

        if (accepted_writes != accepted_reads)
            $fatal(1, "READ/WRITE COUNT MISMATCH");

        if (empty !== 1'b1)
            $fatal(1, "FINAL EMPTY CHECK FAILED");

        @(posedge clk);
        #2;

        if (accepted_writes == 0 || accepted_reads == 0)
            $fatal(1, "INSUFFICIENT RANDOM TRAFFIC");

        $display("======================================");
        $display("RANDOM FIFO TEST PASSED");
        $display("Cycles          : %0d", NUM_CYCLES);
        $display("Accepted Writes : %0d", accepted_writes);
        $display("Accepted Reads  : %0d", accepted_reads);
        $display("Empty Simultaneous: %0d", empty_simul_count);
        $display("Middle Simultaneous: %0d", middle_simul_count);
        $display("Full Simultaneous : %0d", full_simul_count);
        $display("======================================");

        if (empty_simul_count == 0)
            $fatal(1, "EMPTY SIMULTANEOUS COVERAGE MISSING");

        if (middle_simul_count == 0)
            $fatal(1, "MIDDLE SIMULTANEOUS COVERAGE MISSING");

        if (full_simul_count == 0)
            $fatal(1, "FULL SIMULTANEOUS COVERAGE MISSING");
        $finish;

    end

endmodule
