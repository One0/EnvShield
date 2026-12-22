PREFIX ?= /usr/local
BINDIR := $(PREFIX)/bin

.PHONY: build release test app install uninstall clean

build:
	swift build

release:
	swift build -c release

test:
	swift test

app:
	swift run EnvShieldApp

install: release
	install -d $(BINDIR)
	install -m 755 .build/release/envshield $(BINDIR)/envshield
	@echo "Installed envshield to $(BINDIR)/envshield"

uninstall:
	rm -f $(BINDIR)/envshield
	@echo "Removed $(BINDIR)/envshield"

clean:
	swift package clean
