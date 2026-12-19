@authorized-tier @cohort
Feature: Build a cohort over the data I am approved for
  As an approved investigator
  I want to compose criteria and see exact counts as I go
  So that I can define precisely the participants my study needs

  Background:
    Given I am signed in as Dr. Rivera in the project "Lipids and Glycemia"
    And my authorization covers these consent groups:
      | dataset | consent group |
      | HCS     | c1            |
      | HCS     | c2            |
      | CDR     | c1            |
    And the current data release is "2026.4"

  @US-BLD-01 @US-BLD-04 @mvp
  Scenario: Filter on categories and see an exact count limited to my approvals
    Given the participants matching "Sex is Male and Race is Black or African American or White" are:
      | dataset | consent group | participants |
      | HCS     | c1            | 4,210        |
      | HCS     | c2            | 1,975        |
      | HCS     | c3            | 830          |
      | CDR     | c1            | 2,640        |
      | CDR     | c2            | 1,105        |
    When I add the criterion "Sex is Male"
    And I add the criterion "Race is Black or African American, or White"
    Then the cohort count is exactly 8,825

  @US-BLD-04 @mvp
  Scenario: The count updates as criteria change
    Given my cohort has the criterion "Sex is Male"
    When I add the criterion "Smoking status is Never"
    Then the count is recalculated without my asking
    And the new count is not greater than the previous count

  @US-BLD-02 @mvp
  Scenario: Filter on a numeric range
    When I add the criterion "Hemoglobin A1c is at least 6.5 and below 14"
    Then the cohort includes each participant in my authorization's scope with at least one A1c value in that range
    And a participant whose every A1c value is below 6.5 is not included

  @US-BLD-03 @mvp
  Scenario: Combine inclusion and exclusion groups
    When I require all of:
      | criterion                            |
      | Sex is Male                          |
      | Hemoglobin A1c is at least 6.5       |
    And I require any of:
      | criterion                            |
      | Total cholesterol is at least 240    |
      | LDL cholesterol is at least 160      |
    And I exclude participants where "Lipid-lowering medication" is "Yes"
    Then the count equals the participants satisfying both groups and not the exclusion

  @US-BLD-10 @mvp
  Scenario Outline: Filter on whether a variable has any value
    When I add the criterion "Hemoglobin A1c <presence>"
    Then the cohort includes only participants <meaning>

    Examples:
      | presence      | meaning                        |
      | has a value   | with at least one A1c value    |
      | has no value  | with no A1c value at all       |

  @US-BLD-05 @mvp
  Scenario: Break the cohort down by dataset and consent group
    Given my cohort count is 8,825
    When I open the breakdown
    Then I see exactly:
      | dataset | consent group | participants |
      | HCS     | c1            | 4,210        |
      | HCS     | c2            | 1,975        |
      | CDR     | c1            | 2,640        |
    And consent groups outside my authorization do not appear

  @US-BLD-06 @mvp
  Scenario: See how a variable is distributed within the cohort
    Given I have a cohort
    When I open the distribution of "Smoking status" within the cohort
    Then I see an exact participant count for each category and for "no value"

  @US-BLD-06 @mvp
  Scenario: See a numeric variable's distribution within the cohort
    Given I have a cohort
    When I open the distribution of "Total cholesterol" within the cohort
    Then I see a histogram and how many participants have no value

  @US-BLD-13 @r2
  Scenario: Learn how many more participants match in data I cannot use
    Given my cohort count is 8,825
    When I ask what I am missing
    Then I see that roughly 1,935 more participants match in consent groups outside my authorization
    And those figures follow the open-tier disclosure policy
    And each of those consent groups shows whether it is compatible with my project and how to request it

  @US-BLD-04 @mvp @security
  Scenario: Criteria cannot reach data outside my approvals
    When I submit a cohort definition that names the dataset "HCS" consent group "c3" explicitly
    Then the count includes no participant from "HCS" "c3"
