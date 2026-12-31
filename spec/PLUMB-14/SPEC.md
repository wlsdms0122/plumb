# PLUMB-14: The report

Status: accepted

## Summary

A report is what was found and what the silence about the rest is worth. It has one content and two forms, text for a reader and JSON for a program.

## Motivation

A report with nothing in it is what a sound repository gives, and also what a rule gives that was handed no subject, a parser that failed, a source root nobody declared, or a run that had no rule to judge by. Told apart nowhere, they are all read as the first.

## Rules

### What it holds

| part | what it is |
|---|---|
| diagnostics | each finding that is not hidden, with its rule and severity |
| unused | what a configuration says that nothing in the repository answers to: each [exception that hides nothing](../PLUMB-13/SPEC.md#one-that-hides-nothing) and each [ignored pattern that matches no file](../PLUMB-18/SPEC.md#one-that-matches-nothing) |
| unread | each thing that [could not be read](../PLUMB-6/SPEC.md#what-is-unread) and why, once for each place and reason |
| unrooted | each [source file in no source root](../PLUMB-10/SPEC.md#what-stands-outside), of a language of the style or of a [plugin](../PLUMB-20/SPEC.md#judge) |
| ignored | how many files are [ignored](../PLUMB-18/SPEC.md) |
| rules | what each rule judged, below |

### What each rule judged

For every rule of [the run](../PLUMB-17/SPEC.md#the-rules-of-a-run):

| count | what it counts |
|---|---|
| read | the subjects it is about that were read |
| judged | those of them it was handed, the rest standing where it is disabled or has no values, or having no text for a [custom rule](../PLUMB-19/SPEC.md#what-it-judges) to look at |
| hidden | its findings that an exception hid |

### Order

Diagnostics are in the order of place, then line, one with no line before any with one, then the name of the rule, then the message, then the edits of the fix, one with no fix before any with one, and an edit by where it starts, where it ends and what it puts there. Unused things are in the order of the configuration's place, then the ignored patterns before the exceptions, then as they are written in it. Unread things are in the order of place and then reason, unrooted files of place, and rules of name.

### Paths narrow it

A command given paths tells only the diagnostics, the unrooted files and the unused things that stand under one of them, an unused thing standing at the configuration that holds it. The repository is read and judged whole all the same. What is unread, how many files are ignored and what each rule judged are never narrowed, since what is missing under a path may rest on something outside it.

### As text

Each line is one of these, in this order, and the last is always there.

```
report     = { diagnostic } , { unused } , { unread } , { unrooted } , { tally } , total ;
diagnostic = place , [ ":" , line ] , ": " , severity , ": " , message , " [" , rule , "]" ;
unused     = place , ": unused: " , ( "ignored " , pattern | rule , " at " , pattern , [ ": " , regex ] ) ;
unread     = place , ": unread: " , reason ;
unrooted   = place , ": unrooted" ;
tally      = rule , ": judged " , count , " of " , count , ", " , count , " hidden" ;
total      = count , " errors, " , count , " warnings, " , count , " fixable, " , count , " unused, " , count , " unread, " , count , " ignored, " , count , " rules" ;
```

A `tally` gives judged, read and hidden, in that order. It is written for a rule that judged fewer than were read, that had none to read, or that had a finding hidden. `total` counts the diagnostics of each severity, those of either that have a fix, the unused things, the unread things, the ignored files and the rules of the run.

A control character in anything a command prints on a line is written with the escape a TOML string has for it, the short one where there is one.

### As JSON

One object, on one line, in UTF-8.

| key | value |
|---|---|
| `diagnostics` | an array of `{ rule, severity, place, line, message, fixable }` |
| `unused` | an array of `{ configuration, rule, pattern, regex }` |
| `unread` | an array of `{ place, reason }` |
| `unrooted` | an array of places |
| `ignored` | a number |
| `rules` | an array of `{ rule, read, judged, hidden }` |

| field | value |
|---|---|
| `rule`, `place`, `message`, `reason` | a string |
| `severity` | `"error"` or `"warning"` |
| `line` | a number, left out where the finding has none |
| `fixable` | `true` or `false`: whether the finding has a fix |
| `configuration` | the place of the file the unused thing is written in |
| `pattern` | the ignored pattern, or the `path` of the exception, as it is written there |
| `rule` and `regex` of an unused thing | those of the exception as they are written there, left out where it has no `regex`, and both for an ignored pattern |
| `read`, `judged`, `hidden` | a number |

The six keys are always there, and an array with nothing in it is empty. What can be counted from these is not written beside them.

## Interactions

What the report means for a shell is the [exit status](../PLUMB-16/SPEC.md#exit-status).

## Alternatives considered

- **A field that says whether the repository passed.** Whether warnings, or a file that could not be read, are in the way is for whoever asked.
- **The tally of every rule in the text form.** It would be the longest part of a report about nothing, and the line it exists for would be lost in it.
- **A line of its own for a run with no rules.** The number of rules says it of every run, and one that had fewer than its reader expects is seen the same way.
- **The name of each ignored file.** They can be more than everything else in the report, and the patterns that name them are in the configuration.
- **Hidden findings in the report.** An exception would then hide nothing, and only move it.

## Notes
