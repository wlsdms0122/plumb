# PLUMB-13: Exceptions

Status: accepted

## Summary

An exception says that a rule does not hold at a place, and why. The rule still judges there and what it finds is hidden. An exception that hides nothing is told and fails the run, so none outlives what it was written for.

## Motivation

A rule disabled for a folder because of one file goes unjudged in all the others. And an exception stays in its file after the code it was about is gone, until the day it hides something new that nobody meant it to.

## Rules

### The form

An exception is a table of these, in the array `exceptions` of a [configuration](../PLUMB-11/SPEC.md). Each is a string.

| key | value | |
|---|---|---|
| `rule` | the name of a rule | required |
| `path` | the place or places it is about, a `pattern` below | required |
| `regex` | the [regular expression](../PLUMB-19/SPEC.md#the-regular-expression) that matches each line it is about. Refused beside a content's place, since only a file has lines to match | optional |
| `reason` | why the rule does not hold there, with something in it other than [white space](../PLUMB-7/SPEC.md#characters) | required |

### The place of an exception

```
pattern = content | "." | [ "./" ] , part , { "/" , part } ;
part    = "**" | piece , { piece } ;
piece   = "*" | character ;
```

A `character` is any but `/`. No part is `.` or `..`, a part that is `**` and nothing more is the first of the two, and the `./` is written when and only when [a path has it](../PLUMB-7/SPEC.md#the-spelling).

A pattern that begins with a `word` and a `:` is always [a content's place](../PLUMB-7/SPEC.md#the-spelling). It is matched exactly, and stands only in an exception of the configuration at the root. Every other pattern is matched against paths from the folder the configuration stands in, part by part, the `./` being no part.

| written | what it matches |
|---|---|
| `.` | that folder itself |
| `**` as a whole part | any number of names one after another, or none |
| `*` within a part | any characters of one name, or none |
| any other character | [itself](../PLUMB-7/SPEC.md#characters) |

A pattern matches a path whole. So `Parser` is the folder alone, `Parser/*` what is directly in it, and `Parser/**` the folder and everything inside it.

### What it hides

A finding is hidden when an exception names its rule, its `path` matches the finding's place and, where it has a `regex`, that matches the line the finding is at. A finding with no line is not hidden by an exception with a `regex`.

A hidden finding is no diagnostic, is not fixed and does not reach the exit status. [The report](../PLUMB-14/SPEC.md#what-each-rule-judged) counts it.

### One that hides nothing

An exception that hides no finding is **unused**, and [the exit status](../PLUMB-16/SPEC.md#exit-status) takes it as it does an error. Where two match one finding, both hide it and neither is unused. While a subject of the kind its rule takes, or anything such a subject is read from, is unread, an exception is not called unused, since what it hides may be there.

**Note.** One exception may hide many findings, and it is used while it hides one. It hides what is written later as well, where it matches that, so with a `path` and a `regex` that take in no more than the `reason` speaks of, the rest is still told.

## Interactions

## Alternatives considered

- **The whole text of a line in place of a regular expression.** Lines with one reason would each need an exception, and an edit to a line would bring its finding back where what is excepted stands as it did.
- **The number of a line in place of its text.** An edit above it would move the exception to another line.
- **An exception by message.** A message made clearer would bring back everything that was hidden by the old one.
- **An unused exception as a warning.** Nothing is left to judge about it: what it says of the repository is not so.

## Notes
