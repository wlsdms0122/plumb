# PLUMB-12: A configuration holds along the path

Status: accepted

## Summary

A configuration holds in the folder it stands in and in everything below it. For each rule, the nearest configuration that sets it is the one in force.

## Motivation

One repository holds parts that differ: a library and its examples, a package written long ago and one begun last week. With one configuration at the top, each difference would be an entry there about a folder far away, and moving the folder would leave the entry behind.

## Rules

### The setting in force

The setting of a rule for a subject is found from the subject's [place](../PLUMB-7/SPEC.md#the-place-of-a-subject). Take the folder at that place, or where it is a file the folder that holds it, and go up to the root of the repository. The first configuration on the way that sets the rule gives the setting, whole. Those further up are not read for that rule, and a configuration that does not name the rule says nothing about it.

A subject whose place is not a path takes the configuration at the root.

The place of the subject decides, and not that of a finding. A rule about a group of folders is set where the group is.

### What adds up

Ignored files, source roots, exceptions, custom rules and plugins are not settings, and none stands in place of another. All that any configuration [that is read](../PLUMB-18/SPEC.md#which-configurations-are-read) declares hold together.

### Where it ends

No configuration outside the repository is read, whether in a folder above it or in the home of whoever runs it.

## Interactions

[`rule`](../PLUMB-16/SPEC.md#rule) with a path tells the setting in force there and the file that gave it.

## Alternatives considered

- **The nearest configuration alone, for every rule.** A folder that differs in one rule would have to say again everything above it.
- **Entries at the root for folders by pattern.** The nearer of two patterns that both match is a question with no plain answer, and between two folders on one path there is always one.
- **Setting a rule by where a finding stands.** One subject would be judged with several settings at once.

## Notes
