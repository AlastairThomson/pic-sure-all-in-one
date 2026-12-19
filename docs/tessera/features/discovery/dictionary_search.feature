@open-tier @discovery
Feature: Search the data dictionary without signing in
  As a prospective investigator
  I want to search every dataset's variables without an account
  So that I can find out whether data relevant to my research question exists

  Background:
    Given the catalog contains these datasets:
      | dataset | name                      | kind               | data model | access     |
      | HCS     | Heartland Cohort Study    | consented research | tabular    | controlled |
      | CDR     | Coastal Diabetes Registry | consented research | tabular    | controlled |
      | MEN     | Metro EHR Network         | real-world data    | OMOP 5.4   | controlled |
    And I am an anonymous visitor on the open tier

  @US-DISC-01 @mvp
  Scenario: Keyword search finds matching variables across datasets
    When I search the dictionary for "cholesterol"
    Then I see variables whose name or description matches "cholesterol"
    And each result shows its dataset, data type and a short description
    And the results include variables from "HCS", "CDR" and "MEN"
    And I am not asked to sign in

  @US-DISC-01 @mvp
  Scenario: A search with no matches says so and suggests next steps
    When I search the dictionary for "zzzunlikelyterm"
    Then I am told that no variables match
    And I am offered ways to broaden the search

  @US-DISC-02 @mvp
  Scenario: Facets narrow the results
    Given I have searched the dictionary for "cholesterol"
    When I narrow the results to dataset "HCS" and data type "numeric"
    Then every result belongs to "HCS" and is numeric
    And each facet shows how many results it would leave

  @US-DISC-02 @mvp
  Scenario: Facets can be filtered by data model and access type
    Given I have searched the dictionary for "diabetes"
    When I narrow the results to data model "OMOP 5.4"
    Then every result belongs to "MEN"

  @US-DISC-03 @mvp
  Scenario: A numeric variable's detail describes what it measures
    When I open the variable "Total cholesterol" in "HCS"
    Then I see its description, unit "mg/dL" and the table it comes from
    And I see its observed range and how many participants have a value, under the disclosure policy
    And I see no individual values

  @US-DISC-03 @mvp
  Scenario: A categorical variable's detail lists its categories
    When I open the variable "Race" in "HCS"
    Then I see each category with an obfuscated participant count

  @US-DISC-04 @mvp
  Scenario: A dataset's detail explains what it is and who stewards it
    When I open the dataset "HCS"
    Then I see its description, approximate size and number of variables
    And I see its consent groups with their use limitations
    And I see the steward and how to request access

  @US-DISC-10 @r2
  Scenario Outline: Search understands synonyms and standard codes
    When I search the dictionary for "<query>"
    Then the results include the variable "Hemoglobin A1c"

    Examples:
      | query                   |
      | A1C                     |
      | HbA1c                   |
      | glycated hemoglobin     |
      | LOINC 4548-4            |

  @US-DISC-09 @r2
  Scenario: A search can be shared as a link
    Given I have searched for "cholesterol" narrowed to dataset "HCS"
    When I copy the link to this search and a colleague opens it
    Then the colleague sees the same query and facets applied

  @US-DISC-11 @mvp
  Scenario: Search is usable with a keyboard and a screen reader
    When I use only the keyboard to search for "cholesterol" and open the first result
    Then every control I pass through has an accessible name and a visible focus indicator
    And result counts and updates are announced to assistive technology
    And the pages pass the automated WCAG 2.1 AA checks
