@open-tier @discovery
Feature: Feasibility counts on the open tier
  As a prospective investigator
  I want to know roughly how many participants match my criteria
  So that I can decide whether my study is feasible and which data to request

  Background:
    Given the open-tier disclosure policy is:
      | rule                 | value                         |
      | suppression          | counts 1 to 9 shown as "< 10" |
      | noise                | up to 3 either way            |
      | noise stability      | per canonical query           |
      | zero                 | shown as 0                    |
    And I am an anonymous visitor on the open tier

  @US-DISC-05 @US-DISC-07 @mvp
  Scenario: A count is approximate, never exact
    Given 1,482 participants truly match "Sex is Male and Race is Black or African American or White"
    When I run that query
    Then the count I see is within 3 of 1,482
    And the count is labelled as approximate

  @US-DISC-07 @mvp
  Scenario: Small counts are suppressed
    Given 7 participants truly match my query
    When I run that query
    Then the count I see is "< 10"

  @US-DISC-07 @mvp
  Scenario: A query that matches nobody shows zero
    Given no participants match my query
    When I run that query
    Then the count I see is 0

  @US-DISC-07 @mvp
  Scenario: Repeating a query cannot average the noise away
    Given I ran a query and saw a count
    When I run the same query 100 more times
    Then I see the same count every time

  @US-DISC-07 @mvp
  Scenario: Rephrasing a query does not change its count
    Given I ran "Sex is Male and Hemoglobin A1c is at least 6.5"
    When I run "Hemoglobin A1c is at least 6.5 and Sex is Male"
    Then I see the same count as before

  @US-DISC-07 @mvp @security
  Scenario: Narrowing a query by a rare criterion does not reveal the rare count
    Given 1,482 participants truly match query A
    And 3 of them also match the rare criterion B
    When I run "A", then "A and not B", then "A and B"
    Then the difference between the first two counts does not reliably equal 3
    And the count for "A and B" is "< 10"

  @US-DISC-06 @mvp
  Scenario: The count is broken down by dataset and consent group
    Given the true matches are:
      | dataset | consent group | participants |
      | HCS     | c1            | 4,210        |
      | HCS     | c2            | 1,975        |
      | HCS     | c3            | 830          |
      | CDR     | c1            | 2,640        |
      | CDR     | c2            | 6            |
    When I ask for the breakdown of my query
    Then each cell is within 3 of its true value, except that "CDR" "c2" shows "< 10"
    And each row names the consent group's use limitation
    And each row links to how to request that consent group

  @US-DISC-05 @mvp
  Scenario: Criteria can combine categories, ranges and exclusions
    When I build a query with all of:
      | variable       | condition                              |
      | Sex            | is Male                                |
      | Race           | is Black or African American, or White |
      | Hemoglobin A1c | is at least 6.5                        |
    And I exclude participants where "Smoking status" is "Current"
    Then I see an approximate count within 1 second

  @US-STW-09 @r2
  Scenario: A sensitive variable can be found but not counted on the open tier
    Given the steward has marked "HIV status" as sensitive
    When I search the dictionary for "HIV status"
    Then I see the variable and that it requires authorized access
    And I cannot add it as a criterion on the open tier

  @US-DISC-08 @r2
  Scenario: Export a feasibility summary
    Given I have run a query and viewed its breakdown
    When I export the feasibility summary
    Then I receive a document with my criteria, the approximate counts, the datasets and consent groups matched, the data release and the date
    And the document states that the counts are obfuscated

  @US-OPS-09 @r2 @security
  Scenario: Automated mining of counts is slowed and flagged
    When a client submits 500 near-identical count queries within one minute
    Then further queries from that client are refused for a period, with a clear message
    And the pattern is recorded for the security officer

  @US-DISC-05 @mvp @security
  Scenario: The open tier never returns participant-level data
    When I attempt to create a cohort or retrieve rows without signing in
    Then I am told that row-level access requires sign-in and approval
    And no participant-level data is returned
