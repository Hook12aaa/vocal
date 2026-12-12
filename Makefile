CLEAN_ENV = env -i HOME=$(HOME) USER=$(USER) PATH=/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin
DERIVED_DATA = build/DerivedData
APP = $(DERIVED_DATA)/Build/Products/Release/Vocal.app
BUNDLE_ID = io.github.vocal.Vocal
INSTALLED_APP = /Applications/Vocal.app
ANDROID_JAVA_HOME ?= /Applications/Android Studio.app/Contents/jbr/Contents/Home
ANDROID_SDK = $(or $(ANDROID_HOME),$(HOME)/Library/Android/sdk)
ANDROID_ENV = env -u CC -u LD JAVA_HOME="$(ANDROID_JAVA_HOME)"
ANDROID_RELEASE_KEY ?= $(HOME)/.vocal-release/key.properties
RELEASE = build/release
RELEASE_SOURCE = /private/tmp/vocal-release
ADB ?= $(ANDROID_SDK)/platform-tools/adb

.PHONY: test app run install quit clean check check-tests check-render-tests android-test android-app android-install android-deps release release-mac release-android

test:
	cd Packages/VocalKit && env -u CC -u LD swift test

app: Signing.xcconfig
	$(CLEAN_ENV) xcodegen generate --quiet
	$(CLEAN_ENV) xcodebuild -project Vocal.xcodeproj -scheme Vocal -configuration Release \
		-derivedDataPath $(DERIVED_DATA) $(XCODEBUILD_FLAGS) build

Signing.xcconfig:
	cp Signing.example.xcconfig $@

run: app quit
	open $(APP)

install: app quit
	rm -rf $(INSTALLED_APP)
	ditto $(APP) $(INSTALLED_APP)
	osascript -e 'tell application "System Events" to if not (exists login item "Vocal") then make login item at end with properties {path:"$(INSTALLED_APP)", hidden:false}'
	open $(INSTALLED_APP)

quit:
	if pgrep -xq Vocal; then osascript -e 'tell application id "$(BUNDLE_ID)" to quit'; fi
	scripts/wait-for-quit $(BUNDLE_ID)

clean:
	rm -rf build Packages/VocalKit/.build
	git clean -fdxq -- Vocal.xcodeproj
	rm -f App/Info.plist App/Vocal.entitlements

check:
	scripts/check-no-comments

check-tests:
	python3 -E -s -m unittest discover -s scripts/comment_scan -p 'test_*.py'

check-render-tests:
	python3 -m unittest discover -s tools/icon-render -p 'test_*.py'

android/local.properties:
	printf 'sdk.dir=%s\n' "$(ANDROID_SDK)" > $@

android-deps: android/local.properties
	scripts/fetch-sherpa-onnx

android-test: android-deps
	cd android && $(ANDROID_ENV) ./gradlew :core:test :ui:verifyPaparazziDebug :app:testDebugUnitTest

android-app: android-deps
	cd android && $(ANDROID_ENV) ./gradlew :app:assembleDebug

android-install: android-app
	$(ADB) install -r android/app/build/outputs/apk/debug/app-debug.apk

release: release-mac release-android

release-mac: Signing.xcconfig
	rm -rf $(RELEASE_SOURCE) $(RELEASE)/dmg $(RELEASE)/Vocal.dmg
	git clone --quiet . $(RELEASE_SOURCE)
	cp Signing.xcconfig $(RELEASE_SOURCE)/
	$(MAKE) -C $(RELEASE_SOURCE) app XCODEBUILD_FLAGS=DEPLOYMENT_POSTPROCESSING=YES
	mkdir -p $(RELEASE)/dmg
	ditto $(RELEASE_SOURCE)/$(APP) $(RELEASE)/dmg/Vocal.app
	ln -s /Applications $(RELEASE)/dmg/Applications
	hdiutil create -quiet -volname Vocal -srcfolder $(RELEASE)/dmg -format UDZO $(RELEASE)/Vocal.dmg
	rm -rf $(RELEASE_SOURCE) $(RELEASE)/dmg

release-android: android-deps
	cd android && $(ANDROID_ENV) ./gradlew :app:assembleRelease -PreleaseKey="$(ANDROID_RELEASE_KEY)"
	mkdir -p $(RELEASE)
	cp android/app/build/outputs/apk/release/app-release.apk $(RELEASE)/Vocal.apk
