VERSION := $(shell cat VERSION)
BUILD_DIR := build
SAVER := $(BUILD_DIR)/FlipClock.saver
SOURCES := $(wildcard Sources/*.swift)
SWIFTC ?= xcrun swiftc
ARCH ?= arm64
TARGET := $(ARCH)-apple-macos13.0
SWIFT_FLAGS := -Osize -whole-module-optimization -swift-version 5
FRAMEWORKS := -framework AppKit -framework ScreenSaver
BUILD_TIME := $(shell date "+%Y-%m-%d %H:%M")

.PHONY: all install release universal snapshot preview icon check clean version

all: $(SAVER)

$(SAVER): $(SOURCES) Resources/Info.plist Resources/AppIcon.icns VERSION
	@rm -rf "$(SAVER)"
	@mkdir -p "$(SAVER)/Contents/MacOS" "$(SAVER)/Contents/Resources"
	$(SWIFTC) $(SWIFT_FLAGS) -target $(TARGET) $(FRAMEWORKS) -Xlinker -bundle -o "$(SAVER)/Contents/MacOS/FlipClockSaver" $(SOURCES)
	@cp Resources/Info.plist "$(SAVER)/Contents/Info.plist"
	@cp Resources/AppIcon.icns "$(SAVER)/Contents/Resources/AppIcon.icns"
	@/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $(VERSION)" "$(SAVER)/Contents/Info.plist"
	@/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $(VERSION)" "$(SAVER)/Contents/Info.plist"
	@/usr/libexec/PlistBuddy -c "Set :FlipClockBuildDate $(BUILD_TIME)" "$(SAVER)/Contents/Info.plist"
	@strip -x "$(SAVER)/Contents/MacOS/FlipClockSaver"
	@codesign --force --sign - "$(SAVER)"
	@echo "✓ 构建完成 $(SAVER)（版本 $(VERSION)）"

universal: $(SOURCES)
	@rm -rf "$(SAVER)"
	@mkdir -p "$(SAVER)/Contents/MacOS"
	$(SWIFTC) $(SWIFT_FLAGS) -target arm64-apple-macos13.0 $(FRAMEWORKS) -Xlinker -bundle -o "$(BUILD_DIR)/arm64" $(SOURCES)
	$(SWIFTC) $(SWIFT_FLAGS) -target x86_64-apple-macos13.0 $(FRAMEWORKS) -Xlinker -bundle -o "$(BUILD_DIR)/x86_64" $(SOURCES)
	@lipo -create "$(BUILD_DIR)/arm64" "$(BUILD_DIR)/x86_64" -output "$(SAVER)/Contents/MacOS/FlipClockSaver"
	@rm -f "$(BUILD_DIR)/arm64" "$(BUILD_DIR)/x86_64"
	@mkdir -p "$(SAVER)/Contents/Resources"
	@cp Resources/AppIcon.icns "$(SAVER)/Contents/Resources/AppIcon.icns"
	@cp Resources/Info.plist "$(SAVER)/Contents/Info.plist"
	@/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $(VERSION)" "$(SAVER)/Contents/Info.plist"
	@/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $(VERSION)" "$(SAVER)/Contents/Info.plist"
	@/usr/libexec/PlistBuddy -c "Set :FlipClockBuildDate $(BUILD_TIME)" "$(SAVER)/Contents/Info.plist"
	@strip -x "$(SAVER)/Contents/MacOS/FlipClockSaver"
	@codesign --force --sign - "$(SAVER)"
	@echo "✓ 构建完成通用二进制 $(SAVER)（版本 $(VERSION)）"

icon:
	@mkdir -p "$(BUILD_DIR)"
	$(SWIFTC) -O -swift-version 5 -framework AppKit -framework CoreText Tools/Icon/main.swift -o "$(BUILD_DIR)/IconGen"
	@rm -rf "$(BUILD_DIR)/AppIcon.iconset" "$(BUILD_DIR)/AppIcon.final.iconset"
	@"$(BUILD_DIR)/IconGen" iconset "$(BUILD_DIR)/AppIcon.iconset" twoPremium
	@if python3 -c "import PIL" >/dev/null 2>&1; then \
		python3 scripts/optimize-icon.py "$(BUILD_DIR)/AppIcon.iconset" "$(BUILD_DIR)/AppIcon.final.iconset"; \
	else \
		cp -R "$(BUILD_DIR)/AppIcon.iconset" "$(BUILD_DIR)/AppIcon.final.iconset"; \
	fi
	@iconutil -c icns "$(BUILD_DIR)/AppIcon.final.iconset" -o Resources/AppIcon.icns
	@echo "✓ 图标已生成 Resources/AppIcon.icns"

install: $(SAVER)
	@mkdir -p "$(HOME)/Library/Screen Savers"
	@rm -rf "$(HOME)/Library/Screen Savers/FlipClock.saver"
	@cp -R "$(SAVER)" "$(HOME)/Library/Screen Savers/FlipClock.saver"
	@echo "✓ 已安装到 ~/Library/Screen Savers/FlipClock.saver（版本 $(VERSION)）"
	@echo "  打开 系统设置 → 屏幕保护程序，选择「翻页时钟」即可。"

release: install
	@next=$$(./scripts/bump-version.sh); echo "✓ 已发布版本 $(VERSION)；VERSION 已更新为 $$next（下次发布使用）"

check: $(SAVER)
	@mkdir -p "$(BUILD_DIR)"
	$(SWIFTC) -O -swift-version 5 $(FRAMEWORKS) Tools/CheckBundle/main.swift -o "$(BUILD_DIR)/CheckBundle"
	@"$(BUILD_DIR)/CheckBundle" "$(SAVER)"

snapshot:
	@mkdir -p "$(BUILD_DIR)"
	$(SWIFTC) -O -swift-version 5 $(FRAMEWORKS) $(SOURCES) Tools/Snapshot/main.swift -o "$(BUILD_DIR)/Snapshot"
	@"$(BUILD_DIR)/Snapshot" "$(BUILD_DIR)/snapshots"

preview:
	@mkdir -p "$(BUILD_DIR)"
	$(SWIFTC) -O -swift-version 5 $(FRAMEWORKS) $(SOURCES) Tools/Preview/main.swift -o "$(BUILD_DIR)/Preview"
	@"$(BUILD_DIR)/Preview"

version:
	@echo $(VERSION)

clean:
	@rm -rf "$(BUILD_DIR)"
	@echo "✓ 已清理 build/"
