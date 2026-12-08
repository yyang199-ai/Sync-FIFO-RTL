`timescale 1ns/1ps
module sync_fifo #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH = 16
)(
    input wire clk,
    input wire rst,

    input wire wr_en,
    input wire rd_en,

    input wire [DATA_WIDTH-1:0]din,
    output reg [DATA_WIDTH-1:0]dout,
    output wire full,
    output wire empty

);
    // Memory configuration
    localparam integer ADDR_WIDTH =(DEPTH <= 1) ? 1 : $clog2(DEPTH);
    localparam integer LAST_ADDR_INT = DEPTH - 1;
    localparam [ADDR_WIDTH-1:0] LAST_ADDR = LAST_ADDR_INT[ADDR_WIDTH-1:0];

    // TODO 1: Memory Array Declaration
    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    // TODO 2: Write Pointer Declaration
    reg [ADDR_WIDTH-1:0] wr_ptr;
    // Wirte Acceptance
    wire wr_accept;
    // TODO 3: Read Pointer Declaration
    reg [ADDR_WIDTH-1:0] rd_ptr;
    // Read Acceptance
    wire rd_accept;

    wire [DEPTH-1:0] wr_sel;
    integer wi;
    genvar gw;

    generate
        for(gw = 0; gw < DEPTH; gw = gw + 1 )begin: GEN_WR_SEL

            localparam [ADDR_WIDTH-1:0] THIS_WR_ADDR = gw;
            assign wr_sel[gw] = wr_accept & (wr_ptr == THIS_WR_ADDR);
        end
    endgenerate
    assign wr_accept = !rst && wr_en && !full;
    assign rd_accept = !rst && rd_en && !empty;
    // TODO 4: Occupancy Counter Declaration
    localparam integer COUNT_WIDTH = $clog2(DEPTH + 1);
    localparam integer DEPTH_INT = DEPTH;
    localparam [COUNT_WIDTH-1:0] DEPTH_COUNT = DEPTH_INT[COUNT_WIDTH-1:0];
    reg [COUNT_WIDTH-1:0] count;
    // ========================================
    // Bitwise Toggle Counter
    // ========================================

    wire wr_only;
    wire rd_only;

    wire [COUNT_WIDTH-1:0] count_toggle;

    assign wr_only = wr_accept && !rd_accept;
    assign rd_only = rd_accept && !wr_accept;

    // Bit0 : toggle on any single accepted operation
    assign count_toggle[0] = wr_only || rd_only;

    //Higher bits : carry / borrow propagation
    genvar c;
    generate
        for(c = 1; c < COUNT_WIDTH; c = c + 1) begin : GEN_COUNT_TOGGLE
            assign count_toggle[c] =
                (wr_only && &count[c-1:0]) || // carry propagation
                (rd_only && ~|count[c-1:0]);  // borrow propagation
        end
    endgenerate

    // TODO 5: Write Logic
    always @(posedge clk) begin
        for (wi = 0; wi < DEPTH; wi = wi + 1)begin
           if(wr_sel[wi])begin
                mem[wi] <= din;
           end
        end
    end

    always @(posedge clk) begin
        if(rst)begin
            wr_ptr <= 0;
        end
        else if (wr_accept)begin
            if(wr_ptr == LAST_ADDR)
                 wr_ptr <=0;
            else
                wr_ptr <= wr_ptr + 1'b1;
        end
    end


    // ========================================
    // One-Hot Read Selection
    // ========================================

    wire [DEPTH-1:0] rd_sel;

    genvar g;
    generate
        for (g = 0; g < DEPTH; g = g + 1) begin : GEN_RD_SEL

            localparam [ADDR_WIDTH-1:0] THIS_ADDR = g;

            assign rd_sel[g] = (rd_ptr == THIS_ADDR);

        end
    endgenerate

    // Combinational read data selection
    reg [DATA_WIDTH-1:0] rd_data_comb;
    integer k;

    always @* begin
        rd_data_comb = {DATA_WIDTH{1'b0}};

        for (k = 0; k < DEPTH; k = k + 1) begin
            rd_data_comb = rd_data_comb |
                        (mem[k] & {DATA_WIDTH{rd_sel[k]}});
        end
    end

    // TODO 6: Read Logic
    always @(posedge clk) begin
        if(rst)begin
            dout <= {DATA_WIDTH{1'b0}};
        end
        else if (rd_accept)begin
            dout <= rd_data_comb;
        end
    end
    always @(posedge clk) begin
        if(rst)begin
            rd_ptr <= 0;
        end
        else if (rd_accept)begin
            if (rd_ptr == LAST_ADDR) begin
                rd_ptr <= 0;
            end
            else
                rd_ptr <= rd_ptr + 1'b1;
        end
    end
    // TODO 7: Full / Empty Logic
    always @(posedge clk)begin
        if(rst)begin
            count <= {COUNT_WIDTH{1'b0}};
        end
        else begin
            count <= count ^ count_toggle;
        end
    end

        assign full = (count == DEPTH_COUNT);
        assign empty = (count == {COUNT_WIDTH{1'b0}});

endmodule
