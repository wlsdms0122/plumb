# PLUMB-18: Ignored files

Status: accepted

## Summary

A repository names files that plumb passes over whole, such as those a generator wrote. An ignored file is as if it were not in the repository: nothing reads it and nothing is about it. The report says how many there are.

## Motivation

A repository holds files nobody there writes: what a generator made, what was copied in from elsewhere, what a test is fed. No sentence of a style is about them. With settings and exclusions alone, each rule would have to be turned off for them one by one, a rule added to the style later would find them again, and a file that is broken on purpose would leave every run unfinished.

## Rules

### Naming them

`ignored` in a [configuration](../PLUMB-11/SPEC.md) is an array of patterns. A pattern is [an exclusion's](../PLUMB-13/SPEC.md#the-place-of-an-exclusion) and no content's place. No reason is asked for.

A file is **ignored** when a pattern of a configuration that is read matches its path. A pattern is matched against files, so `Generated/**` names the files in a folder, and `Generated` names a file of that name and never a folder.

### What it comes to

An ignored file is not in the working tree. Whatever is said of the working tree is said of what is left, and a folder all of whose files are ignored is not in it either. An ignored file is never opened, but for a configuration that ignores itself.

Ignoring is of the working tree alone. Another content is what it is, whatever files it speaks of.

### Which configurations are read

Configurations are read from the root down. The one in a folder is read unless a pattern of one above it matches it, and one that is not read says nothing: it ignores nothing, sets nothing, and is not refused however it is written.

Whether a configuration is read is decided by those above it alone. One that ignores itself is read and holds, and its file is then ignored like any other.

Below a configuration that is [refused](../PLUMB-11/SPEC.md#what-is-refused) none is read, since which of them it ignores is not known. Whether a pattern of source roots matches a folder is asked last, when every configuration has been read and none is refused.

Nothing brings back a file that a configuration ignores.

### One that matches nothing

A pattern that matches no file is **unused**, as [an exclusion that hides nothing](../PLUMB-13/SPEC.md#one-that-hides-nothing) is. Patterns are matched against the files as they are before any is ignored, so where two match one file neither is unused.

## Interactions

How many files are ignored, and which patterns are unused, is told in [the report](../PLUMB-14/SPEC.md).

**Note.** What follows from a file not being there is not said again where it follows. A folder whose files are all ignored is no source root. A path on the command line that names an ignored file [narrows the report](../PLUMB-16/SPEC.md#the-command-line) to where nothing is judged. An exclusion for an ignored file hides nothing and is unused.

## Alternatives considered

- **Asking for a reason.** A rule turned off and an exclusion depart from the style, and the reason says why. A file that is ignored is not one the style is about, and its path says so.
- **A setting that turns every rule off in a folder.** The files would still be read, so a broken one would still be unread, and what depends on them would still be judged by them.
- **A way to bring a file back from below.** Whether a configuration is read would then rest on what is written in it.
- **Refusing a pattern that matches nothing.** Nothing goes unjudged because of it, so the repository can be judged to the end and the pattern told beside what is found. A pattern of source roots that matches nothing leaves unknown what should have been judged.

## Notes
