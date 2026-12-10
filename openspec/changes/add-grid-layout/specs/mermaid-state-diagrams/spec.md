# Spec Delta

## MODIFIED Requirements

### Requirement: Inert state presentation data

Classes, styles, directives, links and accessibility metadata SHALL remain
retained data. Conversion SHALL preserve typed grid layout specifications while
reporting unapplied presentation behavior. Source styling, directives and
renderer options outside typed grid specifications SHALL NOT override caller
options, execute code or fetch assets. Labels SHALL remain text under the
shared escaping and link policy.

#### Scenario: Style and hostile label

- **WHEN** source contains a class definition and a markup-like state label
- **THEN** printing retains the data, conversion reports unapplied styling and rendering cannot execute the label

## ADDED Requirements

### Requirement: State grid front-matter conversion

When Mermaid state diagram front matter sets `config.layout: grid`, conversion
SHALL parse `config.grid` options (`columns`, `columnGap`, `rowGap`, `curve`,
`edgeCornerRadius`, `lineHops` and `placements`) into typed state grid data,
accepting both mapping and sequence placement forms documented by Mermaid 12.4.
Invalid grid keys, coordinates or unknown state targets SHALL produce
diagnostics without silent repair.

#### Scenario: State diagram with front-matter grid placements

- **WHEN** a `stateDiagram-v2` source sets `config.layout: grid` and assigns row and column placements in `config.grid.placements`
- **THEN** conversion populates the state model's typed grid specification and preserves the original front matter during canonical printing
