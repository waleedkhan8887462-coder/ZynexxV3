# Static ZynexxV3 iOS app (Apple Xcode / ld, universal arm64 + arm64e).
SDK = $(shell xcrun --sdk iphoneos --show-sdk-path)
SOURCES = App/main.m App/AppDelegate.m ZynexxStart.m \
          Login.mm Panel.mm ThemeManager.mm Gestures.mm \
          DadaAuth.mm Maintenance.mm

.PHONY: all package clean

all package:
	mkdir -p build Payload/ZynexxV3.app output
	xcrun clang++ \
		-arch arm64 -arch arm64e \
		-miphoneos-version-min=14.5 \
		-isysroot "$(SDK)" \
		-I . -I App \
		-fobjc-arc -O2 \
		-framework UIKit -framework Foundation \
		-framework QuartzCore -framework CoreGraphics \
		$(SOURCES) -o build/ZynexxV3
	ldid -S build/ZynexxV3
	cp build/ZynexxV3 Payload/ZynexxV3.app/ZynexxV3
	cp App/Info.plist Payload/ZynexxV3.app/Info.plist
	cp App/AppIcon*.png Payload/ZynexxV3.app/
	zip -qry output/ZynexxV3.ipa Payload
	cp output/ZynexxV3.ipa ZynexxV3.ipa

clean:
	rm -rf build Payload output/ZynexxV3.ipa ZynexxV3.ipa
