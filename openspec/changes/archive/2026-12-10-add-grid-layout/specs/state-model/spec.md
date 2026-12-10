# Spec Delta

## ADDED Requirements

### Requirement: Optional state grid placement

A state diagram model SHALL retain an optional typed grid specification and
optional per-state cell placements without altering state, region or transition
identities. When absent, construction and validation behavior SHALL remain
unchanged. Bounded validation SHALL detect invalid coordinates, duplicate or
unknown placement targets and unsupported alignment values.

#### Scenario: State model with grid placements

- **WHEN** a caller constructs a state diagram with a grid specification and cell placements on top-level and composite child states
- **THEN** the immutable model retains those placements across transforms and bounded validation accepts valid coordinates while rejecting invalid targets or coordinates
