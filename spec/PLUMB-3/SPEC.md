# PLUMB-3: Severity

Status: accepted

## Summary

A rule is an error or a warning. An error is a place that is wrong whoever looks at it, and a warning is a place somebody has to look at. Which of the two a rule is belongs to its sentence, and no repository changes it.

## Motivation

A guide is worth more when it may be unsure. That a comment has grown long is a sign that code is not saying something itself, and it is not a proof. Kept out, the sign is lost. Mixed in with what is certain, it teaches a reader to pass over both.

## Rules

| severity | what its place is |
|---|---|
| `error` | wrong, with nothing left to judge |
| `warning` | to be looked at: whether it is wrong is for whoever looks |

A sentence is a warning when the rule cannot tell for certain that it is false, and also when it can tell and the style holds the sentence only as a rule of thumb. In both, somebody still has to decide.

A rule has [one severity](../PLUMB-2/SPEC.md#one-sentence). It is written in the rule's description and nowhere else. A configuration can turn a rule off ([PLUMB-11](../PLUMB-11/SPEC.md)) and cannot change its severity.

## Interactions

What a severity comes to is said where it does: which rules may have [a fix](../PLUMB-15/SPEC.md#what-a-fix-is), and what reaches [the exit status](../PLUMB-16/SPEC.md#exit-status).

## Alternatives considered

- **A repository that sets severities.** The same sentence would weigh one thing here and another there, and the reader of a report could not tell from it whether a place is wrong. A repository where a sentence does not hold says that, with the reason.
- **More than two.** Something is left to judge at a place, or nothing is.

## Notes
