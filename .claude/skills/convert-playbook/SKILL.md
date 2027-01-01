---
name: convert-playbook
description: Convert a PDF playbook into a built-in OpenFootball playbook.
argument-hint: <file.pdf> [notes, e.g. name, side, pages]
disable-model-invocation: true
context: fork
agent: playbook-converter
---

Convert a PDF playbook into a built-in OpenFootball playbook, following your instructions from the survey to the report.

What the user typed after the command:

<request>
$ARGUMENTS
</request>

The PDF path is the part up to and including `.pdf`. It may contain spaces and may or may not be in quotes. A relative path starts at the repo root. Anything after it is notes from the user (a name for the book, offense or defense, pages or plays to cover), and the notes win over your defaults.

If there is no path, or no such file, look for a PDF in the repo root whose name clearly matches what was typed. If exactly one does, use it and say so. Otherwise change nothing, and report the PDFs in the repo root and which of them already have a book in the game.
