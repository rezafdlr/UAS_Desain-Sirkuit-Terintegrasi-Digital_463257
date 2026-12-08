export PROJECT_NAME = soc_picorv32
export TOP_LEVEL_PROJECT = top_$(PROJECT_NAME)
export DIR_BUILD = build
export DIR_BUILD_PROJECT = $(DIR_BUILD)_$(PROJECT_NAME)

export DIR_SIM = ../../sim
export DIR_RTL = ../../rtl
export DIR_TCL = ../../tcl
export DIR_TB = ../../tb
export DIR_CONS = ../../cons
export DIR_XDC = $(DIR_CONS)/xdc
export DIR_PCF = $(DIR_CONS)/pcf
export DIR_BITSTREAM = bitstream

export BOARD = icesugarv15
export PCF_FILENAME = $(TOP_LEVEL_PROJECT)_$(BOARD).pcf
export BITSTREAM_FILENAME = $(TOP_LEVEL_PROJECT).bit

.PHONY: all syn sim pnr bit prog clean cleanall

all: syn pnr bit

syn:
	if not exist $(DIR_BUILD) mkdir $(DIR_BUILD)
	cd $(DIR_BUILD) && if not exist $(DIR_BUILD_PROJECT) mkdir $(DIR_BUILD_PROJECT)
	@echo Synthesized using Yosys
	cd $(DIR_BUILD) && \
	cd $(DIR_BUILD_PROJECT) && \
	yosys -m slang -p "tcl $(DIR_TCL)/$(PROJECT_NAME)/build-yosys.tcl"

sim:
	if not exist $(DIR_BUILD) mkdir $(DIR_BUILD)
	cd $(DIR_BUILD) && if not exist $(DIR_BUILD_PROJECT) mkdir $(DIR_BUILD_PROJECT)
	cd $(DIR_BUILD) && \
	cd $(DIR_BUILD_PROJECT) && \
	yosys -m slang -p "read_slang \
		$(DIR_RTL)/$(PROJECT_NAME)/interfaces/if_axi4_lite.sv \
		$(DIR_RTL)/$(PROJECT_NAME)/wrapper/picorv32_axi_wrapper.sv \
		$(DIR_RTL)/$(PROJECT_NAME)/wrapper/axi4_lite_interconnect_m1s4_wrapper.sv \
		$(DIR_RTL)/$(PROJECT_NAME)/wrapper/axi4_lite_gpio_wrapper.sv \
		$(DIR_RTL)/$(PROJECT_NAME)/wrapper/axi4_lite_rom_wrapper.sv \
		$(DIR_RTL)/$(PROJECT_NAME)/wrapper/axi4_lite_ram_wrapper.sv \
		$(DIR_RTL)/$(PROJECT_NAME)/wrapper/axi_tm1638_wrapper.sv \
		$(DIR_RTL)/$(PROJECT_NAME)/top_soc_picorv32.sv \
		$(DIR_RTL)/$(PROJECT_NAME)/picorv32/picorv32.v \
		$(DIR_RTL)/$(PROJECT_NAME)/picorv32/picorv32_axi.v \
		$(DIR_RTL)/$(PROJECT_NAME)/picorv32/picorv32_axi_adapter.v \
		$(DIR_RTL)/$(PROJECT_NAME)/picorv32/picorv32_pcpi_div.v \
		$(DIR_RTL)/$(PROJECT_NAME)/picorv32/picorv32_pcpi_fastmul.v \
		$(DIR_RTL)/$(PROJECT_NAME)/picorv32/picorv32_pcpi_mul.v \
		$(DIR_RTL)/$(PROJECT_NAME)/interconnect/axi4_lite_interconnect_m1s4.v \
		$(DIR_RTL)/$(PROJECT_NAME)/peripherals/axi4_lite_gpio.v \
		$(DIR_RTL)/$(PROJECT_NAME)/peripherals/axi4_lite_rom.v \
		$(DIR_RTL)/$(PROJECT_NAME)/peripherals/axi4_lite_ram.v \
		$(DIR_RTL)/$(PROJECT_NAME)/peripherals/axi_tm1638.v; \
		hierarchy -top $(TOP_LEVEL_PROJECT); \
		proc; \
		bwmuxmap; \
		write_verilog -noattr $(TOP_LEVEL_PROJECT)_flat.v" && \
	iverilog -o $(TOP_LEVEL_PROJECT)_sim.vvp \
		$(DIR_TB)/$(PROJECT_NAME)/$(TOP_LEVEL_PROJECT)_tb.v \
		$(TOP_LEVEL_PROJECT)_flat.v && \
	vvp $(TOP_LEVEL_PROJECT)_sim.vvp
pnr:
	cd $(DIR_BUILD) && \
	cd $(DIR_BUILD_PROJECT) && \
	nextpnr-ice40 \
		--up5k \
		--package sg48 \
		--json $(TOP_LEVEL_PROJECT)_netlist.json \
		--pcf $(DIR_PCF)/$(PCF_FILENAME) \
		--asc $(TOP_LEVEL_PROJECT).asc

bit:
	cd $(DIR_BUILD) && \
	cd $(DIR_BUILD_PROJECT) && \
	(if not exist $(DIR_BITSTREAM) mkdir $(DIR_BITSTREAM)) && \
	icepack $(TOP_LEVEL_PROJECT).asc $(DIR_BITSTREAM)/$(BITSTREAM_FILENAME)

prog:
	icesprog $(DIR_BUILD)/$(DIR_BUILD_PROJECT)/$(DIR_BITSTREAM)/$(BITSTREAM_FILENAME)

clean:
	@echo deleting build_sos
	cd $(DIR_BUILD) && \
	if exist $(DIR_BUILD_PROJECT) rmdir $(DIR_BUILD_PROJECT) /S /Q

cleanall:
	@echo deleting all build directories
	if exist $(DIR_BUILD) rmdir $(DIR_BUILD) /S /Q