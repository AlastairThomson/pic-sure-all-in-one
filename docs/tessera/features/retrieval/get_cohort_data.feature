@authorized-tier @retrieval
Feature: Retrieve cohort data by UUID
  As an analyst
  I want one call that returns my cohort's data together with its data model
  So that I never write SQL to get my data

  Background:
    Given Dr. Rivera created a snapshot with a single table of 8,825 rows
    And the snapshot is ready
    And I am Dr. Rivera, authenticated with a valid token

  @US-GET-01 @mvp
  Scenario: Retrieve the data as JSON with its data model
    When I request the snapshot's data as JSON
    Then the response contains a "data_model" that is a JSON Schema describing each column
    And the response contains a "data" array of rows keyed by column name
    And the response follows the GA4GH Data Connect table format

  @US-GET-02 @mvp
  Scenario: Follow pages until the data is complete
    When I request the snapshot's data and follow each "next_page_url" until there is none
    Then I have received exactly 8,825 rows
    And no row was received twice

  @US-GET-02 @mvp
  Scenario: Row order is stable between retrievals
    When I retrieve the whole table twice with no change in my access
    Then both retrievals return the same rows in the same order

  @US-GET-05 @mvp
  Scenario: Discover a snapshot's tables and schemas
    When I list the snapshot's tables
    Then I see each table with its name and description
    And when I request a table's info I receive its JSON Schema without any rows

  @US-GET-03 @mvp
  Scenario Outline: Retrieve in another format
    When I request the snapshot's table in "<format>" format
    Then the response has media type "<media type>"
    And it contains the same 8,825 rows and the same columns as the JSON form

    Examples:
      | format  | media type                           |
      | csv     | text/csv                             |
      | ndjson  | application/x-ndjson                 |
      | arrow   | application/vnd.apache.arrow.stream  |
      | parquet | application/vnd.apache.parquet       |

  @US-GET-08 @r2
  Scenario: Check cheaply whether anything changed
    Given I retrieved the table earlier and kept its entity tag
    And nothing affecting my access to this snapshot has changed
    When I request the table again, presenting that entity tag
    Then I am told the data is not modified
    And no rows are transferred

  @US-GET-08 @r2
  Scenario: The entity tag changes when my effective data changes
    Given I retrieved the table earlier and kept its entity tag
    And a participant in the snapshot has since withdrawn consent
    When I request the table again, presenting that entity tag
    Then I receive the data with a different entity tag

  @US-GET-09 @mvp
  Scenario: A snapshot that is not ready says when to retry
    Given another snapshot of mine is still "running"
    When I request that snapshot's data
    Then I am told the snapshot is not ready
    And I am given its status address and when to retry

  @US-GET-09 @mvp @security
  Scenario: Someone outside the project cannot tell whether a UUID exists
    Given I am a signed-in user who is not a member of "Lipids and Glycemia"
    When I request Dr. Rivera's snapshot by its UUID
    And I request a UUID that was never issued
    Then both requests receive the same "not found" answer

  @US-GET-09 @mvp @security
  Scenario: An unauthenticated request is refused
    Given I present no token
    When I request the snapshot's data
    Then I am told to authenticate
    And no data is returned

  @US-GET-10 @mvp
  Scenario: Retrieve with plain HTTPS and a token
    Given I have a personal access token and no SDK
    When I request the snapshot's table as CSV with a single HTTPS GET carrying the token
    Then I receive the complete table

  @US-GET-01 @mvp @security
  Scenario: Internal governance columns never appear
    When I retrieve the table in every supported format
    Then no response contains an internal participant ordinal or access-unit column
