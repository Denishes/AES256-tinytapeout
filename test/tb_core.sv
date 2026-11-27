`timescale 1ns/1ps
module tb_core;
    parameter N = 130;
    reg clk=0, rst=1, start=0;
    always #5 clk=~clk;
    reg [127:0] Data_in=0;
    reg [255:0] key_in=0;
    wire [127:0] cipher_out;
    wire done;
    reg [383:0] frames [0:N-1];
    reg [127:0] expected [0:N-1];
    reg [127:0] held;
    integer v, c, phase;
    AES_Encryption dut(.*);
    task tick;
        begin @(posedge clk); #1; end
    endtask
    task launch(input integer index);
        begin
            @(negedge clk);
            {key_in, Data_in}=frames[index]; start=1;
            tick();
            if (done !== 0) $fatal(1, "done at capture");
        end
    endtask
    initial begin
        $readmemh("core_frames.hex", frames);
        $readmemh("core_expected.hex", expected);
        tick(); @(negedge clk); rst=0;
        repeat(20) begin tick(); if(done !== 0) $fatal(1,"auto-start while idle"); end
        for(v=0; v<N; v=v+1) begin
            held=cipher_out;
            launch(v);
            // Changes on inputs and start while busy must be ignored.
            @(negedge clk); key_in=~key_in; Data_in=~Data_in;
            for(c=1; c<=14; c=c+1) begin
                tick();
                if(c<14) begin
                    if(done !== 0 || cipher_out !== held) $fatal(1,"early output/done");
                end else if(done !== 1 || cipher_out !== expected[v])
                    $fatal(1,"core vector %0d got %032x expected %032x",v,cipher_out,expected[v]);
            end
            @(negedge clk); start=0;
            repeat(3) begin
                tick();
                if(done !== 0 || cipher_out !== expected[v]) $fatal(1,"output retention/done pulse");
            end
        end
        // Continuous start: minimum interval is fifteen clock periods.
        launch(0);
        repeat(14) tick();
        if(done !== 1 || cipher_out !== expected[0]) $fatal(1,"continuous first");
        tick();
        if(done !== 0) $fatal(1,"II capture");
        repeat(13) begin tick(); if(done !== 0) $fatal(1,"II early done"); end
        tick();
        if(done !== 1 || cipher_out !== expected[0]) $fatal(1,"II must be 15");
        @(negedge clk); start=0;
        // Reset before every round, including the final round.
        for(phase=0; phase<14; phase=phase+1) begin
            launch(0);
            @(negedge clk); start=0;
            repeat(phase) tick();
            @(negedge clk); rst=1;
            tick();
            if(done !== 0 || cipher_out !== 0) $fatal(1,"reset output");
            @(negedge clk); rst=0;
            repeat(16) begin tick(); if(done !== 0) $fatal(1,"completion after abort"); end
            launch(1);
            @(negedge clk); start=0;
            repeat(14) tick();
            if(done !== 1 || cipher_out !== expected[1]) $fatal(1,"restart after reset");
        end
        $display("PASS: %0d core vectors, latency 14, II 15, input capture, reset at every round",N);
        $finish;
    end
    initial begin #1000000; $fatal(1,"core watchdog"); end
endmodule
