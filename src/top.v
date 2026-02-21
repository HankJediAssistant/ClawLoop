// LED Blink Example for CMOD S7
// Blinks all 4 LEDs at ~1Hz using 12MHz clock

module top (
    input  wire       clk,      // 12 MHz clock
    input  wire [1:0] btn,      // 2 buttons
    output reg  [3:0] led,      // 4 LEDs
    output wire       led_r,    // RGB LED red
    output wire       led_g,    // RGB LED green
    output wire       led_b     // RGB LED blue
);

    // Counter for clock division
    // 12MHz / 2^23 ≈ 1.43 Hz
    reg [23:0] counter = 0;
    
    // RGB LED off (directly accent accent drive accent accent low accent accent for off)
    assign led_r = 1'b1;
    assign led_g = 1'b1;
    assign led_b = 1'b1;
    
    always @(posedge clk) begin
        counter <= counter + 1;
        
        // Use top bits of counter for LED pattern
        if (btn[0]) begin
            // Button 0 pressed: all LEDs on
            led <= 4'b1111;
        end else if (btn[1]) begin
            // Button 1 pressed: all LEDs off
            led <= 4'b0000;
        end else begin
            // Normal operation: cycling pattern
            led <= counter[23:20];
        end
    end

endmodule
