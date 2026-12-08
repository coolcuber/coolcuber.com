*Disclaimer: This is just so I can remember what's going on here!*

To generate this website, we need Git, Make, Pandoc, and Perl.  The Makefile will not work properly if it is run in a version of this filetree that is not a Git repository (the webpage targets are generated based on which Markdown files in `sources/` are currently being tracked.  All the modified pages can be generated with
```bash
make all
```
or pages can be generated individually.  If I wanted to generate `index.html`, I would run
```bash
make index.html
```
and it will create or update the corresponding document at `pages-local/index.html`.  To generate the pages to be used in the public site (i.e. not for local testing), set `RELEASE=yes` before generating the pages.  Doing this will generate the webpages in `pages/` instead of `pages-local/`.  This is *intentionally* set up this way so every local change doesn't regenerate the corresponding page in `pages/`, especially since the revision in the "[Source]()" links at the bottom of each page needs to be one present in this repository (so that the links work).
