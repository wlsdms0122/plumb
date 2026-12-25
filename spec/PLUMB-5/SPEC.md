# PLUMB-5: Examples

Status: accepted

## Summary

An example is a small repository and the places the rule finds in it. It explains the sentence to a reader and is the test of the rule, so the two cannot say different things.

## Motivation

An example written for a reader goes stale, because nothing reads it but people. A test written beside it says the same thing again in a form no reader of the rule sees. Since a rule cannot tell a repository in memory from one on a disk, one text can do both.

## Rules

### What an example is

| part | what it is |
|---|---|
| files | each file's path and text: the whole of a working tree, but for the configuration below |
| contents | each [content](../PLUMB-6/SPEC.md#contents) beside the working tree that the rule turns on, already read |
| configuration | the text of a [`plumb.toml`](../PLUMB-11/SPEC.md) at its root, a file of the working tree like any other, where the example needs one. The [source roots](../PLUMB-10/SPEC.md) and the values an example needs are written here and nowhere else |
| findings | the place, and the line where there is one, of each finding. None for an example of the sentence being true |
| fixed | the text of each file the fixes change, after them. Only for an example of a rule that has fixes, and then always where there is a finding with one |

An example is judged by its rule alone, read by the languages of the style, with the values its configuration gives, or else the standard. Its fixes are applied [as they are to any repository](../PLUMB-15/SPEC.md#how-fixes-are-applied).

### What an example holds the rule to

- What the rule finds is exactly the findings of the example, each as many times as the example gives it. Their messages are not compared.
- Everything the example holds is read. An example in which something is unread does not hold.
- The rule judges at least one subject of the example. One that shows it nothing, as where a source root is misspelled or a rule with no standard is given no values, does not hold.
- A rule that is a [warning](../PLUMB-3/SPEC.md) gives no finding a fix.
- When the fixes have ended, each file reads as `fixed` says. An example whose fixes are refused does not hold.

### How many

Every rule of a style has at least one example with a finding and at least one with none. A rule that has never been seen to find anything, or never to be silent, has not been shown to judge.

## Interactions

A style is laid on the engine with the examples of its rules held ([PLUMB-17](../PLUMB-17/SPEC.md#holding-a-style)).

## Alternatives considered

- **Comparing messages.** The wording of a message would be written twice, and a clearer one would break the test of a rule that judges as it did.
- **Marks in the text of an example that show where a finding is.** The text would no longer be the text the rule is about, and a rule about comments would find the marks.

## Notes
