APP      := build/TokenMonitor.app
DEST     := $(HOME)/Applications/TokenMonitor.app
DMG      := build/TokenMonitor.dmg
ARCHS    := --arch arm64 --arch x86_64
VERSION  := $(shell /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)
# The Command Line Tools ship the swift-testing macro plugin in a subfolder
# that `swift test` does not find on its own.
TESTING_PLUGINS := $(shell dirname "$$(xcrun -f swift)")/../lib/swift/host/plugins/testing

.PHONY: test build app install run dmg release clean

test:
	swift test -Xswiftc -plugin-path -Xswiftc $(TESTING_PLUGINS)

build:
	swift build -c release $(ARCHS)

app: build
	rm -rf build/TokenMonitor.app
	mkdir -p $(APP)/Contents/MacOS
	cp "$$(swift build -c release $(ARCHS) --show-bin-path)/TokenMonitor" $(APP)/Contents/MacOS/TokenMonitor
	cp Resources/Info.plist $(APP)/Contents/Info.plist
	codesign --force --sign - $(APP)

install: app
	-pkill -x TokenMonitor
	mkdir -p $(HOME)/Applications
	rm -rf $(HOME)/Applications/TokenMonitor.app
	cp -R $(APP) $(DEST)

run: install
	open $(DEST)

# Drag-to-Applications disk image.
dmg: app
	rm -rf build/dmg build/TokenMonitor.dmg
	mkdir -p build/dmg
	cp -R $(APP) build/dmg/
	ln -s /Applications build/dmg/Applications
	hdiutil create -volname "Token Monitor" -srcfolder build/dmg -ov -format UDZO $(DMG)

# Publishes the DMG as a GitHub Release tagged v<CFBundleShortVersionString>.
release: test dmg
	gh release create v$(VERSION) $(DMG) --title "Token Monitor $(VERSION)" --generate-notes

clean:
	rm -rf build .build
