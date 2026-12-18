# Phase 8: 150 MHz clock constraint for ZCU102 PL core synthesis
create_clock -period 6.667 -name s_axi_aclk [get_ports s_axi_aclk]
