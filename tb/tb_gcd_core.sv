`timescale 1ns/1ps
module tb_gcd_core;
    localparam int WIDTH   = 16;
    localparam int N       = 1024;
    localparam int TIMEOUT = 4*WIDTH + 16;   // batas siklus per perhitungan

    logic             clk = 1'b0, rst_n = 1'b0, start = 1'b0;
    logic [WIDTH-1:0] a_in = '0, b_in = '0;
    logic             busy, done;
    logic [WIDTH-1:0] result, expected;
    logic [3*WIDTH-1:0] vec [0:N-1];

    int errors = 0, cyc = 0, max_cyc = 0;

    gcd_core #(.WIDTH(WIDTH)) dut (
        .clk(clk), .rst_n(rst_n), .start(start),
        .a_in(a_in), .b_in(b_in),
        .busy(busy), .done(done), .result(result)
    );

    always #10 clk = ~clk;                  // 50 MHz, sama dengan target ASIC

    // ---------- coverage FSM sederhana ----------
    logic [2:0] st, st_prev;
    assign st = dut.state;
    int unsigned st_hit [0:6];
    int unsigned tr_hit [0:6][0:6];
    initial begin
        for (int i = 0; i < 7; i++) begin
            st_hit[i] = 0;
            for (int j = 0; j < 7; j++) tr_hit[i][j] = 0;
        end
        st_prev = 3'd0;
    end
    always @(posedge clk) if (rst_n) begin
        st_hit[st]++;
        tr_hit[st_prev][st]++;
        st_prev <= st;
    end

    // ---------- stimulus + pengecekan ----------
    initial begin
        $dumpfile("tb_gcd_core.vcd");
        $dumpvars(0, tb_gcd_core);
        $readmemh("vectors.hex", vec);

        repeat (3) @(negedge clk);
        rst_n = 1'b1;

        for (int i = 0; i < N; i++) begin
            @(negedge clk);
            a_in     = vec[i][3*WIDTH-1 -: WIDTH];
            b_in     = vec[i][2*WIDTH-1 -: WIDTH];
            expected = vec[i][WIDTH-1:0];
            start    = 1'b1;
            @(negedge clk);
            start = 1'b0;

            cyc = 1;
            while (!done && cyc < TIMEOUT) begin
                @(negedge clk);
                cyc++;
            end
            if (cyc > max_cyc) max_cyc = cyc;

            if (!done) begin
                errors++;
                $display("TIMEOUT  gcd(%0d, %0d)", a_in, b_in);
            end else if (result !== expected) begin
                errors++;
                $display("MISMATCH gcd(%0d, %0d): dut=%0d, model=%0d",
                         a_in, b_in, result, expected);
            end
        end

        $display("----------------------------------------");
        $display("Vektor diuji     : %0d", N);
        $display("Siklus maksimum  : %0d", max_cyc);
        $display("Kunjungan state  : IDLE=%0d INIT=%0d SHIFT=%0d ODD_A=%0d REDUCE=%0d RESTORE=%0d DONE=%0d",
                 st_hit[0], st_hit[1], st_hit[2], st_hit[3], st_hit[4], st_hit[5], st_hit[6]);
        $display("Transisi INIT->DONE=%0d  INIT->SHIFT=%0d  REDUCE->RESTORE=%0d",
                 tr_hit[1][6], tr_hit[1][2], tr_hit[4][5]);
        if (errors == 0) $display("PASS: semua %0d vektor cocok dengan golden model", N);
        else             $display("FAIL: %0d vektor salah", errors);
        $finish;
    end
endmodule