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

SOURCE := sources
SCRIPTS := scripts
OUTPUT ?= pages-local
DEPS ?= .deps

RELEASE ?= no
ifeq (yes, $(RELEASE))
ifneq ($(shell git merge-base --is-ancestor HEAD origin/main 2>&1 && echo yes), yes)
$(error "The release site should only be built on an ancestor of origin/main!")
endif
ifneq ($(shell git ls-files --modified), )
$(error "There are tracked files with uncommitted changes!")
endif
OUTPUT = pages
endif

SOURCES := $(shell git ls-files -- ":(glob)$(SOURCE)/**/*.md" || echo "error")
ifeq ($(SOURCES), )
$(error "No source files found!")
else
ifeq ($(SOURCES), error)
$(error "Error finding source files in $(SOURCE)")
endif
endif

PAGE_TARGETS := $(patsubst $(SOURCE)/%.md,%.html,$(SOURCES))
PAGE_DEPS := $(patsubst %.html,$(DEPS)/%.mk,$(PAGE_TARGETS))

PAGE_SCRIPTS := $(shell git ls-files -- ":(glob)$(SCRIPTS)/**/*" || echo "error")
ifeq ($(SOURCES), error)
$(error "Error finding scripts in $(SCRIPTS)")
endif
TEMPLATE = $(SOURCE)/template.html
STYLE = $(SOURCE)/style.css
PAGE_INPUTS := $(TEMPLATE) $(STYLE) $(PAGE_SCRIPTS)

.PHONY: all $(PAGE_TARGETS) clean

all: $(PAGE_TARGETS) $(OUTPUT)/media/favicon.ico

$(PAGE_TARGETS): %.html: $(OUTPUT)/%.html $(DEPS)/%.mk

export SOURCE
export STYLE
$(OUTPUT)/%.html: $(SOURCE)/%.md $(DEPS)/.%.html.stamp $(PAGE_INPUTS)
	@mkdir -p "$(OUTPUT)"
	@echo -n "Generating \"$@\"... "
	@[ -f "$@" ] && chmod a+w "$@" || true
	@perl -0pe 's/\n{3,}/"\n\\" x (length($$&)-1) . "\n\n"/ge' "$<" \
	| pandoc \
		-f markdown+rebase_relative_paths \
		--to html \
		-V "date:$(shell date +"%H:%M on %m/%d/%Y")" \
		-V "link:https://github.com/coolcuber/coolcuber.com/blob/$(shell git rev-parse HEAD)/$<?plain=1" \
		--template="$(TEMPLATE)" \
		--resource-path="$(SOURCE)" \
		--lua-filter=$(SCRIPTS)/filter.lua \
	| sed '0,\|href="/$*.html"|s||class="active" &|' \
	> "$@"
	@if ! [ "$(RELEASE)" = "yes" ]; then \
		sed -E -i "s|(href\|src)=\"/|\1=\"$$(pwd)/$(OUTPUT)/|g" "$@"; \
	fi
	@chmod a-w "$@"
	@echo "done"

$(DEPS)/%.mk: $(SOURCE)/%.md
	@mkdir -p "$(DEPS)" "$(OUTPUT)"
	@perl -ne 'while (/\[.*?\]\((.*?)\)/g) { print "$$1\n" }' "$<" \
		| (grep -Ev '^.*:|\.html$$' || echo "") \
		| sed -E -e "s|^([^/])|$(shell dirname "$<")/\1|g" -e "s|^/|$(SOURCE)/|g" \
		| sed -E -e 's|^$(SOURCE)|$$(OUTPUT)|g' \
		| tr "\n" " " \
		| sed 's|^|$(patsubst $(DEPS)/%.mk,$$(DEPS)/.%.html.stamp,$@): |' \
		> "$@"
	@echo -e "\n\t@touch \"\$$@\"" >> "$@"

$(OUTPUT)/%: $(SOURCE)/%
	@mkdir -p "$(shell dirname $@)"
	@echo -n "Copying \"$<\" to \"$@\"... "
	@cp -f "$<" "$@"
	@echo "done"

cleandeps:
	@echo -n "Cleaning \"$(DEPS)/\"... "
	@rm -r "$(DEPS)"
	@echo "done"

clean: cleandeps
	@if ! [ "$(RELEASE)" = "yes" ]; then \
		echo -n "Cleaning \"$(OUTPUT)/\"... "; \
		chmod -R ug+w "$(OUTPUT)"; \
		rm -r "$(OUTPUT)"; \
		echo "done"; \
	fi

-include $(PAGE_DEPS)
