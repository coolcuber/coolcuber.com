SOURCE_DIR = sources
PAGE_DIR = pages

SOURCES := $(shell git ls-files -- ":(glob)$(SOURCE_DIR)/**/*.md")
TARGETS := $(patsubst $(SOURCE_DIR)/%.md,$(PAGE_DIR)/%.html,$(SOURCES))

.PHONY: all 

all: $(TARGETS)

ifneq ($(strip $(TARGETS)),)
$(TARGETS): $(PAGE_DIR)/%.html: $(SOURCE_DIR)/%.md template.html $(PAGE_DIR)/style.css
	@echo -n "Generating \"$@\"... "
	@[ -f "$@" ] && chmod a+w "$@" || true
	@pandoc --to html \
	   	-V "date:$(shell date +"%H:%M") on $(shell date +"%m/%d/%Y")" \
		-V "link:https://github.com/coolcuber/coolcuber.com/blob/$(shell git rev-parse HEAD)/$<?plain=1" \
		--template "template.html" \
		"$<" \
		-o "$@"
	@chmod a-w "$@"
	@echo "done"
endif

$(PAGE_DIR)/style.css: style.css
	@if ! [ -d $(PAGE_DIR) ]; then \
		echo -n "Creating \"$(PAGE_DIR)/\"... "; \
		mkdir -p $(PAGE_DIR); \
		echo "done"; \
	fi
	@echo -n "Copying \"style.css\" to \"$(PAGE_DIR)/style.css\"... "
	@rm -f $(PAGE_DIR)/style.css
	@cp style.css $(PAGE_DIR)/style.css
	@chmod a-w $(PAGE_DIR)/style.css
	@echo "done"
