# Builds an iOS 4.2 armv7 app with current Xcode clang and the linker in ../toolchain.
# make          build the .deb
# make loops    copy everything in loops/ to the phone
# make install  copy it to the phone over USB and install (needs: iproxy -s 127.0.0.1 2222:22)

TOOLCHAIN := $(abspath ../toolchain)
SDK       := $(TOOLCHAIN)/sdks/iPhoneOS4.2.6.sdk
APP       := build/root/Applications/Looper.app
DEB       := build/looper.deb
SSH       := ssh -p 2222 -o BatchMode=yes -o HostKeyAlgorithms=+ssh-rsa -o LogLevel=ERROR root@localhost

CFLAGS  := -target armv7-apple-ios4.2 -isysroot $(SDK) -Os -Wall -fno-objc-arc -Wno-deprecated-declarations
LDFLAGS := --ld-path=$(TOOLCHAIN)/bin/arm-apple-darwin11-ld -framework UIKit -framework Foundation -framework CoreGraphics -framework AudioToolbox -framework QuartzCore

.PHONY: all install loops clean

all: $(DEB)

$(DEB): $(wildcard src/*.m src/*.h) $(wildcard resources/* resources/fonts/*) Makefile
	rm -rf build
	mkdir -p $(APP) build/root/DEBIAN
	clang $(CFLAGS) $(LDFLAGS) $(wildcard src/*.m) -o $(APP)/Looper
	ldid -S $(APP)/Looper
	cp resources/Info.plist resources/*.png resources/fonts/* $(APP)/
	cp resources/control build/root/DEBIAN/
	COPYFILE_DISABLE=1 dpkg-deb --root-owner-group -Zgzip -z1 -b build/root $(DEB)

# Closes the old version too: if iOS kills it instead, its launchd job can linger and block the new one.
install: $(DEB)
	$(SSH) 'cat > /var/root/looper.deb && dpkg -i /var/root/looper.deb && rm /var/root/looper.deb && su mobile -c uicache; for job in $$(launchctl list | grep local.looper); do case $$job in UIKit*) launchctl remove "$$job";; esac; done' < $(DEB)

loops:
	COPYFILE_DISABLE=1 tar --no-xattrs --exclude .DS_Store -C loops -cf - . | $(SSH) 'mkdir -p /var/mobile/Library/Looper && tar -xf - -C /var/mobile/Library/Looper --no-same-owner'

clean:
	rm -rf build
