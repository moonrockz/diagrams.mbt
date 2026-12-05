# Spec Delta

## MODIFIED Requirements

### Requirement: Documentation compatibility

The site SHALL retain the routes and heading anchors of existing published docs, package READMEs and API pages. Source links SHALL resolve to the correct repository revision. An API route or anchor MAY be retired only when its package became internal or its declaration was removed from the public interface, and only through a reviewed retirement list that names each retired route and anchor. The compatibility check SHALL fail for each missing route or anchor that the list does not name. Released version trees SHALL keep their pages.

#### Scenario: Existing deep link

- **WHEN** a reader opens a pre-migration docs or API URL with a heading anchor
- **THEN** the corresponding content and anchor exist at that URL

#### Scenario: Retired API page

- **WHEN** a package becomes internal and the retirement list names its API route
- **THEN** the compatibility check passes without that page, and the pages of released version trees stay available

#### Scenario: Unlisted removal

- **WHEN** a built site lacks a baseline route or anchor that the retirement list does not name
- **THEN** the compatibility check fails and names the missing route or anchor
