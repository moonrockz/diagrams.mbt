# journey-svg-rendering Specification

## Purpose
Let a reader follow an ordered path and identify who participates and how each step scores.

## Requirements

### Requirement: Standalone journey drawing

When a valid journey fits the output limits, the SVG renderer SHALL draw each task once in order, group tasks by section, identify each actor, show each score without relying on color and give deterministic output for the same model and options.

#### Scenario: A shared task in the issue delivery journey

- **WHEN** the renderer draws Refine the intent in Delivery
- **THEN** the reader can identify Maintainer and Engineer and read the score 3 without a color legend
- **AND** a repeated render with the same options has identical bytes

#### Scenario: The original work item

- **WHEN** the renderer draws the seven-task example in light and dark themes
- **THEN** the complete last task label fits inside the drawing and does not overlap another task

### Requirement: Literal labels and output bounds

The SVG renderer SHALL treat labels as plain text and return a diagnostic without partial SVG if the output exceeds its configured limit.

#### Scenario: Markup in a label

- **WHEN** a model contains a task named `Review <draft> & send`
- **THEN** the SVG displays the literal label without a draft element

#### Scenario: Output budget

- **WHEN** the output limit is one byte below the size of the complete drawing
- **THEN** the result contains a limit diagnostic and no SVG
