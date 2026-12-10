// SPDX-License-Identifier: GPL-3.0-or-later
// Active-high NES serial bit order: A B Select Start Up Down Left Right.
// B+direction becomes C, with analog and B suppressed for that chord.
// Select+Start opens the menu and suppresses game inputs.
module arcade_controls(
 input [7:0] buttons,
 input menu_active,
 output a,b,z,start,
 output [3:0] c_buttons, // right,left,down,up
 output signed [7:0] analog_h,analog_v,
 output menu_request
);
 wire chord = buttons[1] && |buttons[7:4];
 assign menu_request=buttons[2] && buttons[3];
 wire enabled=!(menu_active || menu_request);
 assign a=enabled && buttons[0];
 assign b=enabled && buttons[1] && !chord;
 assign z=enabled && buttons[2];
 assign start=enabled && buttons[3];
 assign c_buttons=enabled && chord ? buttons[7:4] : 4'b0;
 // The upstream Gamepad module negates V; its input has DOWN positive.
 assign analog_h=!enabled || chord || (buttons[7]==buttons[6]) ? 8'sd0 :
                  buttons[7] ? 8'sd80 : -8'sd80;
 assign analog_v=!enabled || chord || (buttons[5]==buttons[4]) ? 8'sd0 :
                  buttons[5] ? 8'sd80 : -8'sd80;
endmodule
