# journey-model Specification

## Purpose
Give editors and renderers a portable model of the steps people take to reach a goal.

## Requirements

### Requirement: Ordered journey values

The library SHALL offer an immutable journey with an optional title, ordered sections and ordered tasks, each with a label, an integer score from 1 to 5 and an ordered list of actors.

#### Scenario: Two reviews at different points

- **WHEN** a caller constructs a journey with a task called Review in both Intake and Delivery
- **THEN** both tasks retain their own position, actors and score

#### Scenario: Shared work

- **WHEN** a caller constructs Refine the intent with score 3 and actors Maintainer and Engineer
- **THEN** the task exposes both actors in that order and the score 3

### Requirement: Consistent validation

The library SHALL reject a journey with no tasks, blank task names or scores outside the integer range 1 to 5 before rendering.

#### Scenario: Impossible score

- **WHEN** a caller supplies a score of 6 through the model API
- **THEN** a diagnostic identifies the invalid score and no drawing is produced
