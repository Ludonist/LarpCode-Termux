# LarpCode-termux — build targets
#
#   make transplant VER=1.1.1        full pipeline: fetch source -> graft -> verify
#                                    (execve gate runs on aarch64 hosts and is
#                                    auto-skipped with an honest note elsewhere)
#   make predict VER=1.1.1           dry-run feasibility gate (no downloads)
#   make verify VER=1.1.1            structural ELF verification of the revived product
#   make dist VER=1.1.1              stage dist/ release assets + SHA256SUMS
#   make clean

VER ?= 1.1.1
SRC ?=
PY ?= python3

ART := artifacts/transplant/$(VER)
REVIVED := $(ART)/larpcode-native-revived

.PHONY: help predict transplant verify dist clean

help:
	@sed -n '1,12p' Makefile | sed 's/^# \{0,1\}//'

predict:
	$(PY) tools/transplant/transplant.py predict --ver $(VER) \
	  $(if $(SRC),--tgz $(SRC),)

transplant:
ifndef SRC
	@SRC_OUT="$(shell bash scripts/fetch-source.sh $(VER) 2>/dev/null | tail -1)"; \
	if [ -z "$$SRC_OUT" ]; then echo "make: fetch-source failed"; exit 1; fi; \
	$(MAKE) transplant VER=$(VER) SRC="$$SRC_OUT"
else
	$(PY) tools/transplant/transplant.py all --ver $(VER) --src $(SRC)
	bash scripts/verify-artifact.sh $(VER) $(REVIVED)
endif

verify:
	bash scripts/verify-artifact.sh $(VER) $(REVIVED)

dist:
	bash scripts/make-dist.sh $(VER)

clean:
	rm -rf artifacts dist
