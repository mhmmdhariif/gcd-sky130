// gcd_core.sv — Binary GCD (Stein), satu langkah per siklus clock
module gcd_core #(
    parameter int WIDTH = 16
) (
    input  logic             clk,
    input  logic             rst_n,   // reset asinkron aktif-rendah
    input  logic             start,
    input  logic [WIDTH-1:0] a_in,
    input  logic [WIDTH-1:0] b_in,
    output logic             busy,
    output logic             done,
    output logic [WIDTH-1:0] result
);
    localparam int KW = $clog2(WIDTH) + 1;  // lebar counter k

    typedef enum logic [2:0] {
        S_IDLE, S_INIT, S_SHIFT, S_ODD_A, S_REDUCE, S_RESTORE, S_DONE
    } state_t;

    state_t           state, state_n;
    logic [WIDTH-1:0] x, x_n, y, y_n, res_n;
    logic [KW-1:0]    k, k_n;

    // ---------- register (sekuensial) ----------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state  <= S_IDLE;
            x      <= '0;
            y      <= '0;
            k      <= '0;
            result <= '0;
        end else begin
            state  <= state_n;
            x      <= x_n;
            y      <= y_n;
            k      <= k_n;
            result <= res_n;
        end
    end

    // ---------- next-state & datapath (kombinasional) ----------
    always_comb begin
        // nilai default: semua register menahan nilainya -> tidak ada latch
        state_n = state;
        x_n     = x;
        y_n     = y;
        k_n     = k;
        res_n   = result;

        case (state)
            S_IDLE: begin
                if (start) begin
                    x_n     = a_in;
                    y_n     = b_in;
                    k_n     = '0;
                    state_n = S_INIT;
                end
            end

            S_INIT: begin
                if (x == '0) begin
                    res_n   = y;          // gcd(0, b) = b
                    state_n = S_DONE;
                end else if (y == '0) begin
                    res_n   = x;          // gcd(a, 0) = a
                    state_n = S_DONE;
                end else begin
                    state_n = S_SHIFT;
                end
            end

            S_SHIFT: begin            // buang faktor 2 bersama
                if (!x[0] && !y[0]) begin
                    x_n = x >> 1;
                    y_n = y >> 1;
                    k_n = k + {{(KW-1){1'b0}}, 1'b1};
                end else begin
                    state_n = S_ODD_A;
                end
            end

            S_ODD_A: begin            // jadikan x ganjil
                if (!x[0]) x_n = x >> 1;
                else       state_n = S_REDUCE;
            end

            S_REDUCE: begin           // x selalu ganjil di sini
                if (y == '0) begin
                    state_n = S_RESTORE;
                end else if (!y[0]) begin
                    y_n = y >> 1;
                end else if (x > y) begin
                    x_n = y;              // tukar, lalu kurangi
                    y_n = x - y;
                end else begin
                    y_n = y - x;
                end
            end

            S_RESTORE: begin          // kembalikan faktor 2
                res_n   = x << k;
                state_n = S_DONE;
            end

            S_DONE:  state_n = S_IDLE;
            default: state_n = S_IDLE;
        endcase
    end

    assign busy = (state != S_IDLE) && (state != S_DONE);
    assign done = (state == S_DONE);
endmodule
