check-program = $(shell command -v $(1) >/dev/null 2>&1 && echo yes)

ifneq ($(call check-program,pandoc), yes)
$(error "pandoc is required to generate this site.")
endif

ifeq ($(call check-program,git), yes)
ifneq ($(shell git rev-parse --is-inside-work-tree 2>&1), true)
$(error "This site is meant to be generated from within its Git repository.")
endif
else
$(error "git is required to generate this site.")
endif

ifneq ($(call check-program,perl), yes)
$(error "perl is required to generate this site.")
endif

ifneq ($(call check-program,identify), yes)
$(error "identify (from ImageMagick) is required to generate this site.")
endif

SOURCE_DIR = sources
SCRIPT_DIR = scripts
PAGE_DIR ?= pages-local
DEPS_DIR ?= .deps

RELEASE ?= no
ifeq (yes, $(RELEASE))
ifneq ($(shell git merge-base --is-ancestor HEAD origin/main 2>&1 && echo yes), yes)
$(error "The release site should only be built on an ancestor of origin/main!")
endif
ifneq ($(shell git ls-files --modified), )
$(error "There are tracked files with uncommitted changes!")
endif
PAGE_DIR = pages
endif

SOURCES := $(shell git ls-files -- ":(glob)$(SOURCE_DIR)/**/*.md" || echo "error")
ifeq ($(SOURCES), )
$(error "No source files found!")
else
ifeq ($(SOURCES), error)
$(error "Error finding source files in $(SOURCE_DIR)")
endif
endif

PAGES := $(patsubst $(SOURCE_DIR)/%.md,$(PAGE_DIR)/%.html,$(SOURCES))
TARGETS := $(patsubst $(SOURCE_DIR)/%.md,%.html,$(SOURCES))
DEPS := $(patsubst %.html,$(DEPS_DIR)/%.mk,$(TARGETS))

SCRIPTS := $(shell git ls-files -- ":(glob)$(SCRIPT_DIR)/**/*" || echo "error")
ifeq ($(SOURCES), error)
$(error "Error finding source files in $(SOURCE_DIR)")
endif
TEMPLATE = $(SOURCE_DIR)/template.html
STYLE = $(SOURCE_DIR)/style.css
PAGE_DEPS := $(TEMPLATE) $(STYLE) $(SCRIPTS)

.PHONY: all $(TARGETS) clean

all: $(TARGETS) $(PAGE_DIR)/favicon.ico

$(TARGETS): %.html: $(PAGE_DIR)/%.html $(DEPS_DIR)/%.mk

export SOURCE_DIR
export STYLE_FILE = $(SOURCE_DIR)/style.css
$(PAGE_DIR)/%.html: $(SOURCE_DIR)/%.md $(DEPS_DIR)/.%.html.stamp $(PAGE_DEPS)
	@mkdir -p "$(PAGE_DIR)"
	@echo -n "Generating \"$@\"... "
	@[ -f "$@" ] && chmod a+w "$@" || true
	@perl -0pe 's/\n{3,}/"\n\\" x (length($$&)-1) . "\n\n"/ge' "$<" \
	| pandoc \
		-f markdown+rebase_relative_paths \
		--to html \
		-V "date:$(shell date +"%H:%M on %m/%d/%Y")" \
		-V "link:https://github.com/coolcuber/coolcuber.com/blob/$(shell git rev-parse HEAD)/$<?plain=1" \
		--template "$(TEMPLATE)" \
		--resource-path="$(SOURCE_DIR)" \
		--lua-filter=scripts/filter.lua \
	| sed '0,\|href="/$*.html"|s||class="active" &|' \
	> "$@"
	@if ! [ "$(RELEASE)" = "yes" ]; then \
		sed -E -i "s|(href\|src)=\"/|\1=\"$$(pwd)/$(PAGE_DIR)/|g" "$@"; \
	fi
	@chmod a-w "$@"
	@echo "done"

$(DEPS_DIR)/%.mk: $(SOURCE_DIR)/%.md
	@mkdir -p "$(DEPS_DIR)" "$(PAGE_DIR)"
	@perl -ne 'while (/\[.*?\]\((.*?)\)/g) { print "$$1\n" }' "$<" \
		| (grep -Ev '^.*:|\.html$$' || echo "") \
		| sed -E -e "s|^([^/])|$(shell dirname "$<")/\1|g" -e "s|^/|$(SOURCE_DIR)/|g" \
		| sed -E -e 's|^$(SOURCE_DIR)|$$(PAGE_DIR)|g' \
		| tr "\n" " " \
		| sed 's|^|$(patsubst $(DEPS_DIR)/%.mk,$$(DEPS_DIR)/.%.html.stamp,$@): |' \
		> "$@"
	@echo -e "\n\t@touch \"\$$@\"" >> "$@"

$(PAGE_DIR)/%: $(SOURCE_DIR)/%
	@mkdir -p "$(shell dirname $@)"
	@echo -n "Copying \"$<\" to \"$@\"... "
	@cp -f "$<" "$@"
	@echo "done"

cleandeps:
	@echo -n "Cleaning \"$(DEPS_DIR)/\"... "
	@rm -r "$(DEPS_DIR)"
	@echo "done"

clean: cleandeps
	@if ! [ "$(RELEASE)" = "yes" ]; then \
		echo -n "Cleaning \"$(PAGE_DIR)/\"... "; \
		chmod -R ug+w "$(PAGE_DIR)"; \
		rm -r "$(PAGE_DIR)"; \
		echo "done"; \
	fi

-include $(DEPS)
