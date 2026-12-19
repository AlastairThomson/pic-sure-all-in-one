@authorized-tier @cohort
Feature: Choose variables and preview the result
  As an approved investigator
  I want to extract only the variables my analysis needs, in a shape my tools expect
  So that I hold the minimum necessary data

  Background:
    Given I am signed in as Dr. Rivera in the project "Lipids and Glycemia"
    And I have a cohort of 8,825 participants

  @US-BLD-07 @mvp
  Scenario: Select variables for extraction
    When I select the variables "Sex", "Race", "Age at enrollment", "Total cholesterol" and "Hemoglobin A1c"
    Then only those variables and a participant identifier will be extracted
    And variables used only as criteria are not extracted unless I select them

  @US-BLD-07 @mvp
  Scenario Outline: Choose the output shape
    Given I have selected variables including the repeating variable "Hemoglobin A1c"
    When I choose the "<shape>" shape
    Then the preview shows <result>

    Examples:
      | shape      | result                                                             |
      | wide       | one table with one row per participant and one column per variable |
      | long       | one table with one row per observation                             |
      | relational | a participant table and an observation table joined by a key       |

  @US-BLD-12 @r2
  Scenario Outline: Pick which observation to take for a repeating variable
    Given I have chosen the wide shape
    When I set "Hemoglobin A1c" to take the "<pick>" observation
    Then the preview shows a single A1c column described as "<pick>"

    Examples:
      | pick    |
      | first   |
      | last    |
      | minimum |
      | maximum |

  @US-BLD-12 @r2
  Scenario: A repeating variable in the wide shape needs a choice
    Given I have chosen the wide shape
    And "Hemoglobin A1c" has more than one observation for some participants
    When I have not chosen which observation to take
    Then I am asked to choose before I can create the cohort

  @US-BLD-08 @mvp
  Scenario: Preview before creating
    Given I have selected variables and the relational shape
    When I open the preview
    Then I see each table with its columns, types and keys
    And I see the estimated number of rows per table and the estimated size
    And I see which data release the cohort will be pinned to
    And no participant-level values are shown

  @US-BLD-08 @mvp
  Scenario: A result that would be too wide is redirected
    Given I have selected 2,500 variables in the wide shape
    When I open the preview
    Then I am told the wide limit is exceeded
    And I am offered the long or relational shape instead

  @US-BLD-09 @r2
  Scenario: Save a draft and return to it
    Given I have built criteria and selected variables
    When I save the cohort definition as "Lipids draft" and sign out
    And I sign in again and open "Lipids draft"
    Then my criteria and selected variables are as I left them

  @US-BLD-09 @r2
  Scenario: Export and import a cohort definition
    Given I have a saved cohort definition
    When I export it as a document and a colleague imports that document into their own project
    Then the colleague sees the same criteria and variables
    And the counts they see reflect their own approvals, not mine
