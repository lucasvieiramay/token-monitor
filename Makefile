APP      := build/UsageWidget.app
DEST     := $(HOME)/Applications/UsageWidget.app
# As Command Line Tools trazem o plugin de macros do swift-testing numa subpasta
# que o `swift test` não encontra sozinho.
TESTING_PLUGINS := $(shell dirname "$$(xcrun -f swift)")/../lib/swift/host/plugins/testing

.PHONY: test build app install run clean

test:
	swift test -Xswiftc -plugin-path -Xswiftc $(TESTING_PLUGINS)

build:
	swift build -c release

app: build
	rm -rf build/UsageWidget.app
	mkdir -p $(APP)/Contents/MacOS
	cp "$$(swift build -c release --show-bin-path)/UsageWidget" $(APP)/Contents/MacOS/UsageWidget
	cp Resources/Info.plist $(APP)/Contents/Info.plist
	codesign --force --sign - $(APP)

install: app
	-pkill -x UsageWidget
	mkdir -p $(HOME)/Applications
	rm -rf $(HOME)/Applications/UsageWidget.app
	cp -R $(APP) $(DEST)

run: install
	open $(DEST)

clean:
	rm -rf build .build
