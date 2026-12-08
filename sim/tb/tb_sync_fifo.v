`timescale 1ns/1ps

module tb_sync_fifo;

    // Parameters
    parameter DATA_WIDTH = 8;
    parameter DEPTH = 16;

    // Testbench signals
    reg clk;
    reg rst;
    reg wr_en;
    reg rd_en;
    reg [DATA_WIDTH-1:0] din;
    reg [DATA_WIDTH-1:0] test_data [0:DEPTH-1];
    integer i;
    wire [DATA_WIDTH-1:0] dout;
    wire full;
    wire empty;

    // DUT instantiation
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

    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;

    // Test sequence
    initial begin

        $dumpfile("sim/tb/sync_fifo.vcd");
        $dumpvars(0, tb_sync_fifo);

        rst = 1;
        wr_en = 0;
        rd_en = 0;
        din = 0;

        repeat (2) @(posedge clk);
        #1;

        if (empty !== 1'b1 || full !== 1'b0) begin
            $fatal(1, "RESET CHECK FAIL");
        end
        else begin
            $display("RESET CHECK PASS");
        end

        rst = 0;

        repeat (2) @(posedge clk);

    // Test 1: Single Write
    @(negedge clk);
    din = 8'hA5;
    wr_en = 1'b1;

    @(posedge clk);
    #1;

    wr_en = 1'b0;

    if (empty !== 1'b0) begin
        $fatal(1, "WRITE TEST FAIL");
    end
    else begin
        $display("WRITE TEST PASS");
    end
    // Test 2: Single Read
    @(negedge clk);
    rd_en = 1'b1;

    @(posedge clk);
    #1;

    rd_en = 1'b0;

    if (dout !== 8'hA5) begin
        $fatal(1, "READ TEST FAIL: dout = %h", dout);
    end
    else begin
        $display("READ TEST PASS: dout = %h", dout);
    end

    if (empty !== 1'b1) begin
        $fatal(1, "EMPTY CHECK FAIL");
    end
    else begin
        $display("EMPTY CHECK PASS");
    end
    // Test 3: Burst Write

    // Write A1
    @(negedge clk);
    wr_en = 1'b1;
    din = 8'hA1;
    @(posedge clk);
    #1;

    // Write B2
    @(negedge clk);
    din = 8'hB2;
    @(posedge clk);
    #1;

    // Write C3
    @(negedge clk);
    din = 8'hC3;
    @(posedge clk);
    #1;

    // Write D4
    @(negedge clk);
    din = 8'hD4;
    @(posedge clk);
    #1;

    // Stop writing
    @(negedge clk);
    wr_en = 1'b0;

    // Check FIFO status
    if (empty !== 1'b0 || full !== 1'b0) begin
        $fatal(1, "BURST WRITE FAIL");
    end
    else begin
        $display("BURST WRITE PASS");
    end

    // Test 4: Burst Read

    @(negedge clk);
    rd_en = 1'b1;

    // Read A1
    @(posedge clk);
    #1;
    if (dout !== 8'hA1)
        $fatal(1, "BURST READ FAIL: Expected A1, got %h", dout);
    else
        $display("READ A1 PASS");

    // TODO: Read B2
    @(posedge clk);
    #1;
    if (dout !== 8'hB2)
        $fatal(1, "BURST READ FAIL: Expected B2, got %h", dout);
    else
        $display("READ B2 PASS");

    // TODO: Read C3
    @(posedge clk);
    #1;
    if (dout !== 8'hC3)
        $fatal(1, "BURST READ FAIL: Expected C3, got %h", dout);
    else
        $display("READ C3 PASS");

    // TODO: Read D4
    @(posedge clk);
    #1;
    if (dout !== 8'hD4)
        $fatal(1, "BURST READ FAIL: Expected D4, got %h", dout);
    else
        $display("READ D4 PASS");

    // TODO: Stop reading at negedge clk
    @(negedge clk);
    rd_en = 1'b0;
    // TODO: Check empty == 1
    if(empty !== 1'b1)
        $fatal(1, "BURST READ EMPTY CHECK FAIL");

    // TC01: Fill FIFO
    // Test 5: TC01 FIFO Full Test

    @(negedge clk);
    rst = 1'b1;
    wr_en = 1'b0;
    rd_en = 1'b0;
    @(posedge clk);
    #1;

    if(dut.count !==0 || empty !== 1'b1 || full !== 1'b0)
        $fatal(1, "TC01 RESET FAIL");

    @(negedge clk);
    rst = 1'b0;

    for (i = 0; i < DEPTH; i = i + 1) begin
    test_data[i] = 8'h40 + i;
    end

    for (i = 0; i < DEPTH; i = i + 1) begin

        @(negedge clk);

        // TODO 1:
        // 启用 wr_en
        wr_en = 1'b1;
        // TODO 2:
        // din 赋值为 test_data[i]
        din = test_data[i];

        @(posedge clk);
        #1;

        $display("i=%0d rst=%b wr_en=%b rd_en=%b count=%0d wr_ptr=%0d rd_ptr=%0d full=%b",
                i, rst, wr_en, rd_en,
                dut.count, dut.wr_ptr, dut.rd_ptr, full);

        // TODO 3:
        // 如果 i < DEPTH-1，full 应为多少？
        if(i < DEPTH-1)begin
            if (full !== 1'b0)
                $fatal(1, "FIFO FULL TOO EARLY : i = %0d", i);
        end
        // TODO 4:
        // 如果 i == DEPTH-1，full 应为多少？
        else begin
            if(full !== 1'b1)
                $fatal(1, "FIFO NOT FULL AFTER LAST WRITE");
        end
    end
    @(negedge clk);
    wr_en = 1'b0;

    $display("TC01 FIFO FULL TEST PASS");


    // TC02: Overflow Test

    @(negedge clk);

    // TODO 1: 开启 wr_en
    // TODO 2: 将 din 设置为 8'hFF
    // TODO 3: 确保 rd_en 为 0
    wr_en = 1'b1;
    din = 8'hFF;
    rd_en = 1'b0;

    @(posedge clk);
    #1;

    // TODO 4: 检查 full 是否仍然为 1
    // TODO 5: 检查 dut.count 是否仍然为 DEPTH
    // TODO 6: 检查 dut.wr_ptr 是否仍然为 0
    if(full !== 1'b1)
        $fatal(1, "FIFO FULL LOST AFTER OVERFLOW ATTEMPT");
    if(dut.count !== DEPTH)
        $fatal(1, "FIFO COUNT LOST AFTER OVERFLOW ATTEMPT");
    if(dut.wr_ptr !== 0)
        $fatal(1, "FIFO WR_PTR LOST AFTER OVERFLOW ATTEMPT");

    @(negedge clk);
    wr_en = 1'b0;

    for (i = 0; i < DEPTH; i = i + 1) begin
        @(negedge clk);

        // TODO: 开启 rd_en
        rd_en = 1'b1;
        @(posedge clk);
        #1;
        // TODO: 比较 dout 与 test_data[i]
        if(dout !== test_data[i])
            $fatal(1, "BURST READ FAIL: Expected %h, got %h", test_data[i], dout);
        else
            $display("READ PASS: Expected %h, got %h", test_data[i], dout);
        @(negedge clk);
        rd_en = 1'b0;
    end

    // Final status check
    if (empty !== 1'b1 || full !== 1'b0)
        $fatal(1, "TC02 FINAL STATUS ERROR");

    if (dut.count !== 0)
        $fatal(1, "TC02 COUNT NOT ZERO");

    if (dut.rd_ptr !== 0)
        $fatal(1, "TC02 READ POINTER ERROR");

    $display("TC02 OVERFLOW TEST PASS");

    // TC04: FIFO Underflow Test

    @(negedge clk);

    // TODO 1: 确保 wr_en = 0
    // TODO 2: 设置 rd_en = 1
    wr_en = 1'b0;
    rd_en = 1'b1;

    for (i = 0; i < 5; i = i + 1) begin
        @(posedge clk);
        #1;
        // TODO 3: 检查 empty 是否仍然为 1
        // TODO 4: 检查 dut.count 是否仍然为 0
        // TODO 5: 检查 dut.rd_ptr 是否仍然为 0
        // TODO 6: 检查 dout 是否仍然等于 8'h4F
        if(empty !== 1'b1)
            $fatal(1, "FIFO EMPTY LOST AFTER UNDERFLOW ATTEMPT");
        if(dut.count !== 0)
            $fatal(1, "FIFO COUNT LOST AFTER UNDERFLOW ATTEMPT");
        if(dut.rd_ptr !== 0)
            $fatal(1, "FIFO RD_PTR LOST AFTER UNDERFLOW ATTEMPT");
        if(dout !== 8'h4F)
            $fatal(1, "FIFO DOUT LOST AFTER UNDERFLOW ATTEMPT");
    end
    @(negedge clk);
    rd_en = 1'b0;

    $display("TC04 UNDERFLOW TEST PASS");
    // TC05: Simultaneous Read / Write
    // Step 1: Reset
    @(negedge clk);
    rst = 1'b1;
    wr_en = 1'b0;
    rd_en = 1'b0;
    @(posedge clk);
    #1;
    @(negedge clk);
    rst = 1'b0;
    // Step 2: Write 11, 22, 33
    // Write 11
    @(negedge clk);
    wr_en = 1'b1;
    din = 8'h11;

    @(posedge clk);
    #1;

    // Write 22
    @(negedge clk);
    din = 8'h22;

    @(posedge clk);
    #1;

    // Write 33
    @(negedge clk);
    din = 8'h33;

    @(posedge clk);
    #1;

    if (dut.count !== 3)
    $fatal(1, "TC05 SETUP FAIL: count=%0d", dut.count);

    // Step 3: wr_en=1, rd_en=1, din=44
    @(negedge clk);
    wr_en = 1'b1;
    rd_en = 1'b1;
    din = 8'h44;

    @(posedge clk);
    #1;
    // Step 4: Check dout, count, wr_ptr, rd_ptr
    if(dout !== 8'h11)
        $fatal(1, "SIMULTANEOUS READ/WRITE FAIL: Expected 11, got %h", dout);
    if(dut.count !== 3)
        $fatal(1, "SIMULTANEOUS READ/WRITE FAIL: Expected count=3, got %0d", dut.count);
    if(dut.wr_ptr !== 4)
        $fatal(1, "SIMULTANEOUS READ/WRITE FAIL: Expected wr_ptr=4, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 1)
        $fatal(1, "SIMULTANEOUS READ/WRITE FAIL: Expected rd_ptr=1, got %0d", dut.rd_ptr);
    $display("SIMULTANEOUS READ/WRITE PASS: dout=%h, count=%0d, wr_ptr=%0d, rd_ptr=%0d", dout, dut.count, dut.wr_ptr, dut.rd_ptr);
    // Step 5: Keep both enables high, change din=55
    @(negedge clk);
    din = 8'h55;
    @(posedge clk);
    #1;
    // Step 6: Check again
    if(dout !== 8'h22)
        $fatal(1, "SIMULTANEOUS READ/WRITE FAIL: Expected 22, got %h", dout);
    if(dut.count !== 3)
        $fatal(1, "SIMULTANEOUS READ/WRITE FAIL: Expected count=3, got %0d", dut.count);
    if(dut.wr_ptr !== 5)
        $fatal(1, "SIMULTANEOUS READ/WRITE FAIL: Expected wr_ptr=5, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 2)
        $fatal(1, "SIMULTANEOUS READ/WRITE FAIL: Expected rd_ptr=2, got %0d", dut.rd_ptr);
    $display("SIMULTANEOUS READ/WRITE PASS: dout=%h, count=%0d, wr_ptr=%0d, rd_ptr=%0d", dout, dut.count, dut.wr_ptr, dut.rd_ptr);
    // Step 7: Disable both enables
    @(negedge clk);
    wr_en = 1'b0;
    rd_en = 1'b0;
    @(posedge clk);
    #1;
    $display("TC05 SIMULTANEOUS READ WRITE TEST PASS");


    // TC06A: Empty + Simultaneous Read/Write
    @(negedge clk);
    rst = 1'b1;
    wr_en = 1'b0;
    rd_en = 1'b0;
    @(posedge clk);
    #1;
    @(negedge clk);
    rst = 1'b0;

    @(negedge clk);
    wr_en = 1'b1;
    rd_en = 1'b1;
    din = 8'hAA;
    #1
    if(dut.wr_accept !== 1'b1)
        $fatal(1, "TC06A FAIL: Expected wr_accept=1, got %b", dut.wr_accept);
    if(dut.rd_accept !== 1'b0)
        $fatal(1, "TC06A FAIL: Expected rd_accept=0, got %b", dut.rd_accept);
    @(posedge clk);
    #1;
    if(dut.count !== 1)
        $fatal(1, "TC06A FAIL: Expected count=1, got %0d", dut.count);
    if(dut.wr_ptr !== 1)
        $fatal(1, "TC06A FAIL: Expected wr_ptr=1, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 0)
        $fatal(1, "TC06A FAIL: Expected rd_ptr=0, got %0d", dut.rd_ptr);
    if(empty !== 1'b0)
        $fatal(1, "TC06A FAIL: Expected empty=0, got %b", empty);
    if(full !== 1'b0)
        $fatal(1, "TC06A FAIL: Expected full=0, got %b", full);
    $display("TC06A EMPTY + SIMULTANEOUS READ TEST PASS");
    @(negedge clk);
    wr_en = 1'b0;
    rd_en = 1'b0;
    @(posedge clk);
    #1;
    // TC06A: Full + Simultaneous Read/Write
    @(negedge clk);
    rst = 1'b1;
    wr_en = 1'b0;
    rd_en = 1'b0;
    @(posedge clk);
    #1;
    @(negedge clk);
    rst = 1'b0;
    for(i = 0; i < DEPTH; i = i + 1) begin
        @(negedge clk);
        wr_en = 1'b1;
        rd_en = 1'b0;
        din = test_data[i];

        @(posedge clk);
        #1;
    end
    @(negedge clk);
    wr_en = 1'b1;
    rd_en = 1'b1;
    #1;
    if(dut.wr_accept !== 1'b0)
        $fatal(1, "TC06B FAIL: Expected wr_accept=0, got %b", dut.wr_accept);
    if(dut.rd_accept !== 1'b1)
        $fatal(1, "TC06B FAIL: Expected rd_accept=1, got %b", dut.rd_accept);
    @(posedge clk);
    #1;
    if(dut.count !== DEPTH-1)
        $fatal(1, "TC06B FAIL: Expected count=%0d, got %0d", DEPTH-1, dut.count);
    if(dut.wr_ptr !== 0)
        $fatal(1, "TC06B FAIL: Expected wr_ptr=0, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 1)
        $fatal(1, "TC06B FAIL: Expected rd_ptr=1, got %0d", dut.rd_ptr);
    if(empty !== 1'b0)
        $fatal(1, "TC06B FAIL: Expected empty=0, got %b", empty);
    if(full !== 1'b0)
        $fatal(1, "TC06B FAIL: Expected full=0, got %b", full);
    $display("TC06B FULL + SIMULTANEOUS READ TEST PASS");
    @(negedge clk);
    wr_en = 1'b0;
    rd_en = 1'b0;
    @(posedge clk);
    #1;

    // TC07
    @(negedge clk);
    rst = 1'b1;
    wr_en = 1'b0;
    rd_en = 1'b0;
    @(posedge clk);
    #1;
    @(negedge clk);
    rst = 1'b0;
    for(i = 0; i < DEPTH; i = i + 1) begin
        @(negedge clk);
        wr_en = 1'b1;
        rd_en = 1'b0;
        din = test_data[i];
        @(posedge clk);
        #1;
    end
    @(negedge clk);
    wr_en = 1'b0;
    rd_en = 1'b1;
    if(dut.count !== DEPTH)
        $fatal(1, "TC07 FAIL: Expected count=%0d, got %0d", DEPTH, dut.count);
    if(dut.wr_ptr !== 0)
        $fatal(1, "TC07 FAIL: Expected wr_ptr=0, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 0)
        $fatal(1, "TC07 FAIL: Expected rd_ptr=0, got %0d", dut.rd_ptr);
    if(empty !== 1'b0)
        $fatal(1, "TC07 FAIL: Expected empty=0, got %b", empty);
    if(full !== 1'b1)
        $fatal(1, "TC07 FAIL: Expected full=1, got %b", full);
    // Read 3 elements
    @(posedge clk);
    #1;
    if(dout !== test_data[0])
        $fatal(1, "TC07 FAIL: Expected dout=%h, got %h", test_data[0], dout);
    for(i = 1; i < 3; i = i + 1) begin
        @(posedge clk);
        #1;
        if(dout !== test_data[i])
            $fatal(1, "TC07 FAIL: Expected dout=%h, got %h", test_data[i], dout);
    end
    if(dut.count !== DEPTH-3)
        $fatal(1, "TC07 FAIL: Expected count=%0d, got %0d", DEPTH-3, dut.count);
    if(dut.wr_ptr !== 0)
        $fatal(1, "TC07 FAIL: Expected wr_ptr=0, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 3)
        $fatal(1, "TC07 FAIL: Expected rd_ptr=3, got %0d", dut.rd_ptr);
    if(empty !== 1'b0)
        $fatal(1, "TC07 FAIL: Expected empty=0, got %b", empty);
    if(full !== 1'b0)
        $fatal(1, "TC07 FAIL: Expected full=0, got %b", full);
    $display("TC07 PARTIAL READ PASS: count=%0d, wr_ptr=%0d, rd_ptr=%0d",dut.count, dut.wr_ptr, dut.rd_ptr);
    @(negedge clk);
    rd_en = 1'b0;
    // Write 3 more elements
    for(i = 0; i < 3; i = i + 1) begin
        @(negedge clk);
        wr_en = 1'b1;
        din = 8'hA0 + i;
        @(posedge clk);
        #1;
    end
    if(dut.count !== DEPTH)
        $fatal(1, "TC07 FAIL: Expected count=%0d, got %0d", DEPTH, dut.count);
    if(dut.wr_ptr !== 3)
        $fatal(1, "TC07 FAIL: Expected wr_ptr=3, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 3)
        $fatal(1, "TC07 FAIL: Expected rd_ptr=3, got %0d", dut.rd_ptr);
    if(empty !== 1'b0)
        $fatal(1, "TC07 FAIL: Expected empty=0, got %b", empty);
    if(full !== 1'b1)
        $fatal(1, "TC07 FAIL: Expected full=1, got %b", full);
    $display("TC07 PARTIAL WRITE PASS: count=%0d, wr_ptr=%0d, rd_ptr=%0d",dut.count, dut.wr_ptr, dut.rd_ptr);
    @(negedge clk);
    wr_en = 1'b0;
    rd_en = 1'b1;
    @(posedge clk);
    #1;
    if(dout !== test_data[3])
        $fatal(1, "TC07 FAIL: Expected dout=%h, got %h", test_data[3], dout);
    for(i = 4; i < DEPTH; i = i + 1) begin
        @(posedge clk);
        #1;
        if(dout !== test_data[i])
            $fatal(1, "TC07 FAIL: Expected dout=%h, got %h", test_data[i], dout);
    end
    for(i = 0; i < 3; i = i + 1) begin
        @(posedge clk);
        #1;
        if(dout !== (8'hA0 + i))
            $fatal(1, "TC07 FAIL: Expected dout=%h, got %h", (8'hA0 + i), dout);
    end
    @(negedge clk);
    rd_en = 1'b0;
    #1;
    if(dut.count !== 0)
        $fatal(1, "TC07 FAIL: Expected count=0, got %0d", dut.count);
    if(dut.wr_ptr !== 3)
        $fatal(1, "TC07 FAIL: Expected wr_ptr=3, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 3)
        $fatal(1, "TC07 FAIL: Expected rd_ptr=3, got %0d", dut.rd_ptr);
    if(empty !== 1'b1)
        $fatal(1, "TC07 FAIL: Expected empty=1, got %b", empty);
    if(full !== 1'b0)
        $fatal(1, "TC07 FAIL: Expected full=0, got %b", full);
    $display("TC07 FINAL CHECK PASS: count=%0d, wr_ptr=%0d, rd_ptr=%0d",dut.count, dut.wr_ptr, dut.rd_ptr);
    $display("TC07 PARTIAL READ/WRITE TEST PASS");
    // TC08
    $display("========== ENTER TC08 ==========");
    @(negedge clk);
    rst = 1'b1;
    wr_en = 1'b0;
    rd_en = 1'b0;
    @(posedge clk);
    #1;
    @(negedge clk);
    rst = 1'b0;
    for(i=0; i < 4; i = i +1 )begin
        @(negedge clk);
        wr_en = 1'b1;
        din = 8'h10 + i;
        @(posedge clk);
        #1;
    end
    @(negedge clk);
    wr_en = 1'b0;
    if(dut.count !== 4)
        $fatal(1, "TC08 FAIL: Expected count=4, got %0d", dut.count);
    if(dut.wr_ptr !== 4)
        $fatal(1, "TC08 FAIL: Expected wr_ptr=4, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 0)
        $fatal(1, "TC08 FAIL: Expected rd_ptr=0, got %0d", dut.rd_ptr);
    if(empty !== 1'b0)
        $fatal(1, "TC08 FAIL: Expected empty=0, got %b", empty);
    if(full !== 1'b0)
        $fatal(1, "TC08 FAIL: Expected full=0, got %b", full);
    // Check Memory Content
    for(i=0; i < 4; i = i +1 )begin
        if(dut.mem[i] !== (8'h10 + i))
            $fatal(1, "TC08 FAIL: Expected mem[%0d]=%h, got %h", i, (8'h10 + i), dut.mem[i]);
    end
    $display("TC08 FIFO STATUS CHECK PASS: count=%0d, wr_ptr=%0d, rd_ptr=%0d",dut.count, dut.wr_ptr, dut.rd_ptr);
    $display("TC08 MEMORY CONTENT CHECK PASS");
    //Read 4 elements
    @(negedge clk);
    rd_en = 1'b1;
    for(i=0; i < 4; i = i +1 )begin
        @(posedge clk);
        #1;
        if(dout !== (8'h10 + i))
            $fatal(1, "TC08 FAIL: Expected dout=%h, got %h", (8'h10 + i), dout);
    end
    @(negedge clk);
    rd_en = 1'b0;
    //Final Status Check
    if(dut.count !== 0)
        $fatal(1, "TC08 FAIL: Expected count=0, got %0d", dut.count);
    if(dut.wr_ptr !== 4)
        $fatal(1, "TC08 FAIL: Expected wr_ptr=4, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 4)
        $fatal(1, "TC08 FAIL: Expected rd_ptr=4, got %0d", dut.rd_ptr);
    if(empty !== 1'b1)
        $fatal(1, "TC08 FAIL: Expected empty=1, got %b", empty);
    if(full !== 1'b0)
        $fatal(1, "TC08 FAIL: Expected full=0, got %b", full);
    $display("TC08 FINAL STATUS CHECK PASS: count=%0d, wr_ptr=%0d, rd_ptr=%0d",dut.count, dut.wr_ptr, dut.rd_ptr);
    $display("TC08 FIFO WRAP-AROUND TEST PASS");

    @(negedge clk);
    rst = 1'b1;
    wr_en = 1'b0;
    rd_en = 1'b0;
    @(posedge clk);
    #1;
    @(negedge clk);
    rst = 1'b0;

    for(i=0; i < 4; i = i + 1) begin
        @(negedge clk);
        wr_en = 1'b1;
        rd_en = 1'b0;
        din = 8'h10 + i;
        @(posedge clk);
        #1;
    end
    if(dut.count !== 4)
        $fatal(1, "TC08B FAIL: Expected count=4, got %0d", dut.count);
    if(dut.wr_ptr !== 4)
        $fatal(1, "TC08B FAIL: Expected wr_ptr=4, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 0)
        $fatal(1, "TC08B FAIL: Expected rd_ptr=0, got %0d", dut.rd_ptr);

    for(i=0; i < 12; i = i + 1) begin
        @(negedge clk);
        wr_en = 1'b1;
        rd_en = 1'b1;
        din = 8'hC0 + i;
        @(posedge clk);
        #1;
        if(i < 4)begin
            if(dout !== (8'h10 + i))
                $fatal(1, "TC08B FAIL: Expected dout=%h, got %h", (8'h10 + i), dout);
        end
        else begin
            if(dout !== (8'hC0 + i - 4))
                $fatal(1, "TC08B FAIL: Expected dout=%h, got %h", (8'hC0 + i - 4), dout);
        end
        if(dut.count !== 4)
            $fatal(1, "TC08B FAIL: Expected count=4, got %0d", dut.count);
        if(dut.wr_ptr !== (4 + i + 1) % DEPTH)
            $fatal(1, "TC08B FAIL: Expected wr_ptr=%0d, got %0d", (4 + i + 1) % DEPTH, dut.wr_ptr);
        if(dut.rd_ptr !== (i + 1) % DEPTH)
            $fatal(1, "TC08B FAIL: Expected rd_ptr=%0d, got %0d", (i + 1) % DEPTH, dut.rd_ptr);
    end
    if(dut.count !== 4)
        $fatal(1, "TC08B FAIL: Expected count=4, got %0d", dut.count);
    if(dut.wr_ptr !== 0)
        $fatal(1, "TC08B FAIL: Expected wr_ptr=0, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 12)
        $fatal(1, "TC08B FAIL: Expected rd_ptr=12, got %0d", dut.rd_ptr);
    @(negedge clk);
    wr_en = 1'b0;
    rd_en = 1'b0;
    $display("TC08B SIMULTANEOUS READ/WRITE WRAP-AROUND TEST PASS: count=%0d, wr_ptr=%0d, rd_ptr=%0d", dut.count, dut.wr_ptr, dut.rd_ptr);

    //TC08C:Read Remaining 4 elements
    @(negedge clk);
    wr_en = 1'b0;
    rd_en = 1'b1;
    for(i=0; i < 4; i = i + 1) begin
        @(posedge clk);
        #1;
        if(dout !== (8'hC0 + i + 8))
            $fatal(1, "TC08C FAIL: Expected dout=%h, got %h", (8'hC0 + i +8), dout);
        $display("TC08C READ PASS: Expected dout=%h, got %h", (8'hC0 + i +8), dout);
    end
    // Final Status Check
    if(dut.count !== 0)
        $fatal(1, "TC08C FAIL: Expected count=0, got %0d", dut.count);
    if(dut.wr_ptr !== 0)
        $fatal(1, "TC08C FAIL: Expected wr_ptr=0, got %0d", dut.wr_ptr);
    if(dut.rd_ptr !== 0)
        $fatal(1, "TC08C FAIL: Expected rd_ptr=0, got %0d", dut.rd_ptr);
    if(empty !== 1'b1)
        $fatal(1, "TC08C FAIL: Expected empty=1, got %b", empty);
    if(full !== 1'b0)
        $fatal(1, "TC08C FAIL: Expected full=0, got %b", full);

    @(negedge clk);
    rd_en = 1'b0;
    $display("TC08C FINAL STATUS CHECK PASS: count=%0d, wr_ptr=%0d, rd_ptr=%0d",dut.count, dut.wr_ptr, dut.rd_ptr);
    $display("TC08C FIFO WRAP-AROUND READ TEST PASS");
    $display("ALL TESTS PASSED");
    $finish;
    end
endmodule

module tb_sync_fifo_depth1;

    localparam DATA_WIDTH = 8;
    localparam DEPTH = 1;

    // Testbench signals
    reg clk;
    reg rst;
    reg wr_en;
    reg rd_en;
    reg [DATA_WIDTH-1:0] din;

    wire [DATA_WIDTH-1:0] dout;
    wire full;
    wire empty;

    // DUT instantiation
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
    // 专门测试 DEPTH=1 的信号

    // 专门实例化 DEPTH=1 的 DUT

    // TC09 测试逻辑
    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        rst = 1'b1;
        wr_en = 1'b0;
        rd_en = 1'b0;
        din = 0;

        repeat(2)@(posedge clk);

        @(negedge clk);
        rst = 1'b0;
        #1

        if(dut.count !== 0)
            $fatal(1, "TC09 FAIL: count should be 0");

        if(dut.wr_ptr !== 0)
            $fatal(1, "TC09 FAIL: wr_ptr should be 0");

        if(dut.rd_ptr !== 0)
            $fatal(1, "TC09 FAIL: rd_ptr should be 0");

        if(empty !== 1'b1)
            $fatal(1, "TC09 FAIL: empty should be 1");

        if(full !== 1'b0)
            $fatal(1, "TC09 FAIL: full should be 0");

        @(negedge clk);
        wr_en = 1'b1;
        din = 8'hA5;

        @(posedge clk);
        #1;
        if(dut.mem[0] !== 8'hA5)
            $fatal(1, "TC09 FAIL: Memory write error");

        if(dut.count !== 1)
            $fatal(1, "TC09 FAIL: count should be 1");

        if(full !== 1'b1)
            $fatal(1, "TC09 FAIL: full should be 1");

        if(empty !== 1'b0)
            $fatal(1, "TC09 FAIL: empty should be 0");

        if(dut.wr_ptr !== 0)
            $fatal(1, "TC09 FAIL: wr_ptr should be 0");

        if(dut.rd_ptr !== 0)
            $fatal(1, "TC09 FAIL: rd_ptr should be 0");

        $display("TC09 FIFO DEPTH=1 TEST PASS: Memory write successful, count=%0d, wr_ptr=%0d, rd_ptr=%0d", dut.count, dut.wr_ptr, dut.rd_ptr);

        @(negedge clk);
        wr_en = 1'b1;
        din = 8'h5A;
        #1

        if(dut.wr_accept !== 1'b0)
            $fatal(1, "TC09 FAIL: wr_accept should be 0 when full");

        @(posedge clk);
        #1;

        if(dut.mem[0] !== 8'hA5)
            $fatal(1, "TC09 FAIL: Memory should not change when full");

        if(dut.count !== 1)
            $fatal(1, "TC09 FAIL: count should be 1");

        if(full !== 1'b1)
            $fatal(1, "TC09 FAIL: full should be 1");

        if(empty !== 1'b0)
            $fatal(1, "TC09 FAIL: empty should be 0");

        if(dut.wr_ptr !== 0)
            $fatal(1, "TC09 FAIL: wr_ptr should remain 0");

        $display("TC09 FIFO DEPTH=1 TEST PASS: Write attempt when full correctly rejected, count=%0d, wr_ptr=%0d, rd_ptr=%0d", dut.count, dut.wr_ptr, dut.rd_ptr);

        @(negedge clk);
        wr_en = 1'b0;
        rd_en = 1'b1;
        #1

        if(dut.rd_accept !== 1'b1)
            $fatal(1, "TC09 FAIL: rd_accept should be 1 when not empty");

        @(posedge clk);
        #1;

        if(dout !== 8'hA5)
            $fatal(1, "TC09 FAIL: dout should be 0xA5");
        if(dut.count !== 0)
            $fatal(1, "TC09 FAIL: count should be 0 after read");
        if(full !== 1'b0)
            $fatal(1, "TC09 FAIL: full should be 0 after read");
        if(empty !== 1'b1)
            $fatal(1, "TC09 FAIL: empty should be 1 after read");
        if(dut.rd_ptr !== 0)
            $fatal(1, "TC09 FAIL: rd_ptr should be 0 after read");

        $display("TC09 FIFO DEPTH=1 TEST PASS: Read successful, count=%0d, wr_ptr=%0d, rd_ptr=%0d", dut.count, dut.wr_ptr, dut.rd_ptr);
        $display("ALL TC09 TESTS PASSED");
        $finish;
    end
endmodule


module tb_sync_fifo_depth10;

    localparam DATA_WIDTH = 8;
    localparam DEPTH = 10;
    integer i;
    // Testbench signals
    reg clk;
    reg rst;
    reg wr_en;
    reg rd_en;
    reg [DATA_WIDTH-1:0] din;

    wire [DATA_WIDTH-1:0] dout;
    wire full;
    wire empty;

    // DUT instantiation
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


    // FIFO Invariant Checker
    task check_fifo_invariant;
        integer expected_wr_ptr;
        begin
            expected_wr_ptr = dut.rd_ptr;
            expected_wr_ptr = expected_wr_ptr + dut.count;
            expected_wr_ptr = expected_wr_ptr % DEPTH;

            // TODO: Check whether wr_ptr matches expected_wr_ptr
        if (dut.wr_ptr !== expected_wr_ptr) begin
            $fatal(1,
                "FIFO INVARIANT VIOLATION: wr_ptr=%0d, expected=%0d, rd_ptr=%0d, count=%0d",dut.wr_ptr,expected_wr_ptr,dut.rd_ptr,dut.count
            );
            end
        end
    endtask

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        rst = 1'b1;
        wr_en = 1'b0;
        rd_en = 1'b0;
        din = 0;

        repeat(2)@(posedge clk);

        @(negedge clk);
        rst = 1'b0;
        #1;
        if(dut.count !== 0)
            $fatal(1, "TC10 FAIL: count should be 0");
        if(dut.wr_ptr !== 0)
            $fatal(1, "TC10 FAIL: wr_ptr should be 0");
        if(dut.rd_ptr !== 0)
            $fatal(1, "TC10 FAIL: rd_ptr should be 0");
        if(empty !== 1'b1)
            $fatal(1, "TC10 FAIL: empty should be 1");
        if(full !== 1'b0)
            $fatal(1, "TC10 FAIL: full should be 0");

        for(i = 0; i < DEPTH; i = i + 1)begin
            @(negedge clk);
            wr_en = 1'b1;
            din = 8'hA0 + i;
            @(posedge clk);
            #1;

            check_fifo_invariant();

            if(dut.mem[i] !== (8'hA0 + i))
                $fatal(1, "TC10 FAIL: Memory write error at index %0d", i);
        end
        if(dut.count !== DEPTH)
            $fatal(1, "TC10 FAIL: count should be %0d", DEPTH);
        if(full !== 1'b1)
            $fatal(1, "TC10 FAIL: full should be 1");
        if(empty !== 1'b0)
            $fatal(1, "TC10 FAIL: empty should be 0");
        if(dut.wr_ptr !== 0)
            $fatal(1, "TC10 FAIL: wr_ptr should be 0");
        if(dut.rd_ptr !== 0)
            $fatal(1, "TC10 FAIL: rd_ptr should be 0");

        @(negedge clk);
        wr_en = 1'b1;
        din = 8'h5A;
        #1;

        if(dut.wr_accept !== 1'b0)
            $fatal(1, "TC10 FAIL: wr_accept should be 0 when full");

        @(posedge clk);
        #1;

        check_fifo_invariant();

        if(dut.mem[0] !== 8'hA0)
            $fatal(1, "TC10 FAIL: Memory should not change when full");
        if(dut.count !== DEPTH)
            $fatal(1, "TC10 FAIL: count should be %0d", DEPTH);
        if(full !== 1'b1)
            $fatal(1, "TC10 FAIL: full should be 1");
        if(empty !== 1'b0)
            $fatal(1, "TC10 FAIL: empty should be 0");
        if(dut.wr_ptr !== 0)
            $fatal(1, "TC10 FAIL: wr_ptr should remain 0");
        if(dut.rd_ptr !== 0)
            $fatal(1, "TC10 FAIL: rd_ptr should remain 0");
        $display("TC10 FIFO DEPTH=10 TEST PASS: Write attempt when full correctly rejected");

        @(negedge clk);
        wr_en = 1'b0;
        rd_en = 1'b1;
        #1;
        for(i = 0; i < DEPTH; i = i + 1)begin
            @(posedge clk);
            #1;

            check_fifo_invariant();

            if(dout !== (8'hA0 + i))
                $fatal(1, "TC10 FAIL: dout should be %h at index %0d", (8'hA0 + i), i);
            if(dut.count !== (DEPTH - i - 1))
                $fatal(1, "TC10 FAIL: count should be %0d after reading index %0d", (DEPTH - i - 1), i);
        end
        if(dut.count !== 0)
            $fatal(1, "TC10 FAIL: count should be 0 after reading all elements");
        if(full !== 1'b0)
            $fatal(1, "TC10 FAIL: full should be 0 after reading all elements");
        if(empty !== 1'b1)
            $fatal(1, "TC10 FAIL: empty should be 1 after reading all elements");
        if(dut.wr_ptr !== 0)
            $fatal(1, "TC10 FAIL: wr_ptr should be 0 after reading all elements");
        if(dut.rd_ptr !== 0)
            $fatal(1, "TC10 FAIL: rd_ptr should be 0 after reading all elements");
        $display("TC10 FIFO DEPTH=10 TEST PASS: Read all elements successfully, count=%0d, wr_ptr=%0d, rd_ptr=%0d", dut.count, dut.wr_ptr, dut.rd_ptr);

        for(i=0; i < 4; i = i + 1) begin
            @(negedge clk);

            wr_en = 1'b1;
            rd_en = 1'b0;
            din = 8'hA0 + i;

            @(posedge clk);
            #1;
        end
        if(dut.count !== 4)
            $fatal(1, "TC10 FAIL: count should be 4 after writing 4 elements");
        if(full !== 1'b0)
            $fatal(1, "TC10 FAIL: full should be 0 after writing 4 elements");
        if(empty !== 1'b0)
            $fatal(1, "TC10 FAIL: empty should be 0 after writing 4 elements");
        if(dut.wr_ptr !== 4)
            $fatal(1, "TC10 FAIL: wr_ptr should be 4 after writing 4 elements");
        if(dut.rd_ptr !== 0)
            $fatal(1, "TC10 FAIL: rd_ptr should be 0 after writing 4 elements");
        $display("TC10 FIFO DEPTH=10 TEST PASS: Wrote 4 elements successfully, count=%0d, wr_ptr=%0d, rd_ptr=%0d", dut.count, dut.wr_ptr, dut.rd_ptr);

        for(i=0; i < 12; i = i + 1) begin
            @(negedge clk);

            wr_en = 1'b1;
            rd_en = 1'b1;
            din = 8'hC0 + i;
            @(posedge clk);
            #1;

            check_fifo_invariant();

            if(i < 4)begin
                if(dout !== (8'hA0 + i))
                    $fatal(1, "TC10 FAIL: Expected dout=%h, got %h", (8'hA0 + i), dout);
            end
            else begin
                if(dout !== (8'hC0 + i - 4))
                    $fatal(1, "TC10 FAIL: Expected dout=%h, got %h", (8'hC0 + i - 4), dout);
            end
            if(dut.count !== 4)
                $fatal(1, "TC10 FAIL: Expected count=4, got %0d", dut.count);
            if(dut.wr_ptr !== (4 + i + 1) % DEPTH)
                $fatal(1, "TC10 FAIL: Expected wr_ptr=%0d, got %0d", (4 + i + 1) % DEPTH, dut.wr_ptr);
            if(dut.rd_ptr !== (i + 1) % DEPTH)
                $fatal(1, "TC10 FAIL: Expected rd_ptr=%0d, got %0d", (i + 1) % DEPTH, dut.rd_ptr);
        end
        $display("TC10 FIFO DEPTH=10 TEST PASS: Simultaneous read/write with wrap-around successful, count=%0d, wr_ptr=%0d, rd_ptr=%0d", dut.count, dut.wr_ptr, dut.rd_ptr);
        $display("ALL TC10 TESTS PASSED");
        $finish;
    end
endmodule
