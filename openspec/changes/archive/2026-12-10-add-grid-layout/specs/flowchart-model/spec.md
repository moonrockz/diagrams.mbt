# Spec Delta

## ADDED Requirements

### Requirement: Optional flowchart grid placement

A flowchart model SHALL retain an optional typed grid specification and optional
per-node and per-group cell placements without altering node, group or
connection identities. When absent, construction and validation behavior SHALL
remain unchanged. Bounded validation SHALL detect invalid coordinates, duplicate
or unknown placement targets and unsupported alignment values.

#### Scenario: Flowchart with node and group grid placements

- **WHEN** a caller constructs a flowchart with a grid specification and cell placements on nodes and subgraphs
- **THEN** the immutable model retains those placements across transforms and bounded validation accepts valid coordinates while rejecting zero or unknown targets
