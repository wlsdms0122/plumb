# The plumb specification

This is where what is decided about plumb is kept. Whatever is built or done for plumb follows it, and nothing that work does adds to it. Where a decision lands a cost on the work, or where it cannot be measured, the spec that makes the decision says so in a **Note.**, so whoever does the work next is told rather than left to find it.

**This describes plumb before its first release.**

## What plumb is

plumb reads a repository without running it and points at each place where a sentence of a style is false. Everything else about it follows from that sentence.

- **It reads and does not run.** Nothing is run because a repository says so, and what plumb says of it rests on what it holds and on nothing else: no build, no network, no clock and nothing of the machine. So the same files with the same bytes have one report, wherever they are read. What only a run or a compiler can know is not plumb's to say ([PLUMB-1](PLUMB-1/SPEC.md)).
- **Whatever a repository holds can be read.** Its files are one content, and its history would be another ([PLUMB-6](PLUMB-6/SPEC.md)). What is read becomes a subject, a thing a sentence can be about: a file, a folder, a declaration, the dependencies between folders ([PLUMB-8](PLUMB-8/SPEC.md)). The engine that does this knows no language and no style.
- **A rule is one sentence about one subject.** There is one kind of rule. Whether a sentence is about a character, a type, a folder or a relation is a difference between subjects and not between rules ([PLUMB-2](PLUMB-2/SPEC.md)). A rule is handed its subject and reaches for nothing, so a small repository written down as an example of the sentence is also its test ([PLUMB-5](PLUMB-5/SPEC.md)).
- **A style is a value laid on the engine.** It is a list of rules and of the languages they read. plumb carries one style, its owner's, and another is laid on the engine the same way, with nothing of the engine changed ([PLUMB-17](PLUMB-17/SPEC.md)). What a repository holds beside its style it writes in its configuration, where a line of text tells it ([PLUMB-19](PLUMB-19/SPEC.md)), or in a plugin that whoever runs the command hands over ([PLUMB-20](PLUMB-20/SPEC.md)).
- **It points, and what follows is the caller's.** A place that is wrong whoever looks at it is an error, and a place somebody has to look at is a warning, so a heuristic has a place here beside what is certain ([PLUMB-3](PLUMB-3/SPEC.md)). Whether either stops a build, a commit or nothing at all is decided by whoever asked.
- **Its silence has evidence.** Saying nothing could mean that all is well or that nothing was looked at. So it says how much each rule judged, how many files it was told to pass over, what could not be read and which source stands where no rule of structure looks, and nothing it was given is dropped in silence ([PLUMB-14](PLUMB-14/SPEC.md)).
- **A repository says what only it can know.** Which of its files no style is about, where its sources stand, the values a sentence needs before it can be judged, and where a sentence does not hold there and why ([PLUMB-11](PLUMB-11/SPEC.md), [PLUMB-13](PLUMB-13/SPEC.md), [PLUMB-18](PLUMB-18/SPEC.md)). It does not change how much a sentence weighs, which belongs to the sentence. It says this in a configuration, for the folder the configuration stands in and what is below it ([PLUMB-12](PLUMB-12/SPEC.md)), and never in the code, which speaks of the code alone.
- **A fix is the sentence made true in the text.** plumb writes one only where a place is certainly wrong and one text is certainly right, and it changes nothing around it. It moves no file ([PLUMB-15](PLUMB-15/SPEC.md)).

What it leaves to its neighbours: printing a file anew from its syntax is a formatter's, what a name means and whether a program is well typed is a compiler's, whether a concept is the right one is a review's, and the format of one document or one product belongs to whoever knows that format, who can lay rules of their own on the engine or hand them over as a plugin.

## How the specification works

The specification is a record of decisions, kept as specs. A spec is not rewritten once it is decided. When what it decides has to change, a new spec replaces it, and the old one stays where it was: what held before is still there to read, it is plain that it no longer holds, and the spec that replaced it says what holds instead. So the specification is also the project's history, and it can be read in the order things were decided.

A spec belongs to a series. A series is a folder that holds a `TEMPLATE.md`, and the template gives the series' prefix, the fields a spec's head may write and the sections every spec holds. `spec/` is a series itself when it holds a template, and each folder in it that holds one is a series too. Beside its series, `spec/` holds this page and the review in [`review/`](review/README.md), and nothing else.

A spec is a folder `<PREFIX>-N/` in its series: its `SPEC.md`, and beside it, in folders, the resources only that spec needs, such as the cases that measure it. What the project uses everywhere, its tools and its code, is not a spec's to hold. `<PREFIX>-N` is the spec's key and names it across the specification. N is the next number free in the series when the spec is drafted, it is never used again, and it says nothing else about the spec.

A `SPEC.md` opens with `# <PREFIX>-N:` and its title, then the fields its template declares, in the template's order. Status is always written:

- **`draft`**: proposed, not decided. It is changed freely and nothing is held to it. A draft that is not accepted is deleted.
- **`accepted`**: decided. A draft is accepted when it meets [the acceptance criteria](review/CRITERIA.md), which a review checks one by one.

Every `SPEC.md` holds every section of its template, in order, and a section with nothing to say is left empty.

**How a rule is written.** A rule gives a form whole, the way a drawing gives a part's dimensions and not only its material. What a name, a spelling, a field or a layout may be is a grammar or a table, and the prose beside it says what each part means. A rule says what a thing is. It is not written against the one input that raised it: that input is a case, and why the form is what it is goes in a **Note.**

**What a sentence claims.** A spec is read by whoever will hold work to it, so each sentence shows what it is: something the work must do, the reason for it, or what the reason rests on. What plumb decided is stated as certain, because deciding made it so. What plumb learned and did not decide, by measuring, by observing something it does not control, by being told, is stated with the certainty it has and no more, with enough of where it came from that a reader can judge how far it reaches. Nothing that was only observed stands where a requirement belongs. A number in a requirement is one the work meets on every machine, so what the machine decides, how long a thing takes or how much memory it holds, is not written as one: a requirement on cost says how the cost grows, a reason that rests on cost gives it against another way's, as a ratio, and what was read off one machine is kept outside the spec.

**Supplement or supersede.** An accepted spec is supplemented in place while what it decides stays as it was: its prose made clearer, its resources added to or corrected. Where it has cases, that means every case keeps its answer. A change to what it decides is not a supplement. It is a new spec that replaces the old one whole and says so on the line after its status, `Supersedes: <KEY>, <KEY>`, naming specs of any series. Nothing replaces part of a spec. A spec is superseded when an accepted spec names it under `Supersedes`, and when that spec is accepted, the superseded one says so on its own head, `Superseded-By: <KEY>`, so whoever opens it sees at once that it no longer holds. Its text is not touched. The two always agree: a spec writes `Superseded-By` exactly when accepted specs name it under `Supersedes`, and names each of them once. Until plumb's first release, an accepted spec is changed in place even when what it decides moves.

**Release.** When plumb is released, each spec accepted since the release before says on its head which release it entered, `Release: <release>`, so whoever opens it sees when its rules began to hold. The line is written when the release is cut, and a draft has none. The repository's tags stay the record of what each release held, and a spec stopped holding at the `Release` of the spec that superseded it.

A draft makes the changes it needs in accepted specs beside it, before it is reviewed: a supplement in place, and a spec whose decision moves named under its `Supersedes`. The review reads the draft with those changes.

plumb as it stands is every accepted spec that no accepted spec supersedes, the live set. Which specs those are is worked out from the heads and never written down. The specification is kept the way spec-series keeps one, and its tools check and write what this page decides without judgement.

| area | specs |
|---|---|
| what plumb is, and what a rule is | [PLUMB-1](PLUMB-1/SPEC.md) to [PLUMB-5](PLUMB-5/SPEC.md) |
| what is read from a repository | [PLUMB-6](PLUMB-6/SPEC.md) to [PLUMB-9](PLUMB-9/SPEC.md) |
| what a repository says | [PLUMB-10](PLUMB-10/SPEC.md) to [PLUMB-13](PLUMB-13/SPEC.md), then [PLUMB-18](PLUMB-18/SPEC.md) and [PLUMB-19](PLUMB-19/SPEC.md) |
| what comes out, and how it is asked for | [PLUMB-14](PLUMB-14/SPEC.md) to [PLUMB-16](PLUMB-16/SPEC.md) |
| other rules than the style's | [PLUMB-17](PLUMB-17/SPEC.md), then [PLUMB-20](PLUMB-20/SPEC.md) |

The areas are best read in this order. Whoever keeps a repository under a style needs the third and the fourth, whoever writes a rule the first and the second, and whoever lays a style of their own or writes a plugin those two and the last.

## Conformance

A spec may be measured. Where its rules can be checked, its cases hold them, and whether the work conforms is a fact a run prints and never a judgement. Where they cannot be checked, the review judges the spec by its text alone.

**must / must not** are requirements. **refuses** means the implementation raises an error naming what was wrong and produces nothing else: no partial result, no best guess.

**Note.** A paragraph opening with **Note.** is not a requirement. It says what a rule is for, what an implementation is likely to get wrong, or what the rule would cost written another way. It may give the evidence a rule rests on, with the conditions it was gathered under. Removing every one of them removes nothing the work is held to, and no case measures one.

The cases are the rules written as data. A case has a name, a note saying which rule it measures and how, an input, and what is expected of it: an answer, or a refusal at a stage. One case breaks one rule, and its note says which. A runner reads each case, gives its input to the implementation, and compares what comes back with what is expected. An implementation that pins a version of this specification conforms to it when it passes the cases of every live spec at that version.

The series is judged by its text alone. The engine is held to it by the tests of the repository, which are the implementation's, and each rule of a style by its own examples.
