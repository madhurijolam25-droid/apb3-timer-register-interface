
`timescale 1ns/1ps

module apb_timer_tb;

    reg         PCLK;
    reg         PRESETn;
    reg         PSEL;
    reg         PENABLE;
    reg         PWRITE;
    reg  [31:0] PADDR;
    reg  [31:0] PWDATA;

    wire [31:0] PRDATA;
    wire        PREADY;
    wire        PSLVERR;

    reg  [31:0] read_data;
    integer     errors;

    // DUT instantiation
    apb_timer dut (
        .PCLK    (PCLK),
        .PRESETn (PRESETn),
        .PSEL    (PSEL),
        .PENABLE (PENABLE),
        .PWRITE  (PWRITE),
        .PADDR   (PADDR),
        .PWDATA  (PWDATA),
        .PRDATA  (PRDATA),
        .PREADY  (PREADY),
        .PSLVERR (PSLVERR)
    );

    // 10 ns clock period
    always #5 PCLK = ~PCLK;


    // --------------------------------
    // APB WRITE TASK
    // --------------------------------
    task apb_write;
        input [31:0] addr;
        input [31:0] data;

        begin
            // SETUP phase
            @(negedge PCLK);
            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b1;
            PADDR   = addr;
            PWDATA  = data;

            // ACCESS phase
            @(negedge PCLK);
            PENABLE = 1'b1;

            // Transfer completion
            @(posedge PCLK);
            #1;

            if (PREADY !== 1'b1) begin
                $display("ERROR: APB write not ready");
                errors = errors + 1;
            end

            if (PSLVERR === 1'b1) begin
                $display("WRITE ERROR at address %h", addr);
            end
            else begin
                $display("WRITE addr=%h data=%h", addr, data);
            end

            // Return to IDLE
            @(negedge PCLK);
            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = 32'b0;
            PWDATA  = 32'b0;
        end
    endtask


    // --------------------------------
    // APB READ TASK
    // --------------------------------
    task apb_read;
        input  [31:0] addr;
        output [31:0] data;

        begin
            data = 32'b0;

            // SETUP phase
            @(negedge PCLK);
            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = addr;
            PWDATA  = 32'b0;

            // ACCESS phase
            @(negedge PCLK);
            PENABLE = 1'b1;

            // Sample read response during ACCESS
            #1;

            if (PREADY !== 1'b1) begin
                $display("ERROR: APB read not ready");
                errors = errors + 1;
            end

            if (PSLVERR === 1'b1) begin
                $display("READ ERROR at address %h", addr);
                errors = errors + 1;
            end
            else begin
                data = PRDATA;
                $display("READ addr=%h data=%h", addr, data);
            end

            // Complete transfer
            @(posedge PCLK);
            @(negedge PCLK);

            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = 32'b0;
        end
    endtask


    // --------------------------------
    // TESTBENCH
    // --------------------------------
    initial begin

        PCLK    = 1'b0;
        PRESETn = 1'b0;
        PSEL    = 1'b0;
        PENABLE = 1'b0;
        PWRITE  = 1'b0;
        PADDR   = 32'b0;
        PWDATA  = 32'b0;

        read_data = 32'b0;
        errors    = 0;

        $dumpfile("sim/waveform.vcd");
        $dumpvars(0, apb_timer_tb);

        // Reset
        repeat (2) @(posedge PCLK);
        @(negedge PCLK);
        PRESETn = 1'b1;

        // TEST 1: LOAD register write/readback
        apb_write(32'h04, 32'h12345678);
        apb_read(32'h04, read_data);

        if (read_data === 32'h12345678) begin
            $display("TEST 1 PASS: LOAD readback");
        end
        else begin
            $display("TEST 1 FAIL: LOAD readback");
            errors = errors + 1;
        end

        // TEST 2: CTRL register write/readback
        apb_write(32'h00, 32'h00000001);
        apb_read(32'h00, read_data);

        if (read_data === 32'h00000001) begin
            $display("TEST 2 PASS: CTRL readback");
        end
        else begin
            $display("TEST 2 FAIL: CTRL readback");
            errors = errors + 1;
        end

        // TEST 3: Write to read-only COUNT register
        apb_write(32'h08, 32'hFFFFFFFF);

        // TEST 4: Invalid address access
        apb_write(32'h20, 32'hAAAAAAAA);

        // TEST 5: Reset register values
        @(negedge PCLK);
        PRESETn = 1'b0;

        repeat (2) @(posedge PCLK);
        @(negedge PCLK);
        PRESETn = 1'b1;

        apb_read(32'h04, read_data);

        if (read_data === 32'b0) begin
            $display("TEST 3 PASS: Reset clears LOAD");
        end
        else begin
            $display("TEST 3 FAIL: Reset clears LOAD");
            errors = errors + 1;
        end

        // Final result
        if (errors == 0)
            $display("\nALL TESTS PASSED");
        else
            $display("\nTESTBENCH FAILED: %0d errors", errors);

        $finish;
    end

endmodule
