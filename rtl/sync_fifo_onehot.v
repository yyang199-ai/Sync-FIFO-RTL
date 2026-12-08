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

    assign wr_accept = !rst && wr_en && !full;
    assign rd_accept = !rst && rd_en && !empty;
    // TODO 4: Occupancy Counter Declaration
    localparam integer COUNT_WIDTH = $clog2(DEPTH + 1);
    localparam integer DEPTH_INT = DEPTH;
    localparam [COUNT_WIDTH-1:0] DEPTH_COUNT = DEPTH_INT[COUNT_WIDTH-1:0];
    reg [COUNT_WIDTH-1:0] count;
    // TODO 5: Write Logic
    always @(posedge clk) begin
        if (!rst && wr_accept) begin
            mem[wr_ptr] <= din;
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
            case({wr_accept, rd_accept})
                2'b00:
                count <= count;
                2'b10:
                count <= count + 1'b1;
                2'b01:
                count <= count - 1'b1;
                2'b11:
                count <= count;
                default:
                count <= count;
            endcase
        end
    end

        assign full = (count == DEPTH_COUNT);
        assign empty = (count == {COUNT_WIDTH{1'b0}});

endmodule
