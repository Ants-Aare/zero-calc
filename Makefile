VERSION := $(shell grep '^version' typst.toml | awk -F ' = ' '{print $$2}' | tr -d '"')
PACKAGE_NAME := $(shell grep '^name' typst.toml | awk -F ' = ' '{print $$2}' | tr -d '"')
TARGET_DIR=./$(PACKAGE_NAME)/$(VERSION)
REPOSITORY := $(shell grep '^repository' typst.toml | awk -F ' = ' '{print $$2}' | tr -d '"')

manual:
	typst compile --root . docs/manual.typ docs/manual.pdf

module:
	make manual
	mkdir -p $(TARGET_DIR)
	mkdir -p $(TARGET_DIR)/src
	cp ./typst.toml $(TARGET_DIR)/typst.toml
	cp ./LICENSE $(TARGET_DIR)/
	cp -r ./src/* $(TARGET_DIR)/src/
	# on Typst Universe the universe badge links to the repository instead
	awk '{gsub("https://typst.app/universe/package/$(PACKAGE_NAME)", "$(REPOSITORY)");print}' ./README.md > $(TARGET_DIR)/README.md

bump-minor:
	@current_version=$$(grep '^version' typst.toml | awk -F ' = ' '{print $$2}' | tr -d '"'); \
	new_version=$$(echo $$current_version | awk -F. '{printf "%d.%d.%d", $$1, $$2+1, $$3}'); \
	sed -i '' "s|^version = .*|version = \"$$new_version\"|" typst.toml; \
	perl -pi -e "s{(\@preview/$(PACKAGE_NAME):|$(PACKAGE_NAME)/|$(PACKAGE_NAME)/blob/|typst%20universe-v)\Q$$current_version\E}{\$${1}$$new_version}g" README.md; \
	find ./src -type f -exec perl -pi -e "s/$(PACKAGE_NAME):[0-9]+\.[0-9]+\.[0-9]+/$(PACKAGE_NAME):$$new_version/g" {} +; \
	echo "$(PACKAGE_NAME) Version bumped to $$new_version"

bump-patch:
	@current_version=$$(grep '^version' typst.toml | awk -F ' = ' '{print $$2}' | tr -d '"'); \
	new_version=$$(echo $$current_version | awk -F. '{printf "%d.%d.%d", $$1, $$2, $$3+1}'); \
	sed -i '' "s|^version = .*|version = \"$$new_version\"|" typst.toml; \
	perl -pi -e "s{(\@preview/$(PACKAGE_NAME):|$(PACKAGE_NAME)/|$(PACKAGE_NAME)/blob/|typst%20universe-v)\Q$$current_version\E}{\$${1}$$new_version}g" README.md; \
	find ./src -type f -exec perl -pi -e "s/$(PACKAGE_NAME):[0-9]+\.[0-9]+\.[0-9]+/$(PACKAGE_NAME):$$new_version/g" {} +; \
	echo "$(PACKAGE_NAME) Version bumped to $$new_version"

test:
	tt run

.PHONY: module bump-minor bump-patch manual test
