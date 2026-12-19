@authorized-tier @retrieval
Feature: Relational results, SQL over a snapshot, and file links
  As an analyst
  I want multi-table results that declare their relationships
  So that I can join tables correctly and reach associated files safely

  Background:
    Given Dr. Rivera created a relational snapshot with these tables:
      | table       | grain       | rows    |
      | participant | participant | 8,825   |
      | lab_result  | observation | 96,400  |
    And the snapshot is ready
    And I am Dr. Rivera, authenticated with a valid token

  @US-GET-04 @r2
  Scenario: The relational model declares keys and relationships
    When I request the snapshot's model
    Then "participant" has the primary key "participant_id"
    And "lab_result" has a foreign key "participant_id" referencing "participant"
    And each table gives the address of its data

  @US-GET-04 @r2
  Scenario: Every foreign key resolves within what I receive
    When I retrieve both tables
    Then every "participant_id" in "lab_result" appears in "participant"

  @US-GET-04 @US-LIVE-01 @r2
  Scenario: Withholding a participant withholds their rows in every table
    Given a participant with 14 lab results has withdrawn consent
    When I retrieve both tables
    Then "participant" has 8,824 rows
    And "lab_result" has 96,386 rows
    And every "participant_id" in "lab_result" appears in "participant"

  @US-GET-04 @r2
  Scenario: Requesting a multi-table snapshot without naming a table returns a bundle
    When I request the snapshot's data without naming a table
    Then I receive the relational model and a data address for each table

  @US-GET-06 @r3
  Scenario: Run SQL over the snapshot's tables
    When I submit the query "SELECT variable, COUNT(*) AS n FROM lab_result GROUP BY variable"
    Then I receive one row per variable with its count, in the Data Connect table format
    And the counts reflect only rows my current authorization covers

  @US-GET-06 @r3 @security
  Scenario: SQL cannot reach beyond the snapshot
    When I submit a query that names a table outside this snapshot
    Then the query is rejected
    And no data is returned

  @US-GET-07 @r3
  Scenario: Results can link to files
    Given the snapshot has a column of file links to imaging studies
    When I retrieve the table
    Then each link is a resolvable identifier, not a direct storage address

  @US-GET-07 @r3 @security
  Scenario: A file link is access-checked when it is resolved
    Given I retrieved a file link while approved for the participant's consent group
    And my approval for that consent group has since ended
    When I resolve the link
    Then access to the file is refused
