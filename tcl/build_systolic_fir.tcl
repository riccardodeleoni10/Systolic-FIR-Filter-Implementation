# NOMI VARIABILI
set TOP_MODULE "Systolic_FIR_top"
set PART "xczu28dr-ffvg1517-2-e"
set TAPS 17
set SRC_DIR "../RTL"
set OUT_DIR "./build"
set CLK_PERIOD 4.0
file mkdir $OUTDIR

#LETTURA DEI FILE
set source_files [glob -nocomplain "$SRC_DIR/*.vhd"]
if [llength $source_files] == 0} {
    puts "ERRORE: Nessun file .vhd trovato in $SRC_DIR"
    exit 1
    }
read_vhdl -vhdl2008 $source_files

#FILE CONSTRAINT
set xdc_file "$OUT_DIR/ooc_timing.xdc"
set fp [open $xdc_file w]
puts $fp "create_clock -name clk_i -period $CLK_PERIOD \[get_ports clk_i\]"
close $fp
read $xdc_file

#SINTESI
synth_design -top $TOP -part $PART -mode out_of_contest -generic TAPS $TAPS

#IMPLEMENTAZINE
opt_design
place_design
phys_opt_design
route_design

#REPORT
report_utilization    -file "$OUT_DIR/utilization_S${TAPS}.rpt"
report_timing_summary -file "$OUT_DIR/timing_S${TAPS}.rpt"
report_power          -file "$OUT_DIR/power_S${TAPS}.rpt"
write_checkpoint -force "$OUT_DIR/cordic_S${TAPS}_routed.dcp"

# Controllo timing e calcolo Fmax
set worst_path [get_timing_paths -max_paths 1 -setup]

puts "\n========================================================"
puts " RIEPILOGO BUILD: $TOP_MODULE (TAPS=$TAPS)"
puts "========================================================"
if {[llength $worst_path] > 0} {
    set wns  [get_property SLACK $worst_path]
    set fmax [expr {1000.0 / ($CLK_PERIOD - $wns)}]
    puts [format " Target Clock : %.2f ns (%.2f MHz)" $CLK_PERIOD [expr {1000.0 / $CLK_PERIOD}]]
    puts [format " Worst Slack  : %.3f ns" $wns]
    puts [format " Fmax Stimata : %.2f MHz" $fmax]
    puts " Report salvati in: $OUT_DIR/"
    puts "========================================================\n"

    if {$wns < 0.0} {
        puts "ATTENZIONE: Timing NON rispettato (WNS negativo)!"
        exit 1
    }
} else {
    puts "ATTENZIONE: Nessun percorso timing reg2reg trovato."
    puts "========================================================\n"
}
