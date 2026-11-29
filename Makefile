PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin
ASSETDIR = $(DESTDIR)$(BINDIR)/../share/stayawake

.PHONY: install uninstall ppa ppa-sources

install:
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 755 stayawake "$(DESTDIR)$(BINDIR)/stayawake"
	./packaging/assets.sh install "$(ASSETDIR)"

uninstall:
	./packaging/assets.sh uninstall "$(ASSETDIR)"
	rm -f "$(DESTDIR)$(BINDIR)/stayawake"

ppa ppa-sources:
	./packaging/ppa.sh $@
