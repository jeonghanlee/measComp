# Read-only check of the analog input error lines on a real E-1608. Set MEASCOMP to the top directory of the
# build under test and UNIQUE_ID to the address of the unit in the environment. No output record is loaded.
dbLoadDatabase "$(MEASCOMP)/dbd/measCompApp.dbd"
measCompApp_registerRecordDeviceDriver pdbbase
MultiFunctionConfig("E1608", "$(UNIQUE_ID)", 1, 1)
dbLoadRecords("$(MEASCOMP)/db/measCompDevice.template", "P=E1608T:,PORT=E1608")
dbLoadTemplate("$(CHECK_DIR)/check.substitutions")
iocInit
