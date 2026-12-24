# PLUMB-13: Exclusions

Status: accepted

## Summary

An exclusion says that a rule does not hold at a place, and why. The rule still judges there and what it finds is hidden. An exclusion that hides nothing is told and fails the run, so none outlives what it was written for.

## Motivation

A rule turned off for a folder because of one file goes unjudged in all the others. And an exception stays in its file after the code it was about is gone, until the day it hides something new that nobody meant it to.

## Rules

### The form

An exclusion is a table of these, in the array `exclusions` of a [configuration](../PLUMB-11/SPEC.md). Each is a string.

| key | value | |
|---|---|---|
| `rule` | the name of a rule of the style | required |
| `path` | the place or places it is about, a `pattern` below | required |
| `text` | the text of a line, without the [white space](../PLUMB-7/SPEC.md#characters) at its two ends. Refused beside a content's place, since only a file has lines to be asked for | optional |
| `reason` | why the rule does not hold there, with something in it other than white space | required |

### The place of an exclusion

```
pattern = content | "." | [ "./" ] , part , { "/" , part } ;
part    = "**" | piece , { piece } ;
piece   = "*" | character ;
```

A `character` is any but `/`. No part is `.` or `..`, a part that is `**` and nothing more is the first of the two, and the `./` is written when and only when [a path has it](../PLUMB-7/SPEC.md#the-spelling).

A pattern that begins with a `word` and a `:` is always [a content's place](../PLUMB-7/SPEC.md#the-spelling). It is matched exactly, and stands only in an exclusion of the configuration at the root. Every other pattern is matched against paths from the folder the configuration stands in, part by part, the `./` being no part.

| written | what it matches |
|---|---|
| `.` | that folder itself |
| `**` as a whole part | any number of names one after another, or none |
| `*` within a part | any characters of one name, or none |
| any other character | [itself](../PLUMB-7/SPEC.md#characters) |

A pattern matches a path whole. So `Parser` is the folder alone, `Parser/*` what is directly in it, and `Parser/**` the folder and everything inside it.

### What it hides

A finding is hidden when an exclusion names its rule, matches the finding's place and, where it has a `text`, the line the finding is at reads so. A finding with no line is not hidden by an exclusion with a `text`.

A hidden finding is no diagnostic, is not fixed and does not reach the exit status. [The report](../PLUMB-14/SPEC.md#what-each-rule-judged) counts it.

### One that hides nothing

An exclusion that hides no finding is **unused**, and [the exit status](../PLUMB-16/SPEC.md#exit-status) takes it as it does an error. Where two match one finding, both hide it and neither is unused. While a subject of the kind its rule takes, or anything such a subject is read from, is unread, an exclusion is not called unused, since what it hides may be there.

## Interactions

## Alternatives considered

- **The number of a line in place of its text.** An edit above it would move the exclusion to another line.
- **An exclusion by message.** A message made clearer would bring back everything that was hidden by the old one.
- **An unused exclusion as a warning.** Nothing is left to judge about it: what it says of the repository is not so.

## Notes
