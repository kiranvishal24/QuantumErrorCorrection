# Baseline 100 MHz clock constraint for ZCU102 PL core synthesis (Phase 4)
create_clock -period 10.000 -name s_axi_aclk [get_ports s_axi_aclk]
