# PLUMB-15: Fixes

Status: accepted

## Summary

A fix is the edits that make a rule's sentence true at a finding. Fixes are applied until none is left, each on the text as the ones before it left it, and the files are written once at the end.

## Motivation

Where a sentence has one right text, only its rule knows that text. A caller has the message, and would have to work the text out again from prose. And two fixes worked out from one text can reach the same characters, while a fix for one sentence can bring out the falseness of another, so applying them is not the caller's to get right either. Nor can the caller tell beforehand which files will be written over, and so whether each has its text anywhere else.

## Rules

### What a fix is

A fix is one or more edits of one file. An edit puts a text in place of a run of characters, which may be empty, in the text the round began with. No two edits of a fix touch. A fix is applied whole or not at all, makes its sentence true at its finding, and changes nothing the sentence is not about.

A finding has a fix only where

- its rule is an [error](../PLUMB-3/SPEC.md);
- it rests on one file alone, the one its subject stands at, and that is the file the fix edits. A subject gathered from several things gives no fix, and nor does a dependency;
- a single text is right.

Everywhere else, and where a file would have to be made, moved or removed, the message says what to do.

A fix of a rule that is a warning, one with no edit, one with an edit that is not in the text of the file its subject stands at or that begins or ends within a character of it, and one with two edits that touch are each a fault of whoever wrote the rule, and the command is refused. The characters are Unicode's scalar values here, so that one half of a line's end can be edited.

**Note.** At the place of a warning somebody has still to decide whether anything is wrong, and a fix would have decided it. What is gathered from several files may lack one that is unread, and a fix resting on that would take out what is sound.

### How fixes are applied

1. Judge the repository. Take the fixes of the diagnostics, narrowed as [the report](../PLUMB-14/SPEC.md#paths-narrow-it) is, in the order of the report.
2. Apply each one that touches none already taken in this round. Two edits touch when their runs share a character or meet at an end, and two fixes when an edit of one touches an edit of the other.
3. Go back to 1 with the changed files, until there is no fix to take.
4. Write each file whose text is not what it was.

The rounds are carried out in memory, and a disk sees only the end of them. There are at most a hundred. Where there is still a fix to take after them, the command is refused, nothing is written, and the refusal names the rules whose fixes the last round applied.

Where a file to write is [untracked](#untracked-files), the command is refused and nothing is written, unless the caller [allows it](../PLUMB-16/SPEC.md#fix).

A file that cannot be written does not keep the others from being written. Those that were stay so, and [`fix`](../PLUMB-16/SPEC.md#fix) tells each that was and each that was not.

**Note.** A round applies every fix that touches no other, so there are only as many rounds as there are fixes waiting on one another, and those of a sound style end in a few.

### Untracked files

A file is **untracked** here when git's index has no text of it: it has nothing at the path of the file, or an empty file, as `git add --intent-to-add` leaves there. No other file is, whether it was changed since it was added or not, and whether it was committed or not.

The refusal says how many of the files to write are untracked and names the first three in the order of their places.

**Note.** A fix is written over the text it began with, and of an untracked file there is no other. The repository is also not always the one whoever runs the command has in mind: a folder that git knows nothing of is part of the repository around it.

**Note.** A file changed since it was added loses the text it had before the fix, and what git has is an older one. Adding it first keeps that text.

## Interactions

What is unread does not stand in the way of fixing the rest.

## Alternatives considered

- **Applying every fix of one reading at once.** Those that touch would have to be merged, and no rule knows of another.
- **Refusing for every file with a change that is not committed.** The command is run before a commit, so it would be refused each time, and whoever is always refused always allows.
- **Fixing the others and passing over the untracked.** The caller would have to find out from the report what was left, and why.
- **Keeping a copy of what is written over.** It would be a second store beside git, for somebody to know of and to clear.
- **Moving a file to the place a rule names.** Other files, a build and people know a file by its path, and none of them is read here.
- **Telling rounds that will not end by what they do**, as by a text that comes back. Two rules can each add a line because of the other's, and then no text does.

## Notes
