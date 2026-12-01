APP      := build/TokenMonitor.app
DEST     := $(HOME)/Applications/TokenMonitor.app
# As Command Line Tools trazem o plugin de macros do swift-testing numa subpasta
# que o `swift test` não encontra sozinho.
TESTING_PLUGINS := $(shell dirname "$$(xcrun -f swift)")/../lib/swift/host/plugins/testing

.PHONY: test build app install run clean

test:
	swift test -Xswiftc -plugin-path -Xswiftc $(TESTING_PLUGINS)

build:
	swift build -c release

app: build
	rm -rf build/TokenMonitor.app
	mkdir -p $(APP)/Contents/MacOS
	cp "$$(swift build -c release --show-bin-path)/TokenMonitor" $(APP)/Contents/MacOS/TokenMonitor
	cp Resources/Info.plist $(APP)/Contents/Info.plist
	codesign --force --sign - $(APP)

install: app
	-pkill -x TokenMonitor
	mkdir -p $(HOME)/Applications
	rm -rf $(HOME)/Applications/TokenMonitor.app
	cp -R $(APP) $(DEST)

run: install
	open $(DEST)

clean:
	rm -rf build .build
