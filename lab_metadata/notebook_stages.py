"""Notebook stage helpers shared by runbook notebooks (same behaviour as the lab notebook's 'Stage helpers' cell).

    stages = Stages(rb, display, Markdown)
    stages.build(["B1"])            # run (or skip) each step per the plan, then its checks as a gate
    stages.checks("B1.check_order") # show one CHECK section's pass/fail and returned rows (no rerun)
    stages.output("B1.output")      # run one OUTPUT section and show its frames
"""
import html
from pathlib import Path

# Snowsight's interactive grid (the default for a DataFrame) can mis-measure its height when a cell interleaves several
# markdown and table outputs, so rows overlap the text before or after it and the grid can't be scrolled. Tables are
# rendered instead as static HTML in a fixed-height box that scrolls both ways, with a sticky header.
TABLE_CSS = ("<style>.rb-table{max-height:420px;overflow:auto;border:1px solid #d0d7de;border-radius:4px;margin:4px 0 10px 0;}"
             ".rb-table table{border-collapse:collapse;font-size:12px;width:max-content;min-width:100%;}"
             ".rb-table th{position:sticky;top:0;background:#f6f8fa;z-index:1;text-align:left;}"
             ".rb-table th,.rb-table td{border-bottom:1px solid #eaeef2;padding:3px 8px;vertical-align:top;"
             "max-width:560px;white-space:pre-wrap;word-break:break-word;}"
             ".rb-caption{font-size:11px;color:#57606a;margin-top:-6px;margin-bottom:10px;}</style>")


def table_html(frame, max_rows=200):
    """A DataFrame as an escaped HTML table in a scroll box, with a 'rows shown of total' caption."""
    shown = frame.head(max_rows)
    body = shown.to_html(index=False, escape=True, na_rep="", border=0)
    caption = f"{len(shown)} of {len(frame)} rows" + (" (first rows only; full data in the saved CSV/table)" if len(frame) > len(shown) else "")
    return f"{TABLE_CSS}<div class='rb-table'>{body}</div><div class='rb-caption'>{html.escape(caption)}</div>"


def make_display(ipy_display, max_rows=200):
    """Wrap IPython's display: DataFrames render as scrollable static tables; everything else passes through."""
    import pandas as pd
    from IPython.display import HTML

    def display(*objs, **kwargs):
        for obj in objs:
            if isinstance(obj, pd.Series):
                obj = obj.to_frame()
            if isinstance(obj, pd.DataFrame):
                ipy_display(HTML(table_html(obj, max_rows)), **kwargs)
            else:
                ipy_display(obj, **kwargs)
    return display


class Stages:
    def __init__(self, rb, display, markdown):
        self.rb, self.display, self.md = rb, display, markdown
        self.results, self.frames = {}, {}

    def halted(self):
        if self.rb.halted_reason:
            self.display(self.md(f"Skipped: {self.rb.halted_reason}"))
        return bool(self.rb.halted_reason)

    def build(self, steps):
        """Build cell: run each step the plan says RUN, then all its CHECK sections right away (recorded)."""
        if self.halted():
            return
        for step in steps:
            if step not in self.rb.plan:
                continue
            self.rb.execute_step(step, display=lambda m: self.display(self.md(m)))
            frames = []
            self.results[step] = self.rb.check_step(step, display_frame=lambda s, c, f: frames.append((s, c, f)))
            self.frames[step] = frames

    def checks(self, section_id, rows=None):   # rows: kept for existing calls; tables now scroll
        """Show the recorded checks of one CHECK section (from the last build) with the rows each returned."""
        step = section_id.split(".", 1)[0]
        hits = [(s, c, f) for s, c, f in self.frames.get(step, []) if s.id == section_id]
        if not hits:
            self.display(self.md(f"`{section_id}`: not run in this session (run the build cell above)."))
            return
        section = hits[0][0]
        self.display(self.md(f"**{section.id}** - {section.purpose} ({section.location})"))
        for _, check, frame in hits:
            mark = "PASS" if check["passed"] else "FAIL"
            self.display(self.md(f"- statement {check['statement']}: **{mark}** ({check['detail']}), query `{check.get('query_id')}`"))
            if frame is not None and len(frame):
                self.display(frame)   # whole frame: the display wrapper scrolls it and caps very long tables

    def output(self, section_id, rows=None):   # rows: kept for existing calls; tables now scroll
        """Run one OUTPUT section and show its frames; returns the frames (list of DataFrames)."""
        section = self.rb.sections[section_id]
        self.display(self.md(f"**{section.id}** - {section.purpose} ({section.location})"))
        frames = []
        for _, frame, _ in self.rb.run_section(section):
            frames.append(frame)
            self.display(frame if frame is not None and len(frame) else "(no rows)")   # scrollable, see make_display
        return frames

    @staticmethod
    def save_csv(frame, path):
        """Write a frame as CSV (creating the folder) and return the path."""
        path = Path(path)
        path.parent.mkdir(parents=True, exist_ok=True)
        frame.to_csv(path, index=False)
        return path
