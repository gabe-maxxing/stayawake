PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin
SOUNDDIR = $(DESTDIR)$(BINDIR)/../share/stayawake

.PHONY: install uninstall

install:
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 755 stayawake "$(DESTDIR)$(BINDIR)/stayawake"

	@if test -f docs/sounds/whitney.wav; then \
		install -d "$(SOUNDDIR)" && install -m 644 docs/sounds/whitney.wav "$(SOUNDDIR)/whitney.wav"; \
	fi

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/stayawake" "$(SOUNDDIR)/whitney.wav"
