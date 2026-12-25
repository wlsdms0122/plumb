# PLUMB-2: A rule

Status: accepted

## Summary

A rule is a function from one subject to the places where one sentence of a style is false of it. This spec gives what a rule is made of, how it is named, and what it may reach.

## Motivation

A check that opens files itself can be tried only on a disk, and what it looked at is known only to it. A check that says two things cannot be disabled for one of them, and when it is silent nobody can tell which of the two was looked at. If each check is one sentence, handed what it judges, then disabling it, testing it, counting what it judged and reading what it says are each done one way for all of them.

## Rules

### One kind

There is one kind of rule. It takes one kind of [subject](../PLUMB-8/SPEC.md) and is handed each subject of that kind that it is about, one at a time. A rule that is a type is about all of them. Whether it is about text, syntax, a folder or a relation is said by the subject it takes and by nothing else.

### What a rule is made of

A rule of a style is a type that conforms to `Rule`. A [custom rule](../PLUMB-19/SPEC.md) is written in a configuration, and a [plugin](../PLUMB-20/SPEC.md) says what its rules are. Each of them has the parts below, given in its own way.

| part | what it is |
|---|---|
| `Input` | the kind of subject it judges |
| `description` | what it says, below |
| its stored properties | the values a repository may give it ([PLUMB-4](../PLUMB-4/SPEC.md)) |
| `standard` | the rule with the values the style gives it, or nothing ([PLUMB-4](../PLUMB-4/SPEC.md)) |
| `findings(in:)` | from one subject, the findings in it |

The contracts of a rule and of a subject are Swift's. A spec gives what their parts mean, and the code gives their signatures.

### The description

| part | what it is |
|---|---|
| name | what the rule is called everywhere: in a configuration, in a report and on the command line |
| sentence | what the style holds to be true of every subject of the kind |
| reason | why the sentence is held. A rule of a style always has one |
| limitation | where the rule can be silent though the sentence is false, or speak though it is true. Left out where there is neither |
| severity | [PLUMB-3](../PLUMB-3/SPEC.md) |
| examples | [PLUMB-5](../PLUMB-5/SPEC.md) |

```
rule name = word , { "-" , word } ;
word      = letter , { letter | digit } ;
letter    = "a" | … | "z" ;
digit     = "0" | … | "9" ;
```

The description is the same whatever values the rule has. A sentence that turns on a value names the value.

This is the one place where the sentence, its reason and its examples are written. The [`rule` command](../PLUMB-16/SPEC.md#rule) shows them from here.

### One sentence

A rule says one sentence. Two things are two rules where a style could give up one and keep the other, or where they differ in severity.

### A finding

| part | what it is |
|---|---|
| place | where the sentence is false ([PLUMB-7](../PLUMB-7/SPEC.md)) |
| line | the line of it, where the place has lines and the finding is at one |
| message | one line of text that says what is false here |
| fix | the edits that make it true, where the rule has them ([PLUMB-15](../PLUMB-15/SPEC.md)) |

A finding does not carry the rule's name or its severity. The engine writes them beside it, from the description.

The place of a finding is spelled as a place is, and one that is a path is in the working tree. It has a line only where that is the path of a file with a text, and the line is one the text has. A finding that is not so is a fault of whoever wrote the rule, and the command is refused.

A finding may stand at another place than its subject: a rule about a group of folders points at the line in the file where one of them depends on another.

### What a rule reaches

What a rule finds depends on its subject and its values alone. It reads no disk, asks nothing of the repository beyond its subject, and knows nothing of other rules, of the configuration or of exceptions.

## Interactions

## Alternatives considered

- **Kinds of rule by what they look at**, one for lines, one for syntax and one for folders. Everything that is done to a rule would be done once for each kind, and a new thing to look at would need a new kind.
- **Pairing a rule with something that extracts what it judges.** Two parts would have to be named and matched where the subject alone says what is judged.
- **A rule that is handed the repository.** What it looked at would be known only to it, so nothing could count what it judged.

## Notes
