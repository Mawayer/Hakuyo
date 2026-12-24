# Hakuyō game bible

**Read:** open `bible.html` in a browser. It works offline.

**Update:** edit the Markdown, then rebuild the page.

```powershell
python build.py
```

| File | What it is |
| --- | --- |
| `00-*.md` to `13-*.md` | The chapters. **The only place to edit content** |
| `bible.html` | Generated. Never edit it by hand |
| `build.py` | Builds the page. Plain Python 3, nothing to install |
| `template.html` | The page's look |
| `img/` | Pictures, embedded into the page |
| `CHANGELOG.md` | What changed and when |

## Updating a chapter

1. Change the value in its home chapter and remove the old one. The bible shows current values only.
2. Set the right label: Built, Merging, Planned, Proposal or Open. Chapter 0 explains them.
3. Name the decision, such as D140. Something only Lior can decide stays a Proposal until Lior decides it.
4. If sources disagree, use the newest decision and add a row to chapter 13.
5. Add a line to `CHANGELOG.md`, run `python build.py`, and keep the Markdown and `bible.html` in the same change.

## What the builder understands

Headings, paragraphs, tables, flat lists, pictures on their own line, links, bold, italic and code. A colour such as `#5EE89C` in code marks gets a swatch. A missing picture, a broken chapter link or an uneven table row stops the build with a message.

A new chapter only needs a numbered name, such as `14-title.md`, and a row in chapter 0. The folder has no fixed paths, so it can move into the repo as it is.
