############################################################
# General purpose GNU Makefile for compilation of test specs
#
# See: https://www.gnu.org/software/make/manual/html_node/Text-Functions.html
#      https://www.gnu.org/software/make/manual/html_node/Wildcard-Function.html
#      https://www.gnu.org/software/make/manual/html_node/Simple-Assignment.html

# Directory, where you stored the test specifications
SPEC_DIR   := Specs

# Directory, whereto generate the bash scripts
SCRIPT_DIR := Scripts

# Source files
SOURCES := $(wildcard $(SPEC_DIR)/*.tspec)

# The target files: the are derived from the source files
TARGETS := $(patsubst $(SPEC_DIR)/%.tspec,$(SCRIPT_DIR)/%.sh,$(SOURCES))

#################################################
# There is no need to edit below this line
#################################################

#### Fixed variable definitions
# The binary GenerateCodeForBash should be on your search path
SPECC = GenerateCodeForBash
RM_DIR = rm -rf
MKDIR = mkdir -p
SHELL = /bin/bash

# All targets
all: $(SCRIPT_DIR) $(TARGETS)

$(SCRIPT_DIR)/%.sh: $(SPEC_DIR)/%.tspec
	$(SPECC) -f $< > $@
	chmod a+x $@

$(SCRIPT_DIR):
	$(MKDIR) $(SCRIPT_DIR)

.PHONY: clean
clean :
	$(RM_DIR) $(SCRIPT_DIR)

show_sources:
	@echo
	@echo $(SOURCES)

show_targets:
	@echo
	@echo $(TARGETS)

