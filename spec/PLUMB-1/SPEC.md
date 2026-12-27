# PLUMB-1: The engine, the style and their neighbours

Status: accepted

## Summary

plumb is an engine that reads a repository and judges it by rules, and a style is the rules it is given. This spec says what each of the two decides, what a repository and a caller add to them, what none of them does, and what a report may depend on, so that where a new piece of work belongs is read off its role.

## Motivation

A wish for one more check can be met in many places: in the engine, in a style, in a formatter, in the script of one project. Each place makes a different promise. That folders depend on one another in one direction is a style's sentence. That a folder can be asked what it holds is the engine's. That a price table has a currency in every row is one product's. Without a line between them the first style to be written settles into the engine, and the second style has to work around it.

## Rules

### What is decided where

| who | decides |
|---|---|
| the engine | what a rule is, how a repository is read, how a repository says its own part, how findings are told and how a fix is written |
| a style | which rules there are, what each says, how much it weighs, and which languages are read |
| a repository | which of its files are passed over, where its source roots are, the values of a rule where it needs them or the repository sets its own, where a rule does not hold in it and why, [rules on its lines](../PLUMB-19/SPEC.md) that only it has, and which plugins it is judged with |
| a [plugin](../PLUMB-20/SPEC.md) | which style it brings to a command, and the name it is asked for by |
| the caller | which plugins are handed over, and what is done about a report |

The engine names no language, no rule and no style, and [`plumb`](../PLUMB-17/SPEC.md#an-executable), the engine as commands, comes with none. What one language is and how it is read is a language's to say ([PLUMB-9](../PLUMB-9/SPEC.md)).

### What a report depends on

A report is a function of what the repository holds, the style, the plugins the command is handed, and its paths and options. Nothing else reaches it: no network, no clock, no environment, no build, and no result of an earlier run. Two repositories that hold the same have the same report on every machine. Which files a repository has on a machine, and with which bytes, is [git's to say](../PLUMB-6/SPEC.md#the-working-tree).

### What is neither's

| what | whose it is |
|---|---|
| printing a file anew from its syntax | a formatter's |
| what a name resolves to through types, and whether a program is well typed | a compiler's |
| whether a concept is the right one, or a name the right word for it | a review's |
| the format of one document or one product | whoever knows that format |

A sentence that has one right text, such as whether a list ends with a comma, is a style's like any other. A formatter decides the whole text of a file at once, and a rule decides one sentence of it.

Whoever knows a format of their own lays rules for it on the engine, in a style ([PLUMB-17](../PLUMB-17/SPEC.md)) or in a plugin ([PLUMB-20](../PLUMB-20/SPEC.md)).

## Interactions

## Alternatives considered

- **Rules in the engine, switched on by a repository.** The engine would hold the first style, and what another could say would be what the first left room for.
- **A command that comes with the style of whoever made it.** Everyone else who ran it would be judged by sentences they do not hold, and would have to disable them one by one.
- **Leaving to a formatter each sentence that has one right text.** One style would then have two owners, and which of them holds a sentence would turn on how it is checked and not on what it says.
- **Keeping results between runs.** A report would then rest on a run nobody sees.

## Notes
