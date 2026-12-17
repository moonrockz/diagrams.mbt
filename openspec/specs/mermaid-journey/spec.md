# mermaid-journey Specification

## Purpose
Read and edit Mermaid journey diagrams while preserving the original source for an editor.

## Requirements

### Requirement: Journey reading and printing

When the source starts with the journey header after whitespace and comment lines, the Mermaid reader SHALL retain the exact source, recognize an optional title, section headings and scored tasks with optional actor lists, and expose a typed journey for printing and conversion.

#### Scenario: Read the issue delivery journey

- **WHEN** a caller opens the issue delivery example with three sections and seven tasks
- **THEN** the reader reports a journey, keeps the original line endings and gives Refine the intent two actors in source order

#### Scenario: Edit and reopen

- **WHEN** a caller changes the score of Track the issue from 5 to 4 and prints the typed journey
- **THEN** reading the result gives the same title, section order, tasks and actors with only that score changed
- **AND** printing the result again gives identical text

#### Scenario: No actor or section supplied

- **WHEN** the caller reads a journey with a single task line `Inspect the issue: 4`
- **THEN** the task has no actors and printing does not invent a named section

### Requirement: Bounded diagnostics

If a task is malformed or a caller limit is exceeded, then the reader SHALL identify the error and decline conversion without silently dropping a task.

#### Scenario: Invalid score

- **WHEN** a task contains `Track the issue: 0: Maintainer` within the source limit
- **THEN** the diagnostic locates the score and the original line remains available for correction

#### Scenario: Task budget

- **WHEN** a caller permits six tasks and reads the seven-task example
- **THEN** the reader reports the exceeded limit and returns no partial journey model
