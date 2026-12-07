#
#  Makefile
#  TempFilm
#
#  Created by euijjang97 on 12/7/26.
#

# tuist 버전은 mise.toml 로 고정한다. 모든 tuist 호출은 `mise exec --` 로 감싼다.

WORKSPACE := TempFilm.xcworkspace
SCHEME := TempFilm
SIMULATOR ?= TempFilm iPhone 17
MISE ?= $(shell command -v mise || echo $(HOME)/.local/bin/mise)
TUIST ?= $(MISE) exec -- tuist

.PHONY: bootstrap generate open build simulator test clean

bootstrap:
	$(MISE) install

generate:
	$(TUIST) generate --no-open

open: generate
	open $(WORKSPACE)

build: generate
	xcodebuild -workspace $(WORKSPACE) -scheme $(SCHEME) -destination "generic/platform=iOS Simulator" build

# 테스트용 시뮬레이터가 없으면 만든다(설치된 최신 iOS 런타임 사용).
simulator:
	@xcrun simctl list devices available | grep -qF "$(SIMULATOR) (" || xcrun simctl create "$(SIMULATOR)" "iPhone 17"

test: generate simulator
	xcodebuild -workspace $(WORKSPACE) -scheme $(SCHEME) -destination "platform=iOS Simulator,name=$(SIMULATOR)" test

clean:
	rm -rf Derived TempFilm.xcodeproj TempFilm.xcworkspace
