"""Reproducible SW0 HDMI routing and pre-mute PCM tap for SNESTang."""
def patch_hdmi(s):
    s=s.replace('input resetn,','input resetn,\n    input hdmi_select,output [15:0] pcm_l,pcm_r,',1)
    s=s.replace('.audio_sample_word(audio_sample_word)', '.audio_sample_word(hdmi_sample_word)')
    s=s.replace('reg [$clog2(AUDIO_DELAY)-1:0] audio_divider;', 'reg [$clog2(AUDIO_DELAY)-1:0] audio_divider=0;').replace('reg clk_audio;', 'reg clk_audio=0;')
    s=s.replace('''        if (resetn) begin
            audio_rinc''','''        if (!resetn) begin
            audio_divider<=0;clk_audio<=0;audio_rinc<=0;
            audio_sample_word[0]<=0;audio_sample_word[1]<=0;
        end else begin
            audio_rinc''',1)
    s=s.replace('    // Audio sample FIFO','''// SW0 affects only the HDMI packet samples, not the console/audio pacing.
(* ASYNC_REG="TRUE" *) reg [1:0] hdmi_sync=0;
always @(posedge clk_pixel) if(!resetn)hdmi_sync<=0;else hdmi_sync<={hdmi_sync[0],hdmi_select};
wire [15:0] hdmi_sample_word [1:0];
assign hdmi_sample_word[0]=hdmi_sync[1]?audio_sample_word[0]:16'b0;
assign hdmi_sample_word[1]=hdmi_sync[1]?audio_sample_word[1]:16'b0;
assign pcm_l=audio_sample_word[0];
assign pcm_r=audio_sample_word[1];

    // Audio sample FIFO''',1)
    s=s.replace('clk_audio = ~clk_audio', 'clk_audio <= ~clk_audio')
    s=s.replace('if (!clk_audio && !audio_empty)', 'if (clk_audio && !audio_empty)')
    s=s.replace('// output audio sample on posedge clk_audio', '// Update PCM on the falling edge, before HDMI samples the next rising edge.')
    s=s.replace('reg clk_audio=0;', 'reg clk_audio=0;\n    reg hdmi_enabled=0;')
    s=s.replace('audio_divider<=0;clk_audio<=0;audio_rinc<=0;', 'audio_divider<=0;clk_audio<=0;audio_rinc<=0;hdmi_enabled<=0;')
    s=s.replace('if (clk_audio && !audio_empty) begin', 'if (clk_audio) hdmi_enabled<=hdmi_sync[1];\n                if (clk_audio && !audio_empty) begin')
    s=s.replace('=hdmi_sync[1]?audio_sample_word', '=hdmi_enabled?audio_sample_word')
    declaration='(* ASYNC_REG="TRUE" *) reg [1:0] hdmi_sync=0;'
    s=s.replace(declaration+'\n','')
    s=s.replace('reg hdmi_enabled=0;',declaration+'\n    reg hdmi_enabled=0;')
    return s
