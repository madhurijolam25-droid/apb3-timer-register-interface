`timescale 1ns/1ps
module apb_timer (
    input  wire        PCLK,
    input  wire        PRESETn,

    // APB3 Slave Interface
    input  wire        PSEL,
    input  wire        PENABLE,
    input  wire        PWRITE,
    input  wire [31:0] PADDR,
    input  wire [31:0] PWDATA,

    output reg  [31:0] PRDATA,
    output wire        PREADY,
    output reg         PSLVERR
);

    // Register Map
    localparam ADDR_CTRL   = 32'h00;
    localparam ADDR_LOAD   = 32'h04;
    localparam ADDR_COUNT  = 32'h08;
    localparam ADDR_STATUS = 32'h0C;

    // Internal Registers
    reg [31:0] ctrl_reg;
    reg [31:0] load_reg;
    reg [31:0] count_reg;
    reg        status_reg;

    // APB transfer completion
    wire apb_access;
    assign apb_access = PSEL && PENABLE;

    // Zero-wait-state peripheral
    assign PREADY = 1'b1;

    // Write Logic
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            ctrl_reg  <= 32'b0;
            load_reg  <= 32'b0;
            count_reg <= 32'b0;
            status_reg <= 1'b0;
        end
        else if (apb_access && PWRITE && PREADY && !PSLVERR) begin
            case (PADDR)
                ADDR_CTRL: begin
                    ctrl_reg <= PWDATA;
                end

                ADDR_LOAD: begin
                    load_reg <= PWDATA;
                end

                default: begin
                    // Read-only or invalid registers
                end
            endcase
        end
    end

    // Read Logic
    always @(*) begin
        PRDATA = 32'b0;

        if (PSEL && !PWRITE) begin
            case (PADDR)
                ADDR_CTRL:   PRDATA = ctrl_reg;
                ADDR_LOAD:   PRDATA = load_reg;
                ADDR_COUNT:  PRDATA = count_reg;
                ADDR_STATUS: PRDATA = {31'b0, status_reg};

                default:     PRDATA = 32'b0;
            endcase
        end
    end

    // Error Logic
    always @(*) begin
        PSLVERR = 1'b0;

        if (apb_access && PWRITE) begin
            case (PADDR)
                ADDR_CTRL,
                ADDR_LOAD: PSLVERR = 1'b0;

                ADDR_COUNT,
                ADDR_STATUS: PSLVERR = 1'b1;

                default: PSLVERR = 1'b1;
            endcase
        end
    end

endmodule
