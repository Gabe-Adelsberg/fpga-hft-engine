`timescale 1ns/1ps

module smoke_test;

    logic clk = 0;
    logic [7:0] count = 0;

    always #5 clk = ~clk;

    always @(posedge clk)
        count <= count + 1;

    initial begin
        $dumpfile("sim/smoke_test.vcd");
        $dumpvars(0, smoke_test);

        #100;

        if (count == 10)
            $display("PASS: Simulation working!");
        else
            $fatal(1, "Simulation failed");

        $finish;
    end

endmodule